import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:onnxruntime_v2/onnxruntime_v2.dart';

import 'fire_guard_model_config.dart';
import 'yolo_postprocess.dart';

/// Loads FFA-Net + YOLO ONNX sessions and runs the recommended mobile loop.
///
/// NOTE: We intentionally do NOT call appendDefaultProviders() because on
/// Samsung Galaxy S22/S23/A-series (Android 14/15), NNAPI has a known bug
/// where its async execution thread dereferences a null pointer after the
/// OrtSession is released. This causes a fatal SIGSEGV in libonnxruntime.so
/// that cannot be caught in Dart. CPU-only inference is stable.
class OnnxPipelineService {
  OrtSession? _ffa;
  OrtSession? _yolo;
  List<String> _labels = const [];
  OrtRunOptions? _runFfa;
  OrtRunOptions? _runYolo;
  String? _warningMessage;

  // Guards against starting new inference after dispose() is called.
  bool _disposed = false;

  // Tracks in-flight inference so dispose() can wait for it to finish.
  int _inflightCount = 0;
  final _inflightDone = Completer<void>()..complete(); // starts as "done"
  Completer<void>? _pendingInflight;

  int _activeYoloSize = safety_eyeModelConfig.yoloSize;
  bool _activeYoloNhwc = safety_eyeModelConfig.yoloInputNhwc;

  bool get isReady => _yolo != null && _labels.isNotEmpty;
  bool get hasFfa => _ffa != null;
  String? get warningMessage => _warningMessage;

  List<String> get labels => List.unmodifiable(_labels);

  Future<void> init() async {
    final labelsRaw =
        await rootBundle.loadString(safety_eyeModelConfig.labelsAsset);
    _labels = labelsRaw
        .split(RegExp(r'\r?\n'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final yoloBytes =
        (await rootBundle.load(safety_eyeModelConfig.yoloOnnxAsset))
            .buffer
            .asUint8List();

    // CPU-only — no appendDefaultProviders() to avoid NNAPI crash on Samsung.
    final yoloOpts = OrtSessionOptions()
      ..setSessionGraphOptimizationLevel(GraphOptimizationLevel.ortEnableAll);

    _yolo = OrtSession.fromBuffer(yoloBytes, yoloOpts);
    yoloOpts.release();

    await _initOptionalFfa();
    _runFfa = OrtRunOptions();
    _runYolo = OrtRunOptions();
  }

  Future<void> _initOptionalFfa() async {
    for (final asset in safety_eyeModelConfig.ffaOnnxCandidates) {
      try {
        final bytes = (await rootBundle.load(asset)).buffer.asUint8List();
        // CPU-only for FFA as well.
        final ffaOpts = OrtSessionOptions()
          ..setSessionGraphOptimizationLevel(
            GraphOptimizationLevel.ortEnableAll,
          );
        _ffa = OrtSession.fromBuffer(bytes, ffaOpts);
        ffaOpts.release();
        _warningMessage = null;
        return;
      } catch (_) {
        // Try next candidate.
      }
    }

    _warningMessage =
        'FFA-Net ONNX not found; running YOLO-only mode. '
        'Run: python tools/export_ffa_onnx.py to generate ffa_net.onnx';
  }

  /// Must be awaited on dispose — waits for any in-flight inference to finish,
  /// then releases native sessions. Safe to call multiple times.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;

    // Wait for any running inference to complete before releasing sessions.
    if (_pendingInflight != null && !_pendingInflight!.isCompleted) {
      await _pendingInflight!.future;
    }

    await _ffa?.release();
    await _yolo?.release();
    _ffa = null;
    _yolo = null;
    _runFfa?.release();
    _runYolo?.release();
    _runFfa = null;
    _runYolo = null;
  }

  void _beginInflight() {
    _inflightCount++;
    if (_inflightCount == 1) {
      _pendingInflight = Completer<void>();
    }
  }

  void _endInflight() {
    _inflightCount--;
    if (_inflightCount == 0) {
      _pendingInflight?.complete();
      _pendingInflight = null;
    }
  }

  /// Runs FFA desmoke on [rgb], returns enhanced RGB image (same size as model output).
  Future<img.Image> runFfa(img.Image rgb) async {
    final session = _ffa;
    if (_disposed || session == null || _runFfa == null) {
      return rgb;
    }
    _beginInflight();
    final inputName = session.inputNames.first;
    final inputTensor = _buildFfaInput(rgb);
    List<OrtValue?>? outputs;
    try {
      outputs = await session.runOnceAsync(_runFfa!, {inputName: inputTensor});
      final outTensor = outputs.first as OrtValueTensor?;
      if (outTensor == null) throw StateError('FFA output missing');
      final image = _tensorToImage(outTensor.value, safety_eyeModelConfig.ffaSize);
      return image ?? rgb;
    } finally {
      inputTensor.release();
      if (outputs != null) {
        for (final o in outputs) {
          o?.release();
        }
      }
      _endInflight();
    }
  }

  /// Runs YOLO on [cleanRgb] (already desmoked).
  Future<List<YoloDetection>> runYolo(img.Image cleanRgb) async {
    final session = _yolo;
    if (_disposed || session == null) return const [];
    _beginInflight();
    final inputName = session.inputNames.first;
    try {
      return await _runYoloWithCurrentShape(session, inputName, cleanRgb);
    } catch (e) {
      final fixed = _tryInferYoloInputFromError('$e');
      if (!fixed) {
        _endInflight(); // endInflight before rethrow
        rethrow;
      }
      return _runYoloWithCurrentShape(session, inputName, cleanRgb);
    } finally {
      _endInflight();
    }
  }

  OrtValueTensor _buildFfaInput(img.Image rgb) {
    final s = safety_eyeModelConfig.ffaSize;
    final resized = img.copyResize(rgb,
        width: s, height: s, interpolation: img.Interpolation.linear);
    final buf = Float32List(s * s * 3);
    // FFA-Net exported from PyTorch is NCHW [1, 3, H, W]
    var o = 0;
    for (var c = 0; c < 3; c++) {
      for (var y = 0; y < s; y++) {
        for (var x = 0; x < s; x++) {
          final p = resized.getPixel(x, y);
          final v = c == 0 ? p.r : (c == 1 ? p.g : p.b);
          buf[o++] = v / 255.0;
        }
      }
    }
    return OrtValueTensor.createTensorWithDataList([buf], [1, 3, s, s]);
  }

  Future<List<YoloDetection>> _runYoloWithCurrentShape(
    OrtSession session,
    String inputName,
    img.Image cleanRgb,
  ) async {
    final inputTensor = _buildYoloInput(
      cleanRgb,
      size: _activeYoloSize,
      nhwc: _activeYoloNhwc,
    );
    List<OrtValue?>? outputs;
    try {
      outputs = await session.runOnceAsync(_runYolo!, {inputName: inputTensor});
      final outTensor = outputs.first as OrtValueTensor?;
      if (outTensor == null) return const [];
      return decodeYoloDynamic(
        outTensor.value,
        _labels,
        safety_eyeModelConfig.confSmoke,
        safety_eyeModelConfig.confDefault,
        _activeYoloSize,
      );
    } finally {
      inputTensor.release();
      if (outputs != null) {
        for (final o in outputs) {
          o?.release();
        }
      }
    }
  }

  bool _tryInferYoloInputFromError(String message) {
    final m1 =
        RegExp(r'index:\s*1\s*Got:\s*(\d+)\s*Expected:\s*(\d+)').firstMatch(message);
    final m2 =
        RegExp(r'index:\s*2\s*Got:\s*(\d+)\s*Expected:\s*(\d+)').firstMatch(message);
    final m3 =
        RegExp(r'index:\s*3\s*Got:\s*(\d+)\s*Expected:\s*(\d+)').firstMatch(message);
    if (m1 == null || m2 == null || m3 == null) return false;

    final e1 = int.tryParse(m1.group(2)!);
    final e2 = int.tryParse(m2.group(2)!);
    final e3 = int.tryParse(m3.group(2)!);
    if (e1 == null || e2 == null || e3 == null) return false;

    if (e1 == 3 && e2 == e3 && e2 > 0) {
      _activeYoloNhwc = false;
      _activeYoloSize = e2;
      return true;
    }
    if (e3 == 3 && e1 == e2 && e1 > 0) {
      _activeYoloNhwc = true;
      _activeYoloSize = e1;
      return true;
    }
    return false;
  }

  OrtValueTensor _buildYoloInput(
    img.Image cleanRgb, {
    required int size,
    required bool nhwc,
  }) {
    final s = size;
    final resized = img.copyResize(cleanRgb,
        width: s, height: s, interpolation: img.Interpolation.linear);
    final buf = Float32List(s * s * 3);
    if (nhwc) {
      var i = 0;
      for (var y = 0; y < s; y++) {
        for (var x = 0; x < s; x++) {
          final p = resized.getPixel(x, y);
          buf[i++] = p.r / 255.0;
          buf[i++] = p.g / 255.0;
          buf[i++] = p.b / 255.0;
        }
      }
      return OrtValueTensor.createTensorWithDataList([buf], [1, s, s, 3]);
    }
    var o = 0;
    for (var c = 0; c < 3; c++) {
      for (var y = 0; y < s; y++) {
        for (var x = 0; x < s; x++) {
          final p = resized.getPixel(x, y);
          final v = c == 0 ? p.r : (c == 1 ? p.g : p.b);
          buf[o++] = v / 255.0;
        }
      }
    }
    return OrtValueTensor.createTensorWithDataList([buf], [1, 3, s, s]);
  }

  img.Image? _tensorToImage(dynamic value, int side) {
    final flat = _flattenDoubles(value);
    // NCHW output from PyTorch-exported model
    if (flat.length < 3 * side * side) return null;
    final out = img.Image(width: side, height: side);
    for (var y = 0; y < side; y++) {
      for (var x = 0; x < side; x++) {
        final i0 = y * side + x;
        final i1 = side * side + y * side + x;
        final i2 = 2 * side * side + y * side + x;
        final r = (flat[i0] * 255.0).round().clamp(0, 255);
        final g = (flat[i1] * 255.0).round().clamp(0, 255);
        final b = (flat[i2] * 255.0).round().clamp(0, 255);
        out.setPixelRgba(x, y, r, g, b, 255);
      }
    }
    return out;
  }
}

List<double> _flattenDoubles(dynamic v) {
  if (v is num) return [v.toDouble()];
  if (v is! List) return const [];
  final out = <double>[];
  for (final e in v) {
    out.addAll(_flattenDoubles(e));
  }
  return out;
}
