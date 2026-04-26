import 'dart:math' as math;

/// Single decoded detection box.
class YoloDetection {
  YoloDetection({
    required this.labelIndex,
    required this.score,
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
  });

  final int labelIndex;
  final double score;
  final double x1;
  final double y1;
  final double x2;
  final double y2;
}

/// Flattens nested numeric List to a flat List<double> in row-major order.
List<double> _flatten(dynamic v) {
  if (v is num) return [v.toDouble()];
  if (v is! List) return const [];
  final out = <double>[];
  for (final e in v) {
    out.addAll(_flatten(e));
  }
  return out;
}

List<int> _tensorDims(dynamic v) {
  if (v is! List || v.isEmpty) return const [];
  final dims = <int>[v.length];
  var cur = v[0];
  while (cur is List && cur.isNotEmpty) {
    dims.add(cur.length);
    cur = cur[0];
  }
  return dims;
}

/// Decodes the YOLO ONNX output tensor.
///
/// This model outputs [1, 300, 6] — 300 pre-NMS-filtered boxes where each row
/// is: [x1, y1, x2, y2, score, class_id]   (absolute pixel coords in 640-space)
///
/// Falls back to legacy raw-anchor decoding if the tensor shape looks different.
List<YoloDetection> decodeYoloDynamic(
  dynamic tensorValue,
  List<String> labels,
  double smokeThreshold,
  double defaultThreshold,
  int imageSize,
) {
  final dims = _tensorDims(tensorValue);
  if (dims.isEmpty) return const [];

  final flat = _flatten(tensorValue);

  // ── FORMAT A: [1, 300, 6]  →  pre-filtered, [x1,y1,x2,y2, score, classId]
  //    dims may come as [1,300,6] or [300,6] depending on how onnxruntime_v2
  //    strips the batch dimension.
  final int numBoxes;
  final int stride;
  bool isFormatA = false;

  if (dims.length == 3 && dims[2] == 6) {
    // [1, 300, 6]
    numBoxes = dims[1];
    stride = 6;
    isFormatA = true;
  } else if (dims.length == 2 && dims[1] == 6) {
    // [300, 6]  — batch dim already stripped
    numBoxes = dims[0];
    stride = 6;
    isFormatA = true;
  } else if (dims.length == 3 && dims[0] == 1 && dims[1] == 6) {
    // Transposed variant [1, 6, 300]
    // Re-interpret as Format A by transposing mentally.
    numBoxes = dims[2];
    stride = 0; // handled separately below
    isFormatA = false;
  } else {
    // Unknown / raw anchor format — fall back to legacy decoder.
    return _decodeLegacy(flat, dims, labels, smokeThreshold, defaultThreshold, imageSize);
  }

  if (isFormatA) {
    final result = <YoloDetection>[];
    for (var i = 0; i < numBoxes; i++) {
      final base = i * stride;
      if (base + 5 >= flat.length) break;

      final x1Raw = flat[base + 0];
      final y1Raw = flat[base + 1];
      final x2Raw = flat[base + 2];
      final y2Raw = flat[base + 3];
      final score = flat[base + 4];
      final classId = flat[base + 5].round();

      // Skip padding rows (score == 0 or coords are all zero)
      if (score <= 0.0) continue;
      if (x1Raw == 0.0 && y1Raw == 0.0 && x2Raw == 0.0 && y2Raw == 0.0) continue;
      if (classId < 0 || classId >= labels.length) continue;

      // Coords are in 640-pixel space → normalise to [0, imageSize]
      final scale = imageSize / 640.0;
      final x1 = (x1Raw * scale).clamp(0.0, imageSize.toDouble());
      final y1 = (y1Raw * scale).clamp(0.0, imageSize.toDouble());
      final x2 = (x2Raw * scale).clamp(0.0, imageSize.toDouble());
      final y2 = (y2Raw * scale).clamp(0.0, imageSize.toDouble());

      // Per-class threshold: smoke (index 2) uses a lower bar.
      final thresh = classId == 2 ? smokeThreshold : defaultThreshold;
      if (score < thresh) continue;

      result.add(YoloDetection(
        labelIndex: classId,
        score: score,
        x1: x1,
        y1: y1,
        x2: x2,
        y2: y2,
      ));
    }
    return result;
  }

  return _decodeLegacy(flat, dims, labels, smokeThreshold, defaultThreshold, imageSize);
}

// ── Legacy raw-anchor decoder (kept as fallback) ────────────────────────────

double _sigmoid(double x) {
  if (x > 50) return 1;
  if (x < -50) return 0;
  return 1.0 / (1.0 + math.exp(-x));
}

List<YoloDetection> _decodeLegacy(
  List<double> flat,
  List<int> dims,
  List<String> labels,
  double smokeThreshold,
  double defaultThreshold,
  int imageSize,
) {
  if (dims.length < 2) return const [];

  int rows, cols;
  bool channelsFirst;

  if (dims.length == 3) {
    final a = dims[1];
    final b = dims[2];
    const maxAttrs = 128;
    if (a >= 4 && a <= maxAttrs && b > a) {
      rows = a; cols = b; channelsFirst = true;
    } else {
      rows = b; cols = a; channelsFirst = false;
    }
  } else {
    rows = dims[0]; cols = dims[1];
    channelsFirst = rows <= 128 && rows < cols;
  }

  final nc = labels.length;
  final need = 4 + nc;
  final attrCount = channelsFirst ? rows : cols;
  final detCount = channelsFirst ? cols : rows;
  if (attrCount < need) return const [];
  if (flat.length < attrCount * detCount) return const [];

  double at(int det, int attr) => channelsFirst
      ? flat[attr * detCount + det]
      : flat[det * attrCount + attr];

  final candidates = <YoloDetection>[];
  for (var i = 0; i < detCount; i++) {
    var cx = at(i, 0);
    var cy = at(i, 1);
    var w = at(i, 2);
    var h = at(i, 3);
    if (cx > 1.5 || cy > 1.5) {
      cx = _sigmoid(cx); cy = _sigmoid(cy);
      w = _sigmoid(w);   h = _sigmoid(h);
    }
    var bestI = 0;
    var bestS = -1.0;
    for (var k = 0; k < nc; k++) {
      var s = at(i, 4 + k);
      if (s > 1.0 || s < 0.0) s = _sigmoid(s);
      if (s > bestS) { bestS = s; bestI = k; }
    }
    final thresh = bestI == 2 ? smokeThreshold : defaultThreshold;
    if (bestS < thresh) continue;

    double normToPx(double v) =>
        v <= 1.5 ? v * imageSize : v.clamp(0.0, imageSize.toDouble());
    final cxp = normToPx(cx);
    final cyp = normToPx(cy);
    final wp  = normToPx(w);
    final hp  = normToPx(h);
    candidates.add(YoloDetection(
      labelIndex: bestI,
      score: bestS,
      x1: (cxp - wp / 2).clamp(0, imageSize.toDouble()),
      y1: (cyp - hp / 2).clamp(0, imageSize.toDouble()),
      x2: (cxp + wp / 2).clamp(0, imageSize.toDouble()),
      y2: (cyp + hp / 2).clamp(0, imageSize.toDouble()),
    ));
  }
  return _nms(candidates, 0.45);
}

double _iou(YoloDetection a, YoloDetection b) {
  final ix1 = math.max(a.x1, b.x1);
  final iy1 = math.max(a.y1, b.y1);
  final ix2 = math.min(a.x2, b.x2);
  final iy2 = math.min(a.y2, b.y2);
  final iw = math.max(0.0, ix2 - ix1);
  final ih = math.max(0.0, iy2 - iy1);
  final inter = iw * ih;
  final u = (a.x2 - a.x1) * (a.y2 - a.y1) +
      (b.x2 - b.x1) * (b.y2 - b.y1) -
      inter + 1e-6;
  return inter / u;
}

List<YoloDetection> _nms(List<YoloDetection> dets, double iouThresh) {
  dets.sort((a, b) => b.score.compareTo(a.score));
  final kept = <YoloDetection>[];
  for (final d in dets) {
    var ok = true;
    for (final k in kept) {
      if (d.labelIndex == k.labelIndex && _iou(d, k) > iouThresh) {
        ok = false;
        break;
      }
    }
    if (ok) kept.add(d);
  }
  return kept;
}
