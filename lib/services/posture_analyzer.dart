import 'dart:math' as math;

import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import 'human_posture.dart';

/// Pure-Dart algorithm that classifies a [Pose] (from ML Kit) into one of the
/// [HumanPosture] states.  No IO — no async — easily unit-tested.
///
/// ## Fall detection
/// The trunk angle is computed from the shoulder mid-point to the hip
/// mid-point. When the body is **vertical** (standing) that vector points
/// mostly **downward** (large ΔY, small ΔX), giving a high `dy/dx` ratio.
/// When the body is **horizontal** (lying) ΔY ≈ 0, so the ratio collapses.
/// We classify as fallen when `|angle_from_vertical| > _kFallAngleThreshold`.
///
/// ## Wave detection
/// At least one wrist must be **above the nose** (y_wrist < y_nose in image
/// coords).  We record the wrist-X position into a ring buffer.  A direction
/// reversal (sign change in consecutive deltas) increments a counter.  Three
/// or more reversals within the buffer window (~0.5 s at 30 fps) is a wave.
class PostureAnalyzer {
  PostureAnalyzer({
    double fallAngleDegrees = 45.0,
    int waveHistorySize = 18,
    int waveReversalsRequired = 3,
    double minVisibility = 0.4,
  })  : _kFallAngleRad = fallAngleDegrees * math.pi / 180.0,
        _kWaveHistorySize = waveHistorySize,
        _kWaveReversals = waveReversalsRequired,
        _kMinVisibility = minVisibility;

  final double _kFallAngleRad;
  final int _kWaveHistorySize;
  final int _kWaveReversals;
  final double _kMinVisibility;

  /// Ring buffer of wrist-X positions used for wave detection across frames.
  final List<double> _wristXHistory = [];

  // ──────────────────────────────────────────────────────────────────────────

  /// Classify [pose] and return a [PostureResult].
  PostureResult analyze(Pose pose) {
    // ── 1. Wave detection (Priority) ──────────────────────────────────────
    final waveResult = _detectWave(pose);
    if (waveResult != null) return waveResult;

    // ── 2. Fall detection ─────────────────────────────────────────────────
    final fallResult = _detectFall(pose);
    if (fallResult != null) return fallResult;

    // ── 3. Default: Unknown (Not enough landmarks) ────────────────────────
    _recordWristX(null); // keep buffer advancing even when not waving
    return const PostureResult(posture: HumanPosture.unknown);
  }

  /// Call [reset] when the tracked person disappears from the frame so that
  /// stale wrist-history data does not contaminate the next person.
  void reset() => _wristXHistory.clear();

  // ── Private helpers ───────────────────────────────────────────────────────

  PostureResult? _detectFall(Pose pose) {
    final lShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final rShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    final lHip = pose.landmarks[PoseLandmarkType.leftHip];
    final rHip = pose.landmarks[PoseLandmarkType.rightHip];

    // Pick the most visible shoulder and hip (when falling sideways, one side is often hidden)
    final shoulder = _getBestLandmark(lShoulder, rShoulder);
    final hip = _getBestLandmark(lHip, rHip);

    if (shoulder == null || hip == null) return null;

    final dx = hip.x - shoulder.x;
    final dy = hip.y - shoulder.y; // positive = hip is lower than shoulder

    // Angle from the downward vertical axis.
    // atan2(|dx|, |dy|) → 0° when vertical, 90° when horizontal.
    final angleFromVertical = math.atan2(dx.abs(), dy.abs());

    if (angleFromVertical > _kFallAngleRad) {
      // Confidence proportional to how far past the threshold we are.
      final conf = ((angleFromVertical - _kFallAngleRad) /
              (math.pi / 2 - _kFallAngleRad))
          .clamp(0.0, 1.0);
      return PostureResult(posture: HumanPosture.fallen, confidence: conf);
    }
    
    // If we have valid landmarks and angle is not fallen, we are standing
    return const PostureResult(posture: HumanPosture.standing, confidence: 0.8);
  }

  PoseLandmark? _getBestLandmark(PoseLandmark? a, PoseLandmark? b) {
    if (a != null && a.likelihood >= _kMinVisibility && (b == null || a.likelihood >= b.likelihood)) return a;
    if (b != null && b.likelihood >= _kMinVisibility) return b;
    return null;
  }

  PostureResult? _detectWave(Pose pose) {
    final nose = pose.landmarks[PoseLandmarkType.nose];
    final lWrist = pose.landmarks[PoseLandmarkType.leftWrist];
    final rWrist = pose.landmarks[PoseLandmarkType.rightWrist];

    if (nose == null || nose.likelihood < _kMinVisibility) {
      _recordWristX(null);
      return null;
    }

    // Pick the wrist that is highest AND above the nose.
    PoseLandmark? activeWrist;
    if (_isAboveNose(lWrist, nose) && _isAboveNose(rWrist, nose)) {
      // Both arms up — pick the one with better visibility.
      activeWrist = (lWrist!.likelihood >= rWrist!.likelihood) ? lWrist : rWrist;
    } else if (_isAboveNose(lWrist, nose)) {
      activeWrist = lWrist;
    } else if (_isAboveNose(rWrist, nose)) {
      activeWrist = rWrist;
    }

    if (activeWrist == null) {
      _recordWristX(null);
      return null;
    }

    _recordWristX(activeWrist.x);

    final reversals = _countReversals();
    if (reversals >= _kWaveReversals) {
      final conf = (reversals / (_kWaveHistorySize / 2)).clamp(0.0, 1.0);
      return PostureResult(posture: HumanPosture.wavingForHelp, confidence: conf);
    }
    return null;
  }

  bool _isAboveNose(PoseLandmark? wrist, PoseLandmark nose) {
    if (wrist == null) return false;
    if (wrist.likelihood < _kMinVisibility) return false;
    // In image coordinates Y increases downward, so "above" means smaller Y.
    return wrist.y < nose.y;
  }

  void _recordWristX(double? x) {
    if (x != null) {
      _wristXHistory.add(x);
    } else {
      // Push a sentinel that does NOT contribute to reversals but keeps the
      // buffer length correct so old samples expire.
      if (_wristXHistory.isNotEmpty) {
        _wristXHistory.add(_wristXHistory.last); // flat → no reversal
      }
    }
    while (_wristXHistory.length > _kWaveHistorySize) {
      _wristXHistory.removeAt(0);
    }
  }

  int _countReversals() {
    if (_wristXHistory.length < 3) return 0;
    int count = 0;
    for (int i = 2; i < _wristXHistory.length; i++) {
      final prev = _wristXHistory[i - 1] - _wristXHistory[i - 2];
      final curr = _wristXHistory[i] - _wristXHistory[i - 1];
      // Sign change with non-trivial magnitude (avoids noise micro-reversals).
      if (prev * curr < 0 && prev.abs() > 2.0 && curr.abs() > 2.0) {
        count++;
      }
    }
    return count;
  }

  bool _allVisible(List<PoseLandmark?> landmarks) {
    return landmarks.every(
      (l) => l != null && l.likelihood >= _kMinVisibility,
    );
  }
}
