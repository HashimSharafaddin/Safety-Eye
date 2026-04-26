/// Possible postures that the [PostureAnalyzer] can detect for a human
/// that has already been located by YOLO.
enum HumanPosture {
  /// Default — no meaningful posture could be derived (e.g., landmarks are
  /// absent or their visibility confidence is too low).
  unknown,

  /// Person is standing, walking, or sitting — no hazard posture inferred.
  standing,

  /// Person is lying horizontally on the ground — likely fallen or
  /// unconscious from smoke inhalation.
  fallen,

  /// Person has at least one hand raised above their head and is moving it
  /// back and forth — asking for help.
  wavingForHelp,
}

/// Result produced by [PostureAnalyzer] for a single detected human.
class PostureResult {
  const PostureResult({
    required this.posture,
    this.confidence = 1.0,
  });

  final HumanPosture posture;

  /// 0.0–1.0 subjective confidence score derived from landmark visibility.
  final double confidence;

  bool get isCritical =>
      posture == HumanPosture.fallen || posture == HumanPosture.wavingForHelp;

  @override
  String toString() =>
      'PostureResult(posture: $posture, confidence: ${confidence.toStringAsFixed(2)})';
}
