import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:signvoice/features/recognition/data/landmarker_channel_codec.dart';
import 'package:signvoice/features/recognition/domain/landmark_frame.dart';

/// A `process` reply shaped like the Kotlin side sends it: DoubleArray
/// values arrive in Dart as Float64List.
Map<String, Object?> _reply({Object? pose = _noPose, Object? lm}) => {
  'generation': 3,
  'tMs': 1234,
  'imageW': 480,
  'imageH': 640,
  'hands': [
    {
      'side': 'person_left',
      'score': 0.91,
      'lm': lm ?? Float64List.fromList(List.generate(63, (i) => i / 100)),
    },
  ],
  'pose': identical(pose, _noPose)
      ? {
          'nose': Float64List.fromList([0.5, 0.2, 0.99]),
          'l_shoulder': Float64List.fromList([0.7, 0.45, 0.9]),
          'r_shoulder': Float64List.fromList([0.3, 0.45, 0.8]),
        }
      : pose,
  'nativeMs': 21.5,
  'stageMs': Float64List.fromList([8, 10, 3.5]),
};

const Object _noPose = Object();

void main() {
  test('parses a full reply into a typed frame', () {
    final result = LandmarkerChannelCodec.parseProcessResult(_reply());
    expect(result.generation, 3);
    expect(result.nativeMs, 21.5);
    expect(result.stageMs, [8, 10, 3.5]);
    final frame = result.frame;
    expect(frame.tMs, 1234);
    expect(frame.imageWidth, 480);
    final hand = frame.hands.single;
    expect(hand.side, HandSide.personLeft);
    expect(hand.points[1].x, closeTo(0.03, 1e-12));
    expect(hand.points[1].z, closeTo(0.05, 1e-12));
    expect(frame.pose!.leftShoulder.visibility, 0.9);
  });

  test('keeps a null pose (pose did not run on this frame)', () {
    final result = LandmarkerChannelCodec.parseProcessResult(
      _reply(pose: null),
    );
    expect(result.frame.pose, isNull);
  });

  test('rejects a hand with the wrong number of values', () {
    expect(
      () => LandmarkerChannelCodec.parseProcessResult(
        _reply(lm: Float64List(60)),
      ),
      throwsFormatException,
    );
  });

  test('rejects non-finite numbers', () {
    final lm = Float64List(63)..[5] = double.nan;
    expect(
      () => LandmarkerChannelCodec.parseProcessResult(_reply(lm: lm)),
      throwsFormatException,
    );
  });

  test('rejects an unknown side and a malformed reply', () {
    final reply = _reply();
    (reply['hands']! as List<Object?>)[0] = {
      'side': 'Left',
      'score': 1.0,
      'lm': Float64List(63),
    };
    expect(
      () => LandmarkerChannelCodec.parseProcessResult(reply),
      throwsFormatException,
    );
    expect(
      () => LandmarkerChannelCodec.parseProcessResult(null),
      throwsFormatException,
    );
  });
}
