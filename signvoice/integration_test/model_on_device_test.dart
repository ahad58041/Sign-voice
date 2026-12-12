import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:signvoice/features/recognition/data/tflite_sign_classifier.dart';
import 'package:signvoice/features/recognition/domain/landmark_contract.dart';
import 'package:signvoice/features/recognition/domain/landmark_frame.dart';
import 'package:signvoice/features/recognition/domain/model_info.dart';
import 'package:signvoice/features/recognition/domain/recognition_engine.dart';

/// On-phone tests of plan 13.6: the shipped TFLite model through
/// tflite_flutter, and recorded clips through the full Dart pipeline.
///
/// The fixtures come from `ml/tools/make_device_fixtures.py` and reach the
/// phone with `tools/push-fixtures.ps1`; they are not app assets, so they
/// never ship in the APK. Run from `signvoice/`:
///
///     flutter test integration_test -d <serial>
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Directory fixtures;
  late TfliteSignClassifier classifier;
  late ModelInfo info;

  setUpAll(() async {
    final base = await getExternalStorageDirectory();
    fixtures = Directory('${base?.path}/test_fixtures');
    if (!File('${fixtures.path}/replay.json').existsSync()) {
      fail(
        'No fixtures in ${fixtures.path}. '
        'Run tools/push-fixtures.ps1 first.',
      );
    }
    classifier = TfliteSignClassifier();
    info = await classifier.load();
  });

  tearDownAll(() => classifier.close());

  Map<String, Object?> read(String name) =>
      jsonDecode(File('${fixtures.path}/$name').readAsStringSync())
          as Map<String, Object?>;

  List<double> doubles(Object? list) => [
    for (final v in list! as List) (v as num).toDouble(),
  ];

  int argmax(List<double> p) {
    var top = 0;
    for (var i = 1; i < p.length; i++) {
      if (p[i] > p[top]) top = i;
    }
    return top;
  }

  /// The app's decision for one window: the top label, or none below its
  /// threshold (train_islr.py decide, normal sensitivity).
  String decide(List<double> p) {
    final label = info.labels[argmax(p)];
    if (label == 'none') return label;
    return p[argmax(p)] >= info.thresholds[label]! ? label : 'none';
  }

  test('model parity: TFLite on the phone matches Python', () {
    final fixture = read('model_parity.json');
    final tolerance = (fixture['tolerance']! as num).toDouble();
    var worst = 0.0;
    final times = <int>[];
    for (final c in (fixture['cases']! as List).cast<Map<String, Object?>>()) {
      final window = Float32List.fromList([
        for (final row in c['window']! as List) ...doubles(row),
      ]);
      final want = doubles(c['output']);
      final watch = Stopwatch()..start();
      final got = classifier.predict(window);
      times.add(watch.elapsedMicroseconds);
      for (var i = 0; i < want.length; i++) {
        worst = math.max(worst, (got[i] - want[i]).abs());
      }
      expect(argmax(got), argmax(want), reason: 'top-1 for ${c['label']}');
    }
    times.sort();
    debugPrint(
      'RESULT model_parity max_abs_diff=${worst.toStringAsExponential(2)} '
      'median_predict_us=${times[times.length ~/ 2]} '
      'max_predict_us=${times.last}',
    );
    expect(worst, lessThanOrEqualTo(tolerance));
  });

  test('replay: clips through the full Dart pipeline match Python', () {
    final fixture = read('replay.json');
    final clips = (fixture['clips']! as List).cast<Map<String, Object?>>();
    var dartRight = 0;
    var pythonRight = 0;
    var windows = 0;
    var eventsSame = 0;
    var dartEventRight = 0;
    var worst = 0.0;
    for (final c in clips) {
      final label = c['label']! as String;
      final frames = [
        for (final f in c['frames']! as List)
          LandmarkFrame.fromClipJson(
            f,
            imageWidth: c['image_w']! as int,
            imageHeight: c['image_h']! as int,
          ),
      ];

      // Window accuracy: the centred window, as train_islr.py scores it.
      final sampler = GridSampler(info.fps);
      final extractor = FeatureExtractor(leftHanded: c['left_handed']! as bool);
      final grid = <Float32List>[];
      for (final frame in frames) {
        for (final g in sampler.add(frame)) {
          grid.add(extractor.features(g) ?? Float32List(info.featureSize));
        }
      }
      final want = c['centre_output'] as List?;
      if (want != null) {
        final end = c['centre_end']! as int;
        final window = Float32List.fromList([
          for (var i = end - info.window + 1; i <= end; i++) ...grid[i],
        ]);
        final got = classifier.predict(window);
        final python = doubles(want);
        for (var i = 0; i < python.length; i++) {
          worst = math.max(worst, (got[i] - python[i]).abs());
        }
        windows++;
        if (decide(got) == label) dartRight++;
        if (decide(python) == label) pythonRight++;
      }

      // Events: the whole clip through RecognitionEngine, as live.
      final engine = RecognitionEngine(
        info: info,
        classify: classifier.predict,
        leftHanded: c['left_handed']! as bool,
      );
      final events = [
        for (final frame in frames)
          for (final e in engine.addFrame(frame).events) e.label,
      ];
      final expected = [
        for (final e in c['events']! as List) (e as List).first as String,
      ];
      if (listEquals(events, expected)) eventsSame++;
      if (events.contains(label) && events.every((e) => e == label)) {
        dartEventRight++;
      }
    }
    final dartAcc = dartRight / windows;
    final pythonAcc = pythonRight / windows;
    debugPrint(
      'RESULT replay clips=${clips.length} windows=$windows '
      'window_acc_dart=${dartAcc.toStringAsFixed(3)} '
      'window_acc_python=${pythonAcc.toStringAsFixed(3)} '
      'max_abs_diff=${worst.toStringAsExponential(2)} '
      'event_lists_identical=$eventsSame/${clips.length} '
      'event_acc_dart=${(dartEventRight / clips.length).toStringAsFixed(3)}',
    );
    // Plan 13.6: within 3 points of Python on the same clips.
    expect((dartAcc - pythonAcc).abs(), lessThanOrEqualTo(0.03));
    // A tick may flip at a threshold edge from float noise; allow 5 percent.
    expect(eventsSame, greaterThanOrEqualTo((clips.length * 0.95).ceil()));
  });
}
