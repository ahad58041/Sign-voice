import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:signvoice/features/recognition/domain/landmark_frame.dart';
import 'package:signvoice/features/recognition/domain/model_info.dart';
import 'package:signvoice/features/recognition/domain/prediction_stabiliser.dart';
import 'package:signvoice/features/recognition/domain/recognition_engine.dart';

/// Plan 13.6: the engine's ticks and the stabiliser's events must match the
/// Python twin (`ml/src/stabiliser.py`) on the fixture written by
/// `ml/tools/make_device_fixtures.py`. The classifier replays the shipped
/// model's outputs in tick order, so this runs without TFLite.
void main() {
  final fixture = jsonDecode(
    File('test/fixtures/engine_parity.json').readAsStringSync(),
  ) as Map<String, Object?>;
  final info = ModelInfo.parse(
    jsonDecode(File('assets/models/model_info.json').readAsStringSync()),
  );

  for (final c in (fixture['cases']! as List).cast<Map<String, Object?>>()) {
    test('engine parity: ${c['name']}', () {
      final outputs = [
        for (final o in c['tick_outputs']! as List)
          [for (final v in o as List) (v as num).toDouble()],
      ];
      var calls = 0;
      List<double> classify(Float32List window) {
        expect(window.length, info.window * info.featureSize);
        expect(
          calls,
          lessThan(outputs.length),
          reason: 'the engine ticks more often than Python',
        );
        return outputs[calls++];
      }

      final engine = RecognitionEngine(
        info: info,
        classify: classify,
        leftHanded: c['left_handed']! as bool,
      );
      final events = <StabiliserEvent>[];
      for (final f in c['frames']! as List) {
        final frame = LandmarkFrame.fromClipJson(
          f,
          imageWidth: c['image_w']! as int,
          imageHeight: c['image_h']! as int,
        );
        events.addAll(engine.addFrame(frame).events);
      }

      expect(calls, outputs.length, reason: 'number of classified ticks');
      final expected = c['events']! as List;
      expect(
        [for (final e in events) e.label],
        [for (final e in expected) (e as List).first],
      );
      for (var i = 0; i < events.length; i++) {
        final want = ((expected[i] as List)[1] as num).toDouble();
        expect(events[i].timeS, closeTo(want, 1e-6), reason: 'event $i time');
      }
    });
  }
}
