import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/services/camera_permissions.dart';
import 'package:signvoice/core/services/device_channel.dart';
import 'package:signvoice/core/services/service_factory.dart';
import 'package:signvoice/core/services/settings_store.dart';
import 'package:signvoice/core/services/tts_service.dart';
import 'package:signvoice/features/history/domain/history_repository.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/practice/domain/practice_repository.dart';
import 'package:signvoice/features/recognition/data/landmark_source.dart';
import 'package:signvoice/features/recognition/data/sign_classifier.dart';
import 'package:signvoice/features/recognition/domain/landmark_frame.dart';
import 'package:signvoice/features/recognition/domain/landmarker_settings.dart';
import 'package:signvoice/features/recognition/domain/model_info.dart';

/// The shipped labels with a short window, so tests need few frames.
final ModelInfo testInfo = ModelInfo.parse({
  'feature_version': 1,
  'contract': 1,
  'fps': 10.0,
  'window': 4,
  'feature_size': 90,
  'labels': ['none', for (final s in SignCatalogue.all) s.id],
  'thresholds': {for (final s in SignCatalogue.all) s.id: 0.8},
  'stabiliser': {
    'tick_s': 0.2,
    'streak': 3,
    'gap_s': 0.5,
    'repeat_gap_s': 1.0,
    'no_hands_s': 1.0,
  },
});

/// Probabilities with [label] at [p] and the rest spread evenly.
List<double> probs(String label, [double p = 0.95]) {
  final n = testInfo.labels.length;
  final out = List<double>.filled(n, (1 - p) / (n - 1));
  out[testInfo.labels.indexOf(label)] = p;
  return out;
}

/// A frame with one right hand and shoulders in view.
LandmarkFrame testFrame(int tMs, {bool hand = true, bool pose = true}) {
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

/// A landmark source driven by the test.
class FakeLandmarkSource implements LandmarkSource {
  final StreamController<LandmarkFrame> _frames = StreamController.broadcast();
  final StreamController<FrameTiming> _timings = StreamController.broadcast();

  /// Thrown by the next [start], then cleared.
  LandmarkSourceException? failNextStart;

  /// Completes [start] only when the test completes it.
  Completer<void>? holdStart;

  final List<CameraFacing> starts = [];
  int stops = 0;
  bool disposed = false;
  bool running = false;

  /// Sends one frame as if MediaPipe produced it.
  void emit(LandmarkFrame frame) => _frames.add(frame);

  /// Sends a processing error.
  void emitError(Object error) => _frames.addError(error);

  @override
  Future<void> start(CameraFacing facing, LandmarkerSettings settings) async {
    starts.add(facing);
    final failure = failNextStart;
    if (failure != null) {
      failNextStart = null;
      throw failure;
    }
    final hold = holdStart;
    if (hold != null) await hold.future;
    running = true;
  }

  @override
  Future<void> stop() async {
    stops++;
    running = false;
  }

  @override
  Stream<LandmarkFrame> get frames => _frames.stream;

  @override
  Stream<FrameTiming> get timings => _timings.stream;

  @override
  Widget buildPreview() => const ColoredBox(color: Color(0xFF000000));

  @override
  bool get previewMirrored => false;

  @override
  Future<void> dispose() async {
    disposed = true;
    running = false;
    await _frames.close();
    await _timings.close();
  }
}

/// Test implementations of every platform service.
class FakeServiceFactory implements ServiceFactory {
  FakeServiceFactory({
    this.supportsCamera = true,
    CameraPermission permission = CameraPermission.granted,
    this._script,
  }) : cameraPermissions = FixedCameraPermissions(permission);

  @override
  final bool supportsCamera;

  @override
  final FixedCameraPermissions cameraPermissions;

  @override
  final NoDeviceChannel device = NoDeviceChannel();

  final List<double> Function(int call)? _script;
  final List<FakeLandmarkSource> sources = [];
  final List<FakeSignClassifier> classifiers = [];

  /// The source of the newest live screen.
  FakeLandmarkSource get source => sources.last;

  @override
  LandmarkSource createLandmarkSource() {
    final source = FakeLandmarkSource();
    sources.add(source);
    return source;
  }

  @override
  SignClassifier createSignClassifier() {
    final classifier = FakeSignClassifier(testInfo, script: _script);
    classifiers.add(classifier);
    return classifier;
  }

  @override
  Future<String> deviceModel() async => 'test';

  @override
  CaptureStorage get captureStorage => throw UnimplementedError();

  @override
  ClassifierProbe get classifierProbe => throw UnimplementedError();

  @override
  TtsService createTts() => SilentTtsService();

  @override
  HistoryRepository createHistoryRepository() => InMemoryHistoryRepository();

  @override
  PracticeRepository createPracticeRepository() => InMemoryPracticeRepository();
}

/// App services over fakes, with onboarding done unless [onboarded] is
/// false. [prefs] adds saved settings.
Future<AppServices> testServices({
  FakeServiceFactory? platform,
  bool onboarded = true,
  Map<String, Object> prefs = const {},
  HistoryRepository? history,
  PracticeRepository? practice,
  TtsService? tts,
}) async {
  SharedPreferences.setMockInitialValues({
    'onboarding_done': onboarded,
    ...prefs,
  });
  final factory = platform ?? FakeServiceFactory();
  return AppServices(
    platform: factory,
    settings: await SettingsStore.load(),
    history: history ?? factory.createHistoryRepository(),
    practice: practice ?? factory.createPracticeRepository(),
    tts: tts ?? factory.createTts(),
  );
}
