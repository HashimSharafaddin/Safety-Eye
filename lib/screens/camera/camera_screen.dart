import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:camera/camera.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:vibration/vibration.dart';
import '../../config/colors.dart';
import '../../config/strings.dart';
import '../../database/app_database.dart';
import '../../services/fire_guard_model_config.dart';
import '../../services/onnx_pipeline_service.dart';
import '../../services/posture.dart';
import '../../services/yolo_postprocess.dart';
import '../../utils/camera_image_converter.dart';
import '../../utils/common_themes.dart';
import 'widgets/detection_alert_dialog.dart';
import 'widgets/posture_alert_dialog.dart';


class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isInitialized = false;
  bool _isDetecting = false;
  String? _modelError;
  String? _modelWarning;

  OnnxPipelineService? _pipeline;
  PoseEstimationService? _poseService;
  img.Image? _cleanCache;
  int _frameCount = 0;
  bool _inferBusy = false;
  List<YoloDetection> _liveDetections = const [];
  DateTime? _lastInferAt;
  DateTime? _lastTtsAt;
  String? _lastTtsPhrase;
  DateTime? _lastPhotoSavedAt;
  bool _isScanning = false;
  bool _isAlerting = false;

  // ── Posture state ──────────────────────────────────────────────────────────
  PostureResult? _latestPosture;
  DateTime? _lastHumanSeenAt;

  static const int _kPoseEveryNFrames = 3;
  int _poseFrameCounter = 0;
  bool _postureAlertShowing = false;

  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _initPipeline();
    _initPoseService();
    _initializeCamera();
    unawaited(_tts.setSpeechRate(0.45));
  }

  Future<void> _initPipeline() async {
    try {
      final p = OnnxPipelineService();
      await p.init();
      if (mounted) {
        setState(() {
          _pipeline = p;
          _modelError = p.isReady ? null : (p.warningMessage ?? 'camera_init_error'.tr());
          _modelWarning = p.isReady ? p.warningMessage : null;
        });
      }
    } catch (e) {
      debugPrint('ONNX init error: $e');
      if (mounted) {
        setState(() {
          _pipeline = null;
          _modelError = 'camera_init_error'.tr();
          _modelWarning = null;
        });
      }
    }
  }

  void _initPoseService() {
    try {
      final svc = PoseEstimationService();
      svc.init();
      _poseService = svc;
    } catch (e) {
      debugPrint('[Pose] init error: $e');
    }
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _controller = CameraController(
          _cameras![0],
          ResolutionPreset.medium,
          enableAudio: false,
          imageFormatGroup: platformImageFormat(),
        );

        await _controller!.initialize();
        if (mounted) {
          setState(() {
            _isInitialized = true;
          });
        }
        await _startImageStream();
      }
    } catch (e) {
      debugPrint('Error initializing camera: $e');
    }
  }

  Future<void> _startImageStream() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    try {
      await c.startImageStream(_onCameraImage);
    } catch (e) {
      debugPrint('startImageStream: $e');
    }
  }

  Future<void> _stopImageStream() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    try {
      if (c.value.isStreamingImages) {
        await c.stopImageStream();
      }
    } catch (e) {
      debugPrint('stopImageStream: $e');
    }
  }

  Future<void> _onCameraImage(CameraImage image) async {
    // Guard: _pipeline is set to null first thing in dispose(), so this is safe.
    final pipeline = _pipeline;
    if (!mounted || pipeline == null || !pipeline.isReady || _inferBusy || !_isScanning) {
      return;
    }
    final now = DateTime.now();
    if (_lastInferAt != null &&
        now.difference(_lastInferAt!) < const Duration(milliseconds: 220)) {
      return;
    }
    _inferBusy = true;
    _lastInferAt = now;
    try {
      final rgb = cameraImageToRgb(image);
      if (rgb == null) return;

      _frameCount++;
      final runFfa = pipeline.hasFfa &&
          (_cleanCache == null || (_frameCount % safety_eyeModelConfig.ffaEveryNFrames == 0));
      if (runFfa) {
        _cleanCache = await pipeline.runFfa(rgb);
      } else if (!pipeline.hasFfa) {
        _cleanCache = rgb;
      }
      final clean = _cleanCache ?? rgb;
      final dets = await pipeline.runYolo(clean);
      // Check mounted again after awaiting — widget may have been disposed.
      if (!mounted || !context.mounted) return;

      // ── Posture analysis (only when a human is present) ─────────────────
      final humanDets = dets.where((d) => d.labelIndex == 0).toList();
      if (humanDets.isNotEmpty) {
        _lastHumanSeenAt = now;
        _poseFrameCounter++;

        // ── Immediate BBox Fallback ──────────────────────────────────────
        // Show a posture estimate right away using the bounding box aspect ratio,
        // while the slower ML Kit analysis runs in the background.
        final h = humanDets.first;
        final bboxW = (h.x2 - h.x1).abs();
        final bboxH = (h.y2 - h.y1).abs();
        final aspectRatio = bboxH > 0 ? bboxW / bboxH : 1.0;
        // If ML Kit hasn't returned yet, use bbox estimate.
        if (_latestPosture == null || _latestPosture!.posture == HumanPosture.unknown) {
          final bboxPosture = aspectRatio > 1.3 ? HumanPosture.fallen : HumanPosture.standing;
          if (mounted) setState(() => _latestPosture = PostureResult(posture: bboxPosture));
        }

        // ── ML Kit Pose (every N frames) ────────────────────────────────
        if (_poseFrameCounter % _kPoseEveryNFrames == 0) {
          unawaited(_runPoseAnalysis(clean));
        }
      } else {
        // Reset wave-tracker if the person has been gone for > 1 s
        if (_lastHumanSeenAt != null &&
            now.difference(_lastHumanSeenAt!) > const Duration(seconds: 1)) {
          _poseService?.resetTracker();
          if (mounted) setState(() => _latestPosture = null);
        }
      }

      setState(() => _liveDetections = dets);
      
      if (dets.isNotEmpty) {
        final detectedLabels = dets.map((d) => pipeline.labels[d.labelIndex].toLowerCase()).toSet().toList();
        final detectedLabelIndices = dets.map((d) => d.labelIndex.toString()).toSet().toList();
        
        // Automatic Image Saving Logic
        final saveNow = DateTime.now();
        if (_lastPhotoSavedAt == null || saveNow.difference(_lastPhotoSavedAt!) > const Duration(seconds: 10)) {
          _lastPhotoSavedAt = saveNow;
          unawaited(_saveDetectionPhoto(clean, dets, pipeline.labels));
        }

        // Trigger continuous fire/smoke/human alert and pause scanning
        unawaited(_triggerDetectionAlert(detectedLabelIndices, detectedLabels));
      }
    } catch (e) {
      debugPrint('inference: $e');
    } finally {
      _inferBusy = false;
    }
  }

  Future<void> _runPoseAnalysis(img.Image image) async {
    final svc = _poseService;
    if (svc == null) return;
    try {
      final result = await svc.analyzeFromImage(image);
      if (!mounted || !context.mounted) return;
      
      if (result != null && result.posture != HumanPosture.unknown) {
        setState(() => _latestPosture = result);
      }

      // Trigger posture alert only for critical postures and when not already alerting.
      if (result != null &&
          result.isCritical &&
          !_isAlerting &&
          !_postureAlertShowing) {
        unawaited(_triggerPostureAlert(result));
      }
    } catch (e) {
      debugPrint('[Pose] analysis error: $e');
    }
  }
  

  Future<void> _triggerPostureAlert(PostureResult result) async {
    if (_postureAlertShowing || _isAlerting) return;
    _postureAlertShowing = true;
    setState(() => _isScanning = false);

    // Vibration
    if (await Vibration.hasVibrator() ?? false) {
      Vibration.vibrate(pattern: [0, 500, 300, 500], repeat: 0);
    }

    // TTS — force English text because Arabic TTS is not supported on most devices.
    final ttsPhrase = result.posture == HumanPosture.fallen
        ? "Warning: A person was detected lying on the ground. They may be unconscious"
        : "Warning: A person is waving their hand, requesting help";
    await _tts.setLanguage('en-US');
    await _tts.speak(ttsPhrase);

    if (!mounted) {
      _postureAlertShowing = false;
      return;
    }

    final endScan = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PostureAlertDialog(result: result),
    );

    Vibration.cancel();
    _tts.stop();
    _postureAlertShowing = false;

    if (endScan == true) {
      if (mounted) Navigator.of(context).pop();
    } else {
      if (mounted) setState(() => _isScanning = true);
    }
  }

  String _getTtsPhrase(String labelIndex) {
    // Return hardcoded English strings since Arabic TTS is not supported on most devices
    switch (labelIndex) {
      case '1':
        return 'Warning: Fire detected ahead.';
      case '2':
        return 'Warning: Smoke detected.';
      case '0':
      default:
        return 'Notice: A human was detected.';
    }
  }

  Future<void> _triggerDetectionAlert(List<String> labelIndices, List<String> detectedLabels) async {
    if (_isAlerting) return;
    _isAlerting = true;
    setState(() {
      _isScanning = false; // Pause scanning immediately
    });

    String primaryIndex = '0';
    if (labelIndices.contains('1')) {
      primaryIndex = '1';
    } else if (labelIndices.contains('2')) {
      primaryIndex = '2';
    } else if (labelIndices.contains('0')) {
      primaryIndex = '0';
    }

    String phrase = _getTtsPhrase(primaryIndex);

    // Start persistent vibration
    if (await Vibration.hasVibrator() ?? false) {
       Vibration.vibrate(pattern: [0, 1000, 1000], repeat: 1); 
    }

    // Start continuous audio/TTS loop
    unawaited(_alertLoop(phrase));

    if (!mounted) return;
    final endScan = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => DetectionAlertDialog(
        detectedLabels: detectedLabels,
        primaryIndex: primaryIndex,
      ),
    );

    _stopAlerts();

    if (endScan == true) {
      if (mounted) Navigator.of(context).pop();
    } else {
      if (mounted) {
        setState(() {
          _isScanning = true;
        });
      }
    }
  }

  Future<void> _alertLoop(String phrase) async {
    while (_isAlerting) {
      await _audioPlayer.play(AssetSource('audio/alert.mp3'));
      await Future.delayed(const Duration(seconds: 1)); // wait for alert
      if (!_isAlerting) break;
      // Force English — Arabic TTS is not supported on most Android devices.
      await _tts.setLanguage('en-US');
      await _tts.speak(phrase);
      await Future.delayed(const Duration(seconds: 3)); // wait for TTS
    }
  }

  void _stopAlerts() {
    _isAlerting = false;
    Vibration.cancel();
    _audioPlayer.stop();
    _tts.stop();
  }

  Future<void> _saveDetectionPhoto(
    img.Image image,
    List<YoloDetection> dets,
    List<String> labelsMap,
  ) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final capturesDir = Directory('${dir.path}/safety_eye_Captures');
      if (!await capturesDir.exists()) {
        await capturesDir.create(recursive: true);
      }
      
      final now = DateTime.now();
      final formatter = DateFormat('yyyyMMdd_HHmmss');
      final fileName = 'Fire_Detection_${formatter.format(now)}.jpg';
      final file = File('${capturesDir.path}/$fileName');
      
      // Run the encode in a different zone/isolate if it gets too heavy, 
      // but for 640x640 it should be manageable here.
      final bytes = img.encodeJpg(image, quality: 85);
      await file.writeAsBytes(bytes, flush: true);
      
      if (!mounted) return;
      
      final db = context.read<AppDatabase>();
      final labelsCsv = dets.map((d) => labelsMap[d.labelIndex]).toSet().join(',');
      final maxConf = dets.map((e) => e.score).reduce((a, b) => a > b ? a : b);
      // hasFireOrSmoke is true only when fire (index 1) or smoke (index 2) is present.
      final hasFireOrSmoke = dets.any((d) => d.labelIndex == 1 || d.labelIndex == 2);

      await db.insertDetection(
        createdAt: now,
        hasFireOrSmoke: hasFireOrSmoke,
        labelsCsv: labelsCsv.isEmpty ? 'none' : labelsCsv,
        maxConfidence: maxConf,
        imagePath: file.path,
      );


    } catch (e) {
      debugPrint('Save photo error: $e');
    }
  }

  void _toggleScanning() {
    setState(() {
      _isScanning = !_isScanning;
    });
    if (!_isScanning) {
      _stopAlerts();
    }
  }

  String _liveLabelText(OnnxPipelineService p) {
    if (_liveDetections.isEmpty) return '—';
    return _liveDetections
        .map((d) => '${p.labels[d.labelIndex]} ${(d.score * 100).toStringAsFixed(0)}%')
        .join(' · ');
  }

  // ── Posture UI Helpers ──────────────────────────────────────────────
  Color _postureBadgeColor(HumanPosture p) {
    switch (p) {
      case HumanPosture.fallen:
        return Colors.red.shade700;
      case HumanPosture.wavingForHelp:
        return Colors.orange.shade700;
      case HumanPosture.standing:
        return successGreen;
      default:
        return Colors.grey.shade700;
    }
  }

  IconData _postureIcon(HumanPosture p) {
    switch (p) {
      case HumanPosture.fallen:
        return Icons.personal_injury;
      case HumanPosture.wavingForHelp:
        return Icons.waving_hand;
      case HumanPosture.standing:
        return Icons.accessibility_new;
      default:
        return Icons.accessibility;
    }
  }

  String _postureBadgeLabel(HumanPosture p) {
    switch (p) {
      case HumanPosture.fallen:
        return Strings.postureBadgeFallen.tr();
      case HumanPosture.wavingForHelp:
        return Strings.postureBadgeWaving.tr();
      case HumanPosture.standing:
        return Strings.postureBadgeStanding.tr();
      default:
        return '';
    }
  }

  @override
  void dispose() {
    // 1. Null out services immediately so callbacks stop submitting work.
    final p = _pipeline;
    _pipeline = null;
    final pose = _poseService;
    _poseService = null;
    _isInitialized = false;

    // 2. Stop camera stream then dispose the controller.
    _controller
        ?.stopImageStream()
        .catchError((_) {})
        .whenComplete(() => _controller?.dispose());

    // 3. Dispose ONNX pipeline on a microtask (waits for in-flight inference).
    if (p != null) {
      Future.microtask(() async {
        await p.dispose();
      });
    }

    // 4. Dispose ML Kit pose detector.
    if (pose != null) {
      Future.microtask(() async {
        await pose.dispose();
      });
    }

    _stopAlerts();
    _audioPlayer.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = _pipeline;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          if (_isInitialized && _controller != null)
            SizedBox.expand(
              child: CameraPreview(_controller!),
            )
          else
            const Center(
              child: CircularProgressIndicator(
                color: safetyOrange,
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 48),
                  Text(
                    'camera_title'.tr(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_modelError != null)
            Positioned(
              top: 72,
              left: 16,
              right: 16,
              child: Material(
                color: Colors.red.shade900.withOpacity(0.85),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '${_modelError!}\n${'camera_models_missing'.tr()}',
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
              ),
            ),
          if (_modelWarning != null)
            Positioned(
              top: 72,
              left: 16,
              right: 16,
              child: Material(
                color: Colors.amber.shade800.withOpacity(0.90),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _modelWarning!,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
              ),
            ),

          Positioned(
            left: 12,
            right: 12,
            bottom: 200,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Posture badge ─────────────────────────────────────────
                if (_latestPosture != null &&
                    _latestPosture!.posture != HumanPosture.unknown)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeInOut,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: _postureBadgeColor(_latestPosture!.posture)
                          .withOpacity(0.92),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: _postureBadgeColor(_latestPosture!.posture)
                              .withOpacity(0.4),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _postureIcon(_latestPosture!.posture),
                          color: Colors.white,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _postureBadgeLabel(_latestPosture!.posture),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                // ── Live YOLO label ───────────────────────────────────────
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      p != null && p.isReady
                          ? '${'camera_live'.tr()}: ${_liveLabelText(p)}'
                          : 'camera_models_missing'.tr(),
                      textAlign: TextAlign.center,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(
                  color: _isDetecting
                      ? safetyOrange
                      : Colors.white.withOpacity(0.5),
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: _isDetecting ?
              Container(
                decoration: BoxDecoration(
                  color: safetyOrange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(color: safetyOrange, strokeWidth: 3,),

                      const SizedBox(height: 16),
                      Text(
                        Strings.cameraScanning.tr(),
                        style:  cairoBold.copyWith(color: Colors.white, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ) : null,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 40,
            child: Center(
              child: Column(
                children: [
                  Text(
                    'camera_point_hint'.tr(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 24),
                  FloatingActionButton.extended(
                    onPressed: _toggleScanning,
                    backgroundColor: _isScanning ? Colors.red : Colors.green,
                    icon: Icon(
                      _isScanning ? Icons.stop : Icons.play_arrow,
                      color: Colors.white,
                    ),
                    label: Text(
                      _isScanning ? 'Stop Scan' : 'Start Scan',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
