import 'package:signvoice/features/recognition/domain/landmark_frame.dart';

/// A parsed `process` reply from the Kotlin landmarker channel.
class ChannelResult {
  const ChannelResult({
    required this.generation,
    required this.frame,
    required this.nativeMs,
    required this.stageMs,
  });

  final int generation;
  final LandmarkFrame frame;
  final double nativeMs;

  /// Kotlin time per stage: NV21 conversion, hands, pose.
  final List<double> stageMs;
}

/// Turns the untyped maps of the landmarker channel into typed objects
/// right at the boundary (CLAUDE.md section 6). The shape is documented at
/// the top of `platform_landmark_source.dart` and `LandmarkerChannel.kt`.
abstract final class LandmarkerChannelCodec {
  /// Parses a `process` reply. Throws [FormatException] when a value is
  /// missing, has the wrong type or is out of range.
  static ChannelResult parseProcessResult(Object? reply) {
    if (reply case {
      'generation': final int generation,
      'tMs': final int tMs,
      'imageW': final int imageW,
      'imageH': final int imageH,
      'hands': final List<Object?> hands,
      'pose': final Object? pose,
      'nativeMs': final num nativeMs,
      'stageMs': final List<Object?> stageMs,
    }) {
      if (stageMs.length != 3) {
        throw const FormatException('stageMs has three values');
      }
      if (imageW <= 0 || imageH <= 0) {
        throw FormatException('Bad image size ${imageW}x$imageH');
      }
      return ChannelResult(
        generation: generation,
        nativeMs: nativeMs.toDouble(),
        stageMs: [for (final v in stageMs) _number(v)],
        frame: LandmarkFrame(
          tMs: tMs,
          imageWidth: imageW,
          imageHeight: imageH,
          hands: [for (final hand in hands) _hand(hand)],
          pose: pose == null ? null : _pose(pose),
        ),
      );
    }
    throw const FormatException('Malformed process reply');
  }

  static HandLandmarks _hand(Object? json) {
    if (json case {
      'side': final String side,
      'score': final num score,
      'lm': final List<Object?> lm,
    }) {
      if (lm.length != HandLandmarks.pointCount * 3) {
        throw FormatException('A hand has ${lm.length} values, expected 63');
      }
      final values = [for (final v in lm) _number(v)];
      return HandLandmarks(
        side: HandSide.parse(side),
        score: score.toDouble(),
        points: [
          for (var i = 0; i < HandLandmarks.pointCount; i++)
            Landmark3(values[i * 3], values[i * 3 + 1], values[i * 3 + 2]),
        ],
      );
    }
    throw const FormatException('Malformed hand');
  }

  static PoseAnchors _pose(Object? json) {
    if (json case {
      'nose': final List<Object?> nose,
      'l_shoulder': final List<Object?> left,
      'r_shoulder': final List<Object?> right,
    }) {
      return PoseAnchors(
        nose: _posePoint(nose),
        leftShoulder: _posePoint(left),
        rightShoulder: _posePoint(right),
      );
    }
    throw const FormatException('Malformed pose');
  }

  static PosePoint _posePoint(List<Object?> json) {
    if (json.length != 3) {
      throw const FormatException('A pose point is x, y, v');
    }
    return PosePoint(_number(json[0]), _number(json[1]), _number(json[2]));
  }

  static double _number(Object? value) {
    if (value is num && value.isFinite) return value.toDouble();
    throw FormatException('Not a finite number: $value');
  }
}
