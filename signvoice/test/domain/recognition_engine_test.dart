import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:signvoice/features/recognition/domain/landmark_frame.dart';
import 'package:signvoice/features/recognition/domain/model_info.dart';
import 'package:signvoice/features/recognition/domain/prediction_stabiliser.dart';
import 'package:signvoice/features/recognition/domain/recognition_engine.dart';

Map<String, Object?> infoJson({
  int contract = 1,
  int featureVersion = 1,
  List<String> labels = const ['none', 'hello', 'bye'],
}) => {
  'feature_version': featureVersion,
  'contract': contract,
  'fps': 10.0,
  'window': 4,
  'feature_size': 90,
  'labels': labels,
  'thresholds': {'hello': 0.8, 'bye': 0.6},
  'stabiliser': {
    'tick_s': 0.2,
    'streak': 3,
    'gap_s': 0.5,
    'repeat_gap_s': 1.0,
    'no_hands_s': 1.0,
  },
};

final info = ModelInfo.parse(infoJson());

List<double> probs(String label, double p) {
  final out = List<double>.filled(3, (1 - p) / 2);
  out[info.labels.indexOf(label)] = p;
  return out;
}

LandmarkFrame frame(int tMs, {bool hand = true, bool pose = true}) {
  return LandmarkFrame(
    tMs: tMs,
    imageWidth: 480,
    imageHeight: 640,
    hands: [
      if (hand)
        HandLandmarks(
          side: HandSide.personRight,
          score: 0.95,
          points: [
            for (var i = 0; i < 21; i++)
              Landmark3(0.4 + 0.01 * i, 0.6 - 0.01 * i, 0),
          ],
        ),
    ],
    pose: pose
        ? const PoseAnchors(
            nose: PosePoint(0.5, 0.25, 1),
            leftShoulder: PosePoint(0.7, 0.45, 1),
            rightShoulder: PosePoint(0.3, 0.45, 1),
          )
        : null,
  );
}

void main() {
  group('ModelInfo', () {
    test('parses a valid file', () {
      expect(info.labels, ['none', 'hello', 'bye']);
      expect(info.thresholds['bye'], 0.6);
      expect(info.stabiliser.streak, 3);
    });

    test('rejects another contract or feature version', () {
      expect(
        () => ModelInfo.parse(infoJson(contract: 2)),
        throwsA(isA<ModelInfoException>()),
      );
      expect(
        () => ModelInfo.parse(infoJson(featureVersion: 2)),
        throwsA(isA<ModelInfoException>()),
      );
    });

    test('rejects labels that do not start with none', () {
      expect(
        () => ModelInfo.parse(infoJson(labels: ['hello', 'none', 'bye'])),
        throwsA(isA<ModelInfoException>()),
      );
    });

    test('checks labels.txt', () {
      info.checkLabelsFile('none\nhello\nbye\n');
      expect(
        () => info.checkLabelsFile('none\nbye\nhello\n'),
        throwsA(isA<ModelInfoException>()),
      );
    });
  });

  group('PredictionStabiliser', () {
    test('fires after three agreeing ticks, not before', () {
      final s = PredictionStabiliser(info);
      expect(s.onTick(probs('hello', 0.9), 0), isNull);
      expect(s.onTick(probs('hello', 0.9), 0.2), isNull);
      final e = s.onTick(probs('hello', 0.9), 0.4);
      expect(e?.label, 'hello');
    });

    test('below the threshold counts as none', () {
      final s = PredictionStabiliser(info);
      for (var i = 0; i < 5; i++) {
        expect(s.onTick(probs('hello', 0.7), i * 0.2), isNull);
      }
    });

    test('holding a sign never repeats it', () {
      final s = PredictionStabiliser(info);
      final events = [
        for (var i = 0; i < 20; i++) s.onTick(probs('hello', 0.9), i * 0.2),
      ].whereType<StabiliserEvent>();
      expect(events.length, 1);
    });

    test('the same sign again needs a none and 1 s', () {
      final s = PredictionStabiliser(info);
      for (var i = 0; i < 3; i++) {
        s.onTick(probs('hello', 0.9), i * 0.2);
      }
      s.onTick(probs('none', 0.9), 0.6);
      expect(s.onTick(probs('hello', 0.9), 0.8), isNull);
      expect(s.onTick(probs('hello', 0.9), 1.0), isNull);
      // Three agreeing ticks by 1.2 s, but only 0.8 s since the last event.
      expect(s.onTick(probs('hello', 0.9), 1.2), isNull);
      expect(s.onTick(probs('hello', 0.9), 1.4)?.label, 'hello');
    });

    test('a different sign needs no none, but the 0.5 s gap', () {
      final s = PredictionStabiliser(info);
      for (var i = 0; i < 3; i++) {
        s.onTick(probs('hello', 0.9), i * 0.2);
      }
      expect(s.onTick(probs('bye', 0.9), 0.6), isNull);
      expect(s.onTick(probs('bye', 0.9), 0.8), isNull);
      expect(s.onTick(probs('bye', 0.9), 1.0)?.label, 'bye');
    });

    test('low sensitivity caps the needed confidence at 0.99', () {
      final strict = ModelInfo.parse({
        ...infoJson(),
        'thresholds': {'hello': 0.95, 'bye': 0.95},
      });
      final s = PredictionStabiliser(strict, sensitivity: Sensitivity.low);
      StabiliserEvent? last;
      for (var i = 0; i < 3; i++) {
        last = s.onTick(probs('hello', 0.995), i * 0.2);
      }
      expect(last?.label, 'hello');
    });
  });

  group('RecognitionEngine', () {
    test('warms up, then ticks every 0.2 s of frame time', () {
      var calls = 0;
      final engine = RecognitionEngine(
        info: info,
        classify: (Float32List w) {
          expect(w.length, 4 * 90);
          calls++;
          return probs('none', 0.9);
        },
        leftHanded: false,
      );
      var status = EngineStatus.warmingUp;
      // 30 frames at 50 ms: 15 grid frames at 10 fps (0.0 to 1.4 s).
      for (var i = 0; i < 30; i++) {
        status = engine.addFrame(frame(i * 50)).status;
      }
      expect(status, EngineStatus.running);
      // Window full at grid frame 3 (0.3 s); the 0.2 s tick is due, so it
      // runs there, then at 0.4, 0.6, ... 1.4 s.
      expect(calls, 7);
    });

    test('reports missing shoulders and never classifies then', () {
      var calls = 0;
      final engine = RecognitionEngine(
        info: info,
        classify: (_) {
          calls++;
          return probs('none', 0.9);
        },
        leftHanded: false,
      );
      EngineUpdate? u;
      for (var i = 0; i < 20; i++) {
        u = engine.addFrame(frame(i * 100, pose: false));
      }
      expect(u!.status, EngineStatus.noShoulders);
      expect(calls, 0);
    });

    test('a confident sign becomes one event', () {
      final engine = RecognitionEngine(
        info: info,
        classify: (_) => probs('bye', 0.9),
        leftHanded: false,
      );
      final events = <StabiliserEvent>[];
      for (var i = 0; i < 20; i++) {
        events.addAll(engine.addFrame(frame(i * 100)).events);
      }
      expect(events.map((e) => e.label), ['bye']);
    });

    test('no hands for 1 s stops classification', () {
      var calls = 0;
      final engine = RecognitionEngine(
        info: info,
        classify: (_) {
          calls++;
          return probs('none', 0.9);
        },
        leftHanded: false,
      );
      EngineUpdate? u;
      for (var i = 0; i < 25; i++) {
        u = engine.addFrame(frame(i * 100, hand: false));
      }
      expect(u!.status, EngineStatus.noHands);
      // Ticks only before the hand-free second ran out (0.3 s to 0.8 s).
      expect(calls, 4);
    });
  });
}
