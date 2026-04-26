import 'dart:io';
import 'dart:ui' show Size;


import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:image/image.dart' as img;

import 'human_posture.dart';
import 'posture_analyzer.dart';

/// Wraps [PoseDetector] (ML Kit) and [PostureAnalyzer] into a single service
/// that accepts either a raw [CameraImage] (streaming mode) or an [img.Image]
/// (YOLO-desmoked frame) and returns a [PostureResult].
///
/// ### Threading model
/// ML Kit processes frames on a native thread and returns results to Dart via
/// a MethodChannel.  We guard against concurrent calls with [_busy] so we
/// never queue more work than the native side can handle.
///
/// ### Lifecycle
///   ```dart
///   final svc = PoseEstimationService()..init();
///   // … per frame …
///   final result = await svc.analyzeFromCameraImage(cameraImage, rotation);
///   // … on dispose …
///   await svc.dispose();
///   ```
class PoseEstimationService {
  PoseEstimationService({
    bool useAccurateModel = false,
  }) : _useAccurateModel = useAccurateModel;

  final bool _useAccurateModel;

  late final PoseDetector _detector;
  final PostureAnalyzer _analyzer = PostureAnalyzer();

  bool _initialized = false;
  bool _disposed = false;
  bool _busy = false;

  // ──────────────────────────────────────────────────────────────────────────

  void init() {
    if (_initialized) return;
    _detector = PoseDetector(
      options: PoseDetectorOptions(
        model: _useAccurateModel
            ? PoseDetectionModel.accurate
            : PoseDetectionModel.base,
        // Stream mode re-uses the same native session between calls and is
        // ~30 % faster than single-image mode for live camera feeds.
        mode: PoseDetectionMode.stream,
      ),
    );
    _initialized = true;
  }

  /// Analyse [cameraImage] directly — the fastest path because ML Kit can
  /// consume the platform-native YUV/BGRA buffer without re-encoding.
  ///
  /// [sensorRotationDegrees] is the sensor rotation from
  /// [CameraDescription.sensorOrientation].
  Future<PostureResult?> analyzeFromCameraImage(
    CameraImage cameraImage,
    int sensorRotationDegrees,
  ) async {
    if (!_initialized || _disposed || _busy) return null;
    _busy = true;
    try {
      final inputImage =
          _cameraImageToInputImage(cameraImage, sensorRotationDegrees);
      if (inputImage == null) return null;
      return await _runDetector(inputImage);
    } finally {
      _busy = false;
    }
  }

  /// Fallback: analyse from an already-decoded [img.Image] (e.g., the
  /// desmoked frame produced by FFA-Net).  Encodes to JPEG first, which
  /// is slightly slower but works on all platforms.
  Future<PostureResult?> analyzeFromImage(img.Image image) async {
    if (!_initialized || _disposed || _busy) return null;
    _busy = true;
    try {
      final jpegBytes = img.encodeJpg(image, quality: 80);
      final tmpFile = File(
        '${Directory.systemTemp.path}/pose_frame_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await tmpFile.writeAsBytes(jpegBytes);
      final inputImage = InputImage.fromFilePath(tmpFile.path);
      final result = await _runDetector(inputImage);
      tmpFile.delete().ignore();
      return result;
    } finally {
      _busy = false;
    }
  }

  /// Reset the wave-detection ring buffer.  Call when the human bounding box
  /// disappears from the YOLO output for more than one second.
  void resetTracker() => _analyzer.reset();

  Future<void> dispose() async {
    if (_disposed || !_initialized) return;
    _disposed = true;
    await _detector.close();
  }

  // ── Private ───────────────────────────────────────────────────────────────

  Future<PostureResult?> _runDetector(InputImage inputImage) async {
    try {
      final poses = await _detector.processImage(inputImage);
      if (poses.isEmpty) return null;
      // Use the first (most confident) detected pose.
      return _analyzer.analyze(poses.first);
    } catch (e) {
      debugPrint('[PoseEstimationService] detector error: $e');
      return null;
    }
  }

  InputImage? _cameraImageToInputImage(
    CameraImage cameraImage,
    int sensorRotationDegrees,
  ) {
    final format = cameraImage.format.group;

    // ML Kit accepts YUV_420_888 on Android and BGRA8888 on iOS natively.
    final InputImageFormat? mlKitFormat;
    if (format == ImageFormatGroup.yuv420) {
      mlKitFormat = InputImageFormat.yuv_420_888;
    } else if (format == ImageFormatGroup.bgra8888) {
      mlKitFormat = InputImageFormat.bgra8888;
    } else {
      // Unknown format — cannot build InputImage from planes.
      return null;
    }

    // Concatenate all plane bytes into a single buffer.
    final allBytes = <int>[];
    for (final plane in cameraImage.planes) {
      allBytes.addAll(plane.bytes);
    }

    final metadata = InputImageMetadata(
      size: Size(
        cameraImage.width.toDouble(),
        cameraImage.height.toDouble(),
      ),
      rotation: _degreesToRotation(sensorRotationDegrees),
      format: mlKitFormat,
      bytesPerRow: cameraImage.planes.first.bytesPerRow,
    );

    return InputImage.fromBytes(
      bytes: Uint8List.fromList(allBytes),
      metadata: metadata,
    );
  }

  InputImageRotation _degreesToRotation(int degrees) {
    switch (degrees) {
      case 90:
        return InputImageRotation.rotation90deg;
      case 180:
        return InputImageRotation.rotation180deg;
      case 270:
        return InputImageRotation.rotation270deg;
      default:
        return InputImageRotation.rotation0deg;
    }
  }
}
