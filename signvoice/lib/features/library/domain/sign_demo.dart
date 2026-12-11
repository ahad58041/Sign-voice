/// One point of a sign recording: origin at the mid-shoulder point, x to the
/// viewer's right, y down, z towards the viewer, one unit is the signer's
/// shoulder width. Depth is reconstructed by `ml/tools/make_sign_demos.py`
/// from bone lengths, so it is a good estimate, not a measurement.
typedef DemoPoint = ({double x, double y, double z});

/// Pose points in a [SignDemoFrame], in the order of `pose_points` in
/// `assets/signs/sign_demos.json` (written by `ml/tools/make_sign_demos.py`).
abstract final class DemoPose {
  static const int nose = 0;
  static const int leftEyeOuter = 1;
  static const int rightEyeOuter = 2;
  static const int mouthLeft = 3;
  static const int mouthRight = 4;
  static const int leftShoulder = 5;
  static const int rightShoulder = 6;
  static const int leftElbow = 7;
  static const int rightElbow = 8;
  static const int leftWrist = 9;
  static const int rightWrist = 10;

  /// MediaPipe pose indices of the points above, as the file lists them.
  static const List<int> mediaPipeIndices = [
    0,
    3,
    6,
    9,
    10,
    11,
    12,
    13,
    14,
    15,
    16,
  ];
}

/// One frame of a sign recording: body points and the two hands (21 points
/// each), a hand being null while it is out of view.
class SignDemoFrame {
  const SignDemoFrame({required this.pose, this.right, this.left});

  final List<DemoPoint> pose;

  /// The signer's right hand (on the viewer's left, as in a video of them).
  final List<DemoPoint>? right;

  /// The signer's left hand.
  final List<DemoPoint>? left;
}

/// How one sign moves, from a real signer's landmarks (ISLR, plan 12.0).
class SignDemo {
  const SignDemo({required this.fps, required this.frames});

  final double fps;
  final List<SignDemoFrame> frames;

  /// Length of the recorded movement at normal speed.
  Duration get duration =>
      Duration(microseconds: (frames.length / fps * 1e6).round());

  /// The frame where the dominant hand is furthest from its first position:
  /// the clearest still picture of the sign.
  SignDemoFrame get keyFrame => frames[keyFrameIndex];

  /// Index of [keyFrame]. `tools/avatar/pack.py` picks the same frame for
  /// the sign's still picture.
  int get keyFrameIndex {
    final first = frames.first.right ?? frames.first.left;
    var best = frames.length ~/ 2;
    if (first == null) return best;
    var bestDistance = -1.0;
    for (var i = 0; i < frames.length; i++) {
      final hand = frames[i].right ?? frames[i].left;
      if (hand == null) continue;
      final dx = hand[8].x - first[8].x;
      final dy = hand[8].y - first[8].y;
      final dz = hand[8].z - first[8].z;
      final distance = dx * dx + dy * dy + dz * dz;
      if (distance > bestDistance) {
        bestDistance = distance;
        best = i;
      }
    }
    return best;
  }
}

/// The parsed `sign_demos.json`: one [SignDemo] per sign id.
class SignDemoSet {
  const SignDemoSet({required this.source, required this.demos});

  /// The file format version this code reads (2: points with depth).
  static const int version = 2;

  /// Where the landmarks come from, shown under the drawing.
  final String source;
  final Map<String, SignDemo> demos;

  SignDemo? operator [](String signId) => demos[signId];

  /// Reads the file. Throws [FormatException] when it does not match
  /// version 2 (wrong version, pose point order or point counts).
  factory SignDemoSet.fromJson(Map<String, Object?> json) {
    if (json['version'] != version) {
      throw FormatException('sign_demos.json version ${json['version']}');
    }
    final posePoints = (json['pose_points'] as List<Object?>?)?.cast<int>();
    if (posePoints == null ||
        posePoints.join(',') != DemoPose.mediaPipeIndices.join(',')) {
      throw const FormatException('sign_demos.json pose_points changed');
    }
    final fps = (json['fps'] as num).toDouble();
    final signs = json['signs'] as Map<String, Object?>;
    return SignDemoSet(
      source: json['source'] as String? ?? '',
      demos: {
        for (final MapEntry(:key, :value) in signs.entries)
          key: SignDemo(
            fps: fps,
            frames: [
              for (final frame
                  in (value as Map<String, Object?>)['frames'] as List<Object?>)
                _frame(frame as Map<String, Object?>),
            ],
          ),
      },
    );
  }

  static SignDemoFrame _frame(Map<String, Object?> json) => SignDemoFrame(
    pose: _points(json['pose'], DemoPose.mediaPipeIndices.length)!,
    right: _points(json['right'], 21),
    left: _points(json['left'], 21),
  );

  static List<DemoPoint>? _points(Object? raw, int count) {
    if (raw == null) return null;
    final values = (raw as List<Object?>).cast<num>();
    if (values.length != count * 3) {
      throw FormatException(
        'expected ${count * 3} numbers, got ${values.length}',
      );
    }
    return [
      for (var i = 0; i < count; i++)
        (
          x: values[3 * i].toDouble(),
          y: values[3 * i + 1].toDouble(),
          z: values[3 * i + 2].toDouble(),
        ),
    ];
  }
}
