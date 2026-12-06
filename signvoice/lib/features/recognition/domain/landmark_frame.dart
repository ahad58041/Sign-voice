/// One processed camera frame: up to two hands and three pose anchor points,
/// in the canonical frame of plan 4.1 (upright, not mirrored, x and y
/// normalised to 0..1 by image width and height).
///
/// Plain Dart, so the contract and feature code can be tested on the laptop.
/// [toClipJson] and [LandmarkFrame.fromClipJson] read and write the frame
/// format of clip schema 1 (plan 4.3).
library;

/// Which of the signer's own hands MediaPipe saw (plan 4.1).
enum HandSide {
  personRight('person_right'),
  personLeft('person_left');

  const HandSide(this.wireName);

  /// The name used on the channel and in clip files.
  final String wireName;

  /// Parses [name]; throws [FormatException] on anything else.
  static HandSide parse(String name) {
    for (final side in values) {
      if (side.wireName == name) return side;
    }
    throw FormatException('Unknown hand side "$name"');
  }
}

/// One landmark with normalised x and y and MediaPipe's relative z.
class Landmark3 {
  const Landmark3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;
}

/// One pose point: normalised x and y and MediaPipe's visibility.
class PosePoint {
  const PosePoint(this.x, this.y, this.visibility);

  final double x;
  final double y;
  final double visibility;
}

/// One detected hand.
class HandLandmarks {
  HandLandmarks({
    required this.side,
    required this.score,
    required List<Landmark3> points,
  }) : points = List.unmodifiable(points) {
    if (points.length != pointCount) {
      throw ArgumentError.value(
        points.length,
        'points',
        'a hand has $pointCount landmarks',
      );
    }
  }

  /// MediaPipe's hand model has 21 landmarks.
  static const int pointCount = 21;

  final HandSide side;

  /// MediaPipe's handedness score for [side], 0..1.
  final double score;

  final List<Landmark3> points;
}

/// The three pose landmarks SignVoice keeps (plan 4.3). Names follow
/// MediaPipe and mean the person's own side (plan 4.1).
class PoseAnchors {
  const PoseAnchors({
    required this.nose,
    required this.leftShoulder,
    required this.rightShoulder,
  });

  final PosePoint nose;
  final PosePoint leftShoulder;
  final PosePoint rightShoulder;
}

/// One processed frame.
class LandmarkFrame {
  LandmarkFrame({
    required this.tMs,
    required this.imageWidth,
    required this.imageHeight,
    required List<HandLandmarks> hands,
    this.pose,
  }) : hands = List.unmodifiable(hands) {
    if (hands.length > 2) {
      throw ArgumentError.value(hands.length, 'hands', 'at most two hands');
    }
  }

  /// Frame time in milliseconds on the session clock (plan 4.6).
  final int tMs;

  /// Upright image size in pixels (portrait: width < height).
  final int imageWidth;
  final int imageHeight;

  final List<HandLandmarks> hands;

  /// Null when pose did not run on this frame (plan 4.2).
  final PoseAnchors? pose;

  /// The frame as one entry of a clip's `frames` list, with [tMs] replaced
  /// by [relativeTMs] (time since the clip's first frame) and numbers
  /// rounded to 5 decimals (plan 4.3).
  Map<String, Object?> toClipJson(int relativeTMs) {
    return {
      't_ms': relativeTMs,
      'hands': [
        for (final hand in hands)
          {
            'side': hand.side.wireName,
            'score': _round(hand.score),
            'lm': [
              for (final p in hand.points)
                [_round(p.x), _round(p.y), _round(p.z)],
            ],
          },
      ],
      'pose': switch (pose) {
        null => null,
        final PoseAnchors p => {
          'nose': _posePoint(p.nose),
          'l_shoulder': _posePoint(p.leftShoulder),
          'r_shoulder': _posePoint(p.rightShoulder),
        },
      },
    };
  }

  /// Reads one entry of a clip's `frames` list. [imageWidth] and
  /// [imageHeight] come from the clip header. Throws [FormatException] when
  /// the entry does not follow schema 1.
  static LandmarkFrame fromClipJson(
    Object? json, {
    required int imageWidth,
    required int imageHeight,
  }) {
    if (json case {
      't_ms': final int tMs,
      'hands': final List<Object?> hands,
      'pose': final Object? pose,
    }) {
      return LandmarkFrame(
        tMs: tMs,
        imageWidth: imageWidth,
        imageHeight: imageHeight,
        hands: [for (final hand in hands) _parseHand(hand)],
        pose: pose == null ? null : _parsePose(pose),
      );
    }
    throw const FormatException('A frame needs t_ms, hands and pose');
  }

  static HandLandmarks _parseHand(Object? json) {
    if (json case {
      'side': final String side,
      'score': final num score,
      'lm': final List<Object?> lm,
    }) {
      return HandLandmarks(
        side: HandSide.parse(side),
        score: score.toDouble(),
        points: [
          for (final p in lm)
            switch (p) {
              [final num x, final num y, final num z] => Landmark3(
                x.toDouble(),
                y.toDouble(),
                z.toDouble(),
              ),
              _ => throw const FormatException('A landmark is [x, y, z]'),
            },
        ],
      );
    }
    throw const FormatException('A hand needs side, score and lm');
  }

  static PoseAnchors _parsePose(Object? json) {
    if (json case {
      'nose': final Object? nose,
      'l_shoulder': final Object? left,
      'r_shoulder': final Object? right,
    }) {
      return PoseAnchors(
        nose: _parsePosePoint(nose),
        leftShoulder: _parsePosePoint(left),
        rightShoulder: _parsePosePoint(right),
      );
    }
    throw const FormatException('A pose needs nose, l_shoulder and r_shoulder');
  }

  static PosePoint _parsePosePoint(Object? json) => switch (json) {
    [final num x, final num y, final num v] => PosePoint(
      x.toDouble(),
      y.toDouble(),
      v.toDouble(),
    ),
    _ => throw const FormatException('A pose point is [x, y, v]'),
  };

  static List<double> _posePoint(PosePoint p) => [
    _round(p.x),
    _round(p.y),
    _round(p.visibility),
  ];

  /// Rounds to 5 decimals, the precision of clip files (plan 4.3).
  static double _round(double value) =>
      (value * 100000).roundToDouble() / 100000;
}
