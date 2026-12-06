import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:signvoice/features/capture/domain/clip_record.dart';
import 'package:signvoice/features/recognition/domain/landmark_frame.dart';
import 'package:signvoice/features/recognition/domain/landmarker_settings.dart';

HandLandmarks _hand(HandSide side, {double offset = 0}) => HandLandmarks(
  side: side,
  score: 0.973216,
  points: [
    for (var i = 0; i < 21; i++)
      Landmark3(0.1 + i / 100 + offset, 0.5 + offset, -0.0123456),
  ],
);

const _pose = PoseAnchors(
  nose: PosePoint(0.5, 0.2, 0.99),
  leftShoulder: PosePoint(0.7, 0.45, 0.98),
  rightShoulder: PosePoint(0.3, 0.45, 0.97),
);

void main() {
  group('LandmarkFrame', () {
    test('rejects a hand without 21 points', () {
      expect(
        () => HandLandmarks(
          side: HandSide.personLeft,
          score: 1,
          points: const [Landmark3(0, 0, 0)],
        ),
        throwsArgumentError,
      );
    });

    test('rejects more than two hands', () {
      expect(
        () => LandmarkFrame(
          tMs: 0,
          imageWidth: 480,
          imageHeight: 640,
          hands: [
            _hand(HandSide.personLeft),
            _hand(HandSide.personRight),
            _hand(HandSide.personRight),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('writes the plan 4.3 frame format with 5 decimals', () {
      final frame = LandmarkFrame(
        tMs: 1500,
        imageWidth: 480,
        imageHeight: 640,
        hands: [_hand(HandSide.personRight)],
        pose: _pose,
      );
      final json = frame.toClipJson(66);
      expect(json['t_ms'], 66);
      final hands = json['hands']! as List<Object?>;
      final hand = hands.single! as Map<String, Object?>;
      expect(hand['side'], 'person_right');
      expect(hand['score'], 0.97322);
      final lm = hand['lm']! as List<Object?>;
      expect(lm, hasLength(21));
      expect(lm.first, [0.1, 0.5, -0.01235]);
      final pose = json['pose']! as Map<String, Object?>;
      expect(pose.keys, ['nose', 'l_shoulder', 'r_shoulder']);
      expect(pose['l_shoulder'], [0.7, 0.45, 0.98]);
    });

    test('writes pose as null on frames without a fresh pose', () {
      final frame = LandmarkFrame(
        tMs: 0,
        imageWidth: 480,
        imageHeight: 640,
        hands: const [],
      );
      expect(frame.toClipJson(0)['pose'], isNull);
    });

    test('reads back what it writes, through a JSON string', () {
      final frame = LandmarkFrame(
        tMs: 40,
        imageWidth: 480,
        imageHeight: 640,
        hands: [
          _hand(HandSide.personRight),
          _hand(HandSide.personLeft, offset: 0.2),
        ],
        pose: _pose,
      );
      final decoded = jsonDecode(jsonEncode(frame.toClipJson(40)));
      final back = LandmarkFrame.fromClipJson(
        decoded,
        imageWidth: 480,
        imageHeight: 640,
      );
      expect(back.tMs, 40);
      expect(back.hands.map((h) => h.side), [
        HandSide.personRight,
        HandSide.personLeft,
      ]);
      expect(back.hands[1].points[3].x, closeTo(0.33, 1e-9));
      expect(back.pose!.rightShoulder.x, 0.3);
    });

    test('reports a malformed frame instead of crashing', () {
      expect(
        () => LandmarkFrame.fromClipJson(
          {'t_ms': 0, 'hands': 'none', 'pose': null},
          imageWidth: 1,
          imageHeight: 1,
        ),
        throwsFormatException,
      );
      expect(
        () => LandmarkFrame.fromClipJson(
          {
            't_ms': 0,
            'hands': [
              {'side': 'right', 'score': 1, 'lm': <Object>[]},
            ],
            'pose': null,
          },
          imageWidth: 1,
          imageHeight: 1,
        ),
        throwsFormatException,
      );
    });
  });

  group('ClipRecord', () {
    ClipRecord clip() => ClipRecord(
      sign: 'thank_you',
      signer: 'S01',
      session: 'x01',
      camera: CameraFacing.front,
      targetFps: 15,
      device: 'SM-A155F',
      appVersion: '0.1.0',
      dominantHand: 'right',
      landmarker: const LandmarkerSettings(),
      recordedAt: DateTime(2026, 12, 20, 15, 4, 5, 123),
      frames: [
        LandmarkFrame(
          tMs: 1000,
          imageWidth: 480,
          imageHeight: 640,
          hands: const [],
        ),
        LandmarkFrame(
          tMs: 1067,
          imageWidth: 480,
          imageHeight: 640,
          hands: [_hand(HandSide.personRight)],
          pose: _pose,
        ),
      ],
    );

    test('writes the plan 4.3 header', () {
      final json = clip().toJson();
      expect(json['schema'], 1);
      expect(json['contract'], 1);
      expect(json['sign'], 'thank_you');
      expect(json['camera'], 'front');
      expect(json['image_w'], 480);
      expect(json['image_h'], 640);
      expect(json['dominant_hand'], 'right');
      expect(json['recorded_at'], '2026-12-20T15:04:05');
      expect(json['landmarker'], {
        'hand_det': 0.7,
        'hand_presence': 0.7,
        'hand_track': 0.7,
        'num_hands': 2,
        'pose': 'lite',
        'delegate': 'cpu',
        'resolution': 'medium',
      });
    });

    test('makes frame times relative to the first frame', () {
      final frames = clip().toJson()['frames']! as List<Object?>;
      expect(frames.map((f) => (f! as Map<String, Object?>)['t_ms']), [0, 67]);
    });

    test('is one line ending in a newline, named by signer and session', () {
      final record = clip();
      final line = record.toJsonLine();
      expect(line.endsWith('\n'), isTrue);
      expect('\n'.allMatches(line), hasLength(1));
      expect(record.fileName, 'S01_x01.jsonl');
    });

    test('needs at least one frame', () {
      expect(
        () => ClipRecord(
          sign: 'none',
          signer: 'S01',
          session: 'x01',
          camera: CameraFacing.back,
          targetFps: 15,
          device: 'x',
          appVersion: '0.1.0',
          dominantHand: 'right',
          landmarker: const LandmarkerSettings(),
          recordedAt: DateTime(2026),
          frames: const [],
        ),
        throwsArgumentError,
      );
    });
  });
}
