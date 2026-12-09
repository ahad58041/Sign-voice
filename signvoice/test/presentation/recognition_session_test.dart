import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signvoice/core/services/camera_permissions.dart';
import 'package:signvoice/features/recognition/data/landmark_source.dart';
import 'package:signvoice/features/recognition/data/sign_classifier.dart';
import 'package:signvoice/features/recognition/domain/landmarker_settings.dart';
import 'package:signvoice/features/recognition/domain/model_info.dart';
import 'package:signvoice/features/recognition/presentation/recognition_session.dart';

import '../helpers/fakes.dart';

/// A permission prompt that stays open until the test answers it.
class _SlowPrompt extends FixedCameraPermissions {
  _SlowPrompt() : super(CameraPermission.denied);

  final Completer<CameraPermission> answer = Completer();
  bool showing = false;

  @override
  Future<CameraPermission> request() async {
    showing = true;
    return current = await answer.future;
  }
}

/// A classifier whose model files do not match the app.
class _BrokenClassifier extends FakeSignClassifier {
  _BrokenClassifier() : super(testInfo);

  @override
  Future<ModelInfo> load() async =>
      throw const ModelInfoException('labels.txt does not match');
}

void main() {
  late FakeLandmarkSource source;
  late FixedCameraPermissions permissions;

  RecognitionSession session({
    SignClassifier? classifier,
    List<double> Function(int call)? script,
    bool diagnostics = false,
  }) {
    final s = RecognitionSession(
      source: source,
      classifier: classifier ?? FakeSignClassifier(testInfo, script: script),
      permissions: permissions,
      facing: CameraFacing.front,
      leftHanded: false,
      diagnostics: diagnostics,
    );
    addTearDown(s.dispose);
    return s;
  }

  /// Sends [count] frames 100 ms apart, starting at [fromMs].
  Future<void> feed(int count, {int fromMs = 0, bool hand = true}) async {
    for (var i = 0; i < count; i++) {
      source.emit(testFrame(fromMs + i * 100, hand: hand));
    }
    await pumpEventQueue();
  }

  setUp(() {
    source = FakeLandmarkSource();
    permissions = FixedCameraPermissions(CameraPermission.granted);
  });

  test('starts the front camera and reaches running', () async {
    final s = session();
    await s.start();
    expect(source.starts, [CameraFacing.front]);
    expect(s.status.value, RecognitionStatus.warmingUp);
    await feed(10);
    expect(s.status.value, RecognitionStatus.running);
  });

  test('a confident sign becomes one event', () async {
    final s = session(script: (_) => probs('water'));
    final events = <RecognitionEvent>[];
    s.events.listen(events.add);
    await s.start();
    await feed(20);
    expect(events.map((e) => e.label), ['water']);
    expect(events.single.confidence, closeTo(0.95, 1e-9));
  });

  test('diagnostics show the frame rate and the top labels', () async {
    final s = session(script: (_) => probs('water'), diagnostics: true);
    await s.start();
    await feed(20);
    expect(s.diagnosticText.value, startsWith('10 fps | water 0.95'));
  });

  test('without diagnostics nothing is published', () async {
    final s = session(script: (_) => probs('water'));
    await s.start();
    await feed(20);
    expect(s.diagnosticText.value, isNull);
  });

  test('no hands and no shoulders are reported', () async {
    final s = session();
    await s.start();
    await feed(20, hand: false);
    expect(s.status.value, RecognitionStatus.noHands);
    for (var i = 0; i < 15; i++) {
      source.emit(testFrame(2000 + i * 100, pose: false));
    }
    await pumpEventQueue();
    expect(s.status.value, RecognitionStatus.noShoulders);
  });

  group('permission (plan 13.4)', () {
    test('asks once when denied, then reports it', () async {
      permissions = FixedCameraPermissions(CameraPermission.denied);
      final s = session();
      await s.start();
      expect(permissions.requests, 1);
      expect(s.status.value, RecognitionStatus.error);
      expect(s.error?.kind, RecognitionErrorKind.permissionDenied);
      expect(source.starts, isEmpty);
    });

    test('granted at the prompt starts the camera', () async {
      permissions = FixedCameraPermissions(
        CameraPermission.denied,
        afterRequest: CameraPermission.granted,
      );
      final s = session();
      await s.start();
      expect(s.status.value, RecognitionStatus.warmingUp);
      expect(source.starts, hasLength(1));
    });

    test('permanently denied and restricted are kept apart', () async {
      permissions = FixedCameraPermissions(CameraPermission.permanentlyDenied);
      final a = session();
      await a.start();
      expect(a.error?.kind, RecognitionErrorKind.permissionPermanentlyDenied);
      expect(permissions.requests, 0);

      permissions = FixedCameraPermissions(CameraPermission.restricted);
      final b = session();
      await b.start();
      expect(b.error?.kind, RecognitionErrorKind.permissionRestricted);
    });

    test('returning from settings with the permission retries', () async {
      permissions = FixedCameraPermissions(CameraPermission.permanentlyDenied);
      final s = session();
      await s.start();
      permissions.current = CameraPermission.granted;
      s.handleLifecycle(AppLifecycleState.resumed);
      await pumpEventQueue();
      expect(s.status.value, RecognitionStatus.warmingUp);
    });
  });

  group('errors (plan 13.5)', () {
    test('a busy camera', () async {
      source.failNextStart = const CameraUnavailable('in use');
      final s = session();
      await s.start();
      expect(s.error?.kind, RecognitionErrorKind.cameraUnavailable);
      await s.start();
      expect(s.status.value, RecognitionStatus.warmingUp);
    });

    test('MediaPipe failing to start', () async {
      source.failNextStart = const LandmarkerInitFailed('no model');
      final s = session();
      await s.start();
      expect(s.error?.kind, RecognitionErrorKind.landmarkerFailed);
      expect(s.error?.detail, 'no model');
    });

    test('model files that do not match', () async {
      final s = session(classifier: _BrokenClassifier());
      await s.start();
      expect(s.error?.kind, RecognitionErrorKind.modelInvalid);
      expect(s.error?.detail, contains('labels.txt'));
      expect(source.starts, isEmpty);
    });

    test('a processing error stops the camera', () async {
      final s = session();
      await s.start();
      source.emitError(const LandmarkProcessingFailed('bad frame'));
      await pumpEventQueue();
      expect(s.error?.kind, RecognitionErrorKind.processingFailed);
      expect(source.running, isFalse);
    });

    test('a model with the wrong output size stops cleanly', () async {
      final s = session(script: (_) => [1, 0]);
      await s.start();
      await feed(10);
      expect(s.error?.kind, RecognitionErrorKind.processingFailed);
    });
  });

  group('lifecycle (plan 13.4)', () {
    test('background releases the camera, return reopens it', () async {
      final s = session();
      await s.start();
      s.handleLifecycle(AppLifecycleState.paused);
      await pumpEventQueue();
      expect(source.running, isFalse);
      expect(s.status.value, RecognitionStatus.paused);

      s.handleLifecycle(AppLifecycleState.resumed);
      await pumpEventQueue();
      expect(source.running, isTrue);
      expect(source.starts, hasLength(2));
    });

    test('the permission prompt does not stop the camera', () async {
      final prompt = _SlowPrompt();
      permissions = prompt;
      final s = session();
      final started = s.start();
      await pumpEventQueue();
      expect(prompt.showing, isTrue);
      // The prompt is showing: Android reports inactive, then resumed.
      s
        ..handleLifecycle(AppLifecycleState.inactive)
        ..handleLifecycle(AppLifecycleState.resumed);
      prompt.answer.complete(CameraPermission.granted);
      await started;
      await pumpEventQueue();
      expect(source.stops, 0);
      expect(s.status.value, RecognitionStatus.warmingUp);
    });

    test('a user pause stays paused when the app returns', () async {
      final s = session();
      await s.start();
      await s.pause();
      s.handleLifecycle(AppLifecycleState.resumed);
      await pumpEventQueue();
      expect(source.starts, hasLength(1));
      expect(s.status.value, RecognitionStatus.paused);
    });

    test('switching camera restarts on the other side', () async {
      final s = session();
      await s.start();
      await s.switchCamera();
      expect(source.starts, [CameraFacing.front, CameraFacing.back]);
      expect(s.facing, CameraFacing.back);
      expect(s.status.value, RecognitionStatus.warmingUp);
    });

    test('a start that finishes after dispose releases the camera', () async {
      final s = RecognitionSession(
        source: source,
        classifier: FakeSignClassifier(testInfo),
        permissions: permissions,
        facing: CameraFacing.front,
        leftHanded: false,
      );
      source.holdStart = Completer<void>();
      final started = s.start();
      await pumpEventQueue();
      final disposed = s.dispose();
      source.holdStart!.complete();
      await started;
      await disposed;
      expect(source.running, isFalse);
      expect(source.disposed, isTrue);
    });

    test('frames after a pause are ignored', () async {
      final s = session(script: (_) => probs('hello'));
      final events = <RecognitionEvent>[];
      s.events.listen(events.add);
      await s.start();
      await s.pause();
      await feed(20);
      expect(events, isEmpty);
    });
  });

  test('the phone-is-warm hint shows when frames come too slowly', () async {
    final s = session();
    await s.start();
    // 5 frames a second for 12 s, half the model's 10.
    for (var i = 0; i < 60; i++) {
      source.emit(testFrame(i * 200));
    }
    await pumpEventQueue();
    expect(s.slow.value, isTrue);
    // Back to 10 a second.
    for (var i = 0; i < 120; i++) {
      source.emit(testFrame(12000 + i * 100));
    }
    await pumpEventQueue();
    expect(s.slow.value, isFalse);
  });
}
