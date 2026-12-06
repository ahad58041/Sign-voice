/// The landmark contract shared with the Python training code (plan 4.2 and
/// 4.4), ported line by line from `ml/src/contract.py`.
///
/// Frames arrive one at a time from the camera; [GridSampler] turns them
/// into frames on a fixed time grid (sample and hold), and [FeatureExtractor]
/// turns each grid frame into the 90 features of feature version 1. Parity
/// tests compare both with fixtures written by the Python code.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:signvoice/features/recognition/domain/landmark_frame.dart';

/// Contract and feature numbers (plan 4.2 and 4.4).
abstract final class LandmarkContract {
  /// A hand slot is held for at most this many grid frames (plan 4.2).
  static const int handHoldFrames = 2;

  /// A pose is held for at most this long (plan 4.2).
  static const double poseHoldSeconds = 1.0;

  /// Palm size and shoulder width are clamped to this before dividing.
  static const double minScale = 0.02;

  /// A lone hand is placed by its side label only at this score or above.
  static const double sideScoreMin = 0.8;

  /// Values per hand: 42 shape, 2 location, 1 presence.
  static const int featuresPerHand = 45;

  /// Values per frame for feature version 1.
  static const int featureSize = 2 * featuresPerHand;

  static const int wrist = 0;
  static const int middleMcp = 9;
}

/// One frame on the fixed time grid after sample and hold (plan 4.2).
class GridFrame {
  const GridFrame({
    required this.hands,
    required this.pose,
    required this.aspect,
  });

  /// The hands held for this grid frame (empty when the hold ran out).
  final List<HandLandmarks> hands;

  /// The pose held for this grid frame, or null after more than 1 s.
  final PoseAnchors? pose;

  /// Image width over height of the frame the values came from.
  final double aspect;
}

/// Samples incoming frames onto a grid with step 1/[fps] seconds.
///
/// Each grid frame takes the most recent frame at or before its time; hands
/// are held for [LandmarkContract.handHoldFrames] grid frames and the pose
/// for [LandmarkContract.poseHoldSeconds]. Nothing is interpolated, so the
/// result is the same whether frames come live or from a file.
class GridSampler {
  GridSampler(this.fps) : _stepMs = 1000.0 / fps;

  final double fps;
  final double _stepMs;

  final List<LandmarkFrame> _pending = [];
  int? _originMs;
  int _nextIndex = 0;
  List<HandLandmarks> _lastHands = const [];
  int _handsAge = 1 << 30;
  PoseAnchors? _lastPose;
  double _poseTMs = double.negativeInfinity;
  double _aspect = 0.75;

  /// Adds one frame and returns the grid frames that became complete.
  List<GridFrame> add(LandmarkFrame frame) {
    final origin = _originMs ??= frame.tMs;
    final t = (frame.tMs - origin).toDouble();
    final out = <GridFrame>[];
    // Grid points before this frame use only the frames received earlier.
    while (_nextIndex * _stepMs < t - 1e-6) {
      out.add(_emit(_nextIndex * _stepMs, origin));
    }
    _pending.add(frame);
    if ((_nextIndex * _stepMs - t).abs() <= 1e-6) {
      out.add(_emit(_nextIndex * _stepMs, origin));
    }
    return out;
  }

  /// Forgets everything (plan 4.2 resets: start, camera switch, wake).
  void reset() {
    _pending.clear();
    _originMs = null;
    _nextIndex = 0;
    _lastHands = const [];
    _handsAge = 1 << 30;
    _lastPose = null;
    _poseTMs = double.negativeInfinity;
  }

  GridFrame _emit(double gridT, int origin) {
    LandmarkFrame? fresh;
    var used = 0;
    for (final f in _pending) {
      if (f.tMs - origin > gridT + 1e-6) break;
      fresh = f;
      used++;
      if (f.pose != null) {
        _lastPose = f.pose;
        _poseTMs = (f.tMs - origin).toDouble();
      }
      _aspect = f.imageWidth / f.imageHeight;
    }
    _pending.removeRange(0, used);
    if (fresh != null && fresh.hands.isNotEmpty) {
      _lastHands = fresh.hands;
      _handsAge = 0;
    } else {
      _handsAge++;
    }
    final hands = _handsAge <= LandmarkContract.handHoldFrames
        ? _lastHands
        : const <HandLandmarks>[];
    final poseAgeS = (gridT - _poseTMs) / 1000.0;
    final pose =
        _lastPose != null && poseAgeS <= LandmarkContract.poseHoldSeconds
        ? _lastPose
        : null;
    _nextIndex++;
    return GridFrame(hands: hands, pose: pose, aspect: _aspect);
  }
}

/// Shoulder midpoint and width with x scaled by the aspect ratio.
class ShoulderAnchor {
  const ShoulderAnchor(this.midX, this.midY, this.width);

  final double midX;
  final double midY;
  final double width;

  /// Null when there is no pose or the shoulders are too close (plan 4.4).
  static ShoulderAnchor? of(PoseAnchors? pose, double aspect) {
    if (pose == null) return null;
    final lx = pose.leftShoulder.x * aspect;
    final ly = pose.leftShoulder.y;
    final rx = pose.rightShoulder.x * aspect;
    final ry = pose.rightShoulder.y;
    final width = _hypot(lx - rx, ly - ry);
    if (width < LandmarkContract.minScale) return null;
    return ShoulderAnchor((lx + rx) / 2, (ly + ry) / 2, width);
  }
}

/// Plan 4.2 `canClassify`: the newest grid frame has a usable pose.
bool canClassify(GridFrame newest) =>
    ShoulderAnchor.of(newest.pose, newest.aspect) != null;

/// Turns grid frames into feature vectors (plan 4.4), keeping the slot
/// memory that rule 3c needs from one frame to the next.
class FeatureExtractor {
  FeatureExtractor({required this.leftHanded});

  /// Mirrors every frame so the dominant hand is always "right" (step 2).
  final bool leftHanded;

  final List<_Point?> _prevWrists = [null, null];

  /// Forgets the previous frame (plan 4.2 resets).
  void reset() {
    _prevWrists[0] = null;
    _prevWrists[1] = null;
  }

  /// The 90 features, or null when the frame has no usable pose.
  Float32List? features(GridFrame frame) {
    final aspect = frame.aspect;
    var pose = frame.pose;
    if (pose != null && leftHanded) {
      pose = PoseAnchors(
        nose: PosePoint(1 - pose.nose.x, pose.nose.y, pose.nose.visibility),
        leftShoulder: PosePoint(
          1 - pose.rightShoulder.x,
          pose.rightShoulder.y,
          pose.rightShoulder.visibility,
        ),
        rightShoulder: PosePoint(
          1 - pose.leftShoulder.x,
          pose.leftShoulder.y,
          pose.leftShoulder.visibility,
        ),
      );
    }
    final anchor = ShoulderAnchor.of(pose, aspect);
    final hands = [
      for (final h in frame.hands) _CanonicalHand.of(h, aspect, leftHanded),
    ];
    final slots = _assignSlots(hands, anchor?.midX);
    for (var i = 0; i < 2; i++) {
      final s = slots[i];
      _prevWrists[i] = s == null ? null : s[LandmarkContract.wrist];
    }
    if (anchor == null) return null;
    final out = Float32List(LandmarkContract.featureSize);
    for (var i = 0; i < 2; i++) {
      final s = slots[i];
      if (s != null) {
        _writeHand(out, i * LandmarkContract.featuresPerHand, s, anchor);
      }
    }
    return out;
  }

  /// Plan 4.4 step 3: returns [dominant, non-dominant].
  List<List<_Point>?> _assignSlots(List<_CanonicalHand> hands, double? midX) {
    final slots = <List<_Point>?>[null, null];
    if (hands.isEmpty) return slots;
    final havePrev = _prevWrists[0] != null || _prevWrists[1] != null;

    // Rule a: two hands with different sides.
    if (hands.length == 2 && hands[0].side != hands[1].side) {
      for (final h in hands) {
        slots[h.side == HandSide.personRight ? 0 : 1] = h.points;
      }
      return slots;
    }
    // Rule b: one sure hand.
    if (hands.length == 1 && hands[0].score >= LandmarkContract.sideScoreMin) {
      slots[hands[0].side == HandSide.personRight ? 0 : 1] = hands[0].points;
      return slots;
    }
    // Rule c: from the previous grid frame.
    if (havePrev) {
      if (hands.length == 1) {
        final p = hands[0].points;
        final d0 = _dist(p, _prevWrists[0]);
        final d1 = _dist(p, _prevWrists[1]);
        slots[d0 <= d1 ? 0 : 1] = p;
        return slots;
      }
      final a = hands[0].points;
      final b = hands[1].points;
      final keep = _dist(a, _prevWrists[0]) + _dist(b, _prevWrists[1]);
      final swap = _dist(b, _prevWrists[0]) + _dist(a, _prevWrists[1]);
      if (keep < swap ||
          (keep == swap &&
              a[LandmarkContract.wrist].x <= b[LandmarkContract.wrist].x)) {
        return [a, b];
      }
      return [b, a];
    }
    // Rule d: no previous frame.
    if (hands.length == 1) {
      final p = hands[0].points;
      if (midX == null || p[LandmarkContract.wrist].x < midX) {
        slots[0] = p;
      } else {
        slots[1] = p;
      }
      return slots;
    }
    final a = hands[0].points;
    final b = hands[1].points;
    return a[LandmarkContract.wrist].x <= b[LandmarkContract.wrist].x
        ? [a, b]
        : [b, a];
  }

  static double _dist(List<_Point> hand, _Point? prev) {
    if (prev == null) return double.infinity;
    final w = hand[LandmarkContract.wrist];
    return _hypot(w.x - prev.x, w.y - prev.y);
  }

  static void _writeHand(
    Float32List out,
    int start,
    List<_Point> points,
    ShoulderAnchor anchor,
  ) {
    final wrist = points[LandmarkContract.wrist];
    final mcp = points[LandmarkContract.middleMcp];
    final palm = math.max(
      math.sqrt(
        math.pow(mcp.x - wrist.x, 2) +
            math.pow(mcp.y - wrist.y, 2) +
            math.pow(mcp.z - wrist.z, 2),
      ),
      LandmarkContract.minScale,
    );
    for (var i = 0; i < HandLandmarks.pointCount; i++) {
      out[start + 2 * i] = (points[i].x - wrist.x) / palm;
      out[start + 2 * i + 1] = (points[i].y - wrist.y) / palm;
    }
    out[start + 42] = (wrist.x - anchor.midX) / anchor.width;
    out[start + 43] = (wrist.y - anchor.midY) / anchor.width;
    out[start + 44] = 1;
  }
}

/// A landmark after aspect scaling and the left-handed mirror.
class _Point {
  const _Point(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;
}

class _CanonicalHand {
  const _CanonicalHand(this.points, this.side, this.score);

  final List<_Point> points;
  final HandSide side;
  final double score;

  static _CanonicalHand of(HandLandmarks h, double aspect, bool leftHanded) {
    var side = h.side;
    final points = [
      for (final p in h.points)
        _Point(
          leftHanded ? aspect - p.x * aspect : p.x * aspect,
          p.y,
          p.z * aspect,
        ),
    ];
    if (leftHanded) {
      side = side == HandSide.personRight
          ? HandSide.personLeft
          : HandSide.personRight;
    }
    return _CanonicalHand(points, side, h.score);
  }
}

double _hypot(double a, double b) => math.sqrt(a * a + b * b);
