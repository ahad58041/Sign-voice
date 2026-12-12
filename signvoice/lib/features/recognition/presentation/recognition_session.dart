import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:signvoice/core/services/camera_permissions.dart';
import 'package:signvoice/features/recognition/data/landmark_source.dart';
import 'package:signvoice/features/recognition/data/sign_classifier.dart';
import 'package:signvoice/features/recognition/domain/landmark_frame.dart';
import 'package:signvoice/features/recognition/domain/landmarker_settings.dart';
import 'package:signvoice/features/recognition/domain/model_info.dart';
import 'package:signvoice/features/recognition/domain/prediction_stabiliser.dart';
import 'package:signvoice/features/recognition/domain/recognition_engine.dart';

/// What the live screen shows (plan 13.1).
enum RecognitionStatus {
  /// Checking the permission, loading the model, opening the camera.
  loading,

  /// The window is filling after a start or reset.
  warmingUp,

  /// Classifying.
  running,

  /// No hand seen for a second.
  noHands,

  /// No usable pose: the signer is too close or out of view.
  noShoulders,

  /// Stopped by the user or because the app went to the background.
  paused,

  /// Stopped by an error; see [RecognitionSession.error].
  error,
}

/// Why the session stopped (plan 13.5). Each kind has its own message and
/// action on the live screen.
enum RecognitionErrorKind {
  permissionDenied,
  permissionPermanentlyDenied,
  permissionRestricted,
  cameraUnavailable,
  landmarkerFailed,
  modelInvalid,
  processingFailed,
}

/// The error behind [RecognitionStatus.error].
class RecognitionError {
  const RecognitionError(this.kind, [this.detail = '']);

  final RecognitionErrorKind kind;

  /// Technical detail for the error text (for example the model mismatch).
  final String detail;
}

/// One recognised sign.
class RecognitionEvent {
  const RecognitionEvent({
    required this.label,
    required this.confidence,
    required this.at,
  });

  /// Catalogue id, as in `labels.txt`.
  final String label;
  final double confidence;
  final DateTime at;
}

/// Runs live recognition for one screen (plan 13.1 and 13.4): owns the
/// landmark source, the classifier and the engine, and handles the
/// permission, the app lifecycle and errors.
///
/// Created when the live screen opens and disposed when it closes. Camera
/// start, stop and switch run one after another; a start that finishes
/// after the user left or switched camera is stopped at once.
class RecognitionSession {
  RecognitionSession({
    required this.source,
    required this.classifier,
    required this.permissions,
    required this._facing,
    required this.leftHanded,
    this.sensitivity = Sensitivity.normal,
    this.landmarkerSettings = const LandmarkerSettings(),
    this.diagnostics = false,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Developer builds: publish [diagnosticText] and log each tick.
  final bool diagnostics;

  final LandmarkSource source;
  final SignClassifier classifier;
  final CameraPermissions permissions;
  final bool leftHanded;
  final Sensitivity sensitivity;
  final LandmarkerSettings landmarkerSettings;
  final DateTime Function() _clock;

  /// How long the processed rate must stay below F before the "phone is
  /// warm" hint shows (plan 13.5).
  static const Duration slowWindow = Duration(seconds: 10);

  final ValueNotifier<RecognitionStatus> _status = ValueNotifier(
    RecognitionStatus.loading,
  );
  final ValueNotifier<LandmarkFrame?> _frame = ValueNotifier(null);
  final ValueNotifier<bool> _slow = ValueNotifier(false);
  final StreamController<RecognitionEvent> _events =
      StreamController.broadcast();

  CameraFacing _facing;
  RecognitionError? _error;
  ModelInfo? _info;
  RecognitionEngine? _engine;
  StreamSubscription<LandmarkFrame>? _frames;
  Future<void> _lifecycle = Future.value();
  int _generation = 0;
  bool _wantRunning = false;
  bool _askingPermission = false;
  bool _disposed = false;
  final Queue<int> _recentFrames = Queue();
  int? _firstFrameMs;
  int _lastRateLogMs = 0;

  /// The current status.
  ValueListenable<RecognitionStatus> get status => _status;

  /// The newest landmark frame, for the overlay.
  ValueListenable<LandmarkFrame?> get frame => _frame;

  /// True while the phone processes fewer than F frames a second.
  ValueListenable<bool> get slow => _slow;

  /// With [diagnostics]: the frame rate over the last second and the
  /// model's three most likely labels, for example
  /// "14.0 fps | hello 0.62, none 0.21, bye 0.09".
  ValueListenable<String?> get diagnosticText => _diagnosticText;
  final ValueNotifier<String?> _diagnosticText = ValueNotifier(null);
  List<double>? _shownProbabilities;

  /// Recognised signs.
  Stream<RecognitionEvent> get events => _events.stream;

  /// The error behind [RecognitionStatus.error].
  RecognitionError? get error => _error;

  /// The camera in use.
  CameraFacing get facing => _facing;

  /// The model description, once loaded.
  ModelInfo? get modelInfo => _info;

  /// Checks the permission (asking if [ask]), loads the model once and
  /// opens the camera.
  Future<void> start({bool ask = true}) {
    _wantRunning = true;
    return _serialised(() => _start(ask: ask));
  }

  /// Releases the camera; [resume] or [start] opens it again.
  Future<void> pause() {
    _wantRunning = false;
    return _serialised(() async {
      _generation++;
      await source.stop();
      if (_status.value != RecognitionStatus.error) {
        _setStatus(RecognitionStatus.paused);
      }
    });
  }

  /// Switches between the front and back camera; the window starts again.
  Future<void> switchCamera() {
    _facing = _facing == CameraFacing.front
        ? CameraFacing.back
        : CameraFacing.front;
    if (!_wantRunning) return Future.value();
    return _serialised(() async {
      _generation++;
      await source.stop();
      await _start(ask: false);
    });
  }

  /// Plan 13.4: release the camera when the app leaves the screen, reopen
  /// on return if it was running. The app's own permission prompt also
  /// makes it inactive; that transition is ignored.
  void handleLifecycle(AppLifecycleState state) {
    if (_disposed || _askingPermission) return;
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        if (_wantRunning) {
          unawaited(
            _serialised(() async {
              _generation++;
              await source.stop();
              _setStatus(RecognitionStatus.paused);
            }),
          );
        }
      case AppLifecycleState.resumed:
        if (_wantRunning &&
            (_status.value == RecognitionStatus.paused || _permissionError)) {
          // Back from the system settings, the permission may be granted.
          unawaited(_serialised(() => _start(ask: false)));
        }
      case AppLifecycleState.detached:
        break;
    }
  }

  /// Stops the camera, closes the model and the streams.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _wantRunning = false;
    _generation++;
    await _serialised(() async {
      await _frames?.cancel();
      _frames = null;
      await source.dispose();
      classifier.close();
    });
    await _events.close();
    _status.dispose();
    _frame.dispose();
    _slow.dispose();
    _diagnosticText.dispose();
  }

  Future<void> _start({required bool ask}) async {
    if (_disposed) return;
    final generation = ++_generation;
    _error = null;
    _setStatus(RecognitionStatus.loading);

    final permission = await _checkPermission(ask: ask);
    if (generation != _generation) return;
    if (permission != CameraPermission.granted) {
      _fail(switch (permission) {
        CameraPermission.permanentlyDenied => const RecognitionError(
          RecognitionErrorKind.permissionPermanentlyDenied,
        ),
        CameraPermission.restricted => const RecognitionError(
          RecognitionErrorKind.permissionRestricted,
        ),
        _ => const RecognitionError(RecognitionErrorKind.permissionDenied),
      });
      return;
    }

    try {
      final info = _info ??= await classifier.load();
      if (generation != _generation) return;
      _engine = RecognitionEngine(
        info: info,
        classify: classifier.predict,
        leftHanded: leftHanded,
        sensitivity: sensitivity,
      );
    } on ModelInfoException catch (e) {
      _fail(RecognitionError(RecognitionErrorKind.modelInvalid, e.message));
      return;
    } on Object catch (e) {
      _fail(RecognitionError(RecognitionErrorKind.modelInvalid, '$e'));
      return;
    }

    _frames ??= source.frames.listen(_onFrame, onError: _onFrameError);
    _recentFrames.clear();
    _firstFrameMs = null;
    _slow.value = false;
    try {
      await source.start(_facing, landmarkerSettings);
    } on CameraUnavailable catch (e) {
      _fail(
        RecognitionError(RecognitionErrorKind.cameraUnavailable, e.message),
      );
      return;
    } on LandmarkSourceException catch (e) {
      _fail(RecognitionError(RecognitionErrorKind.landmarkerFailed, e.message));
      return;
    }
    if (generation != _generation) {
      // The user left or switched camera while this start was running.
      await source.stop();
      return;
    }
    _setStatus(RecognitionStatus.warmingUp);
  }

  Future<CameraPermission> _checkPermission({required bool ask}) async {
    var permission = await permissions.status();
    if (permission == CameraPermission.denied && ask) {
      _askingPermission = true;
      try {
        permission = await permissions.request();
      } finally {
        _askingPermission = false;
      }
    }
    return permission;
  }

  void _onFrame(LandmarkFrame frame) {
    final engine = _engine;
    if (_disposed || engine == null || !_isLive) return;
    _frame.value = frame;
    _trackRate(frame.tMs);
    final EngineUpdate update;
    try {
      update = engine.addFrame(frame);
    } on Object catch (e) {
      _wantRunning = false;
      unawaited(source.stop());
      _fail(RecognitionError(RecognitionErrorKind.processingFailed, '$e'));
      return;
    }
    _setStatus(switch (update.status) {
      EngineStatus.warmingUp => RecognitionStatus.warmingUp,
      EngineStatus.running => RecognitionStatus.running,
      EngineStatus.noHands => RecognitionStatus.noHands,
      EngineStatus.noShoulders => RecognitionStatus.noShoulders,
    });
    if (diagnostics) _updateDiagnostics(engine, frame.tMs);
    for (final event in update.events) {
      _events.add(
        RecognitionEvent(
          label: event.label,
          confidence: event.confidence,
          at: _clock(),
        ),
      );
    }
  }

  void _updateDiagnostics(RecognitionEngine engine, int tMs) {
    final probabilities = engine.lastProbabilities;
    final fps = _recentFrames.where((t) => t > tMs - 1000).length;
    final labels = engine.info.labels;
    var text = '$fps fps';
    if (probabilities != null) {
      final order = List<int>.generate(probabilities.length, (i) => i)
        ..sort((a, b) => probabilities[b].compareTo(probabilities[a]));
      text +=
          ' | ${order.take(3).map((i) => '${labels[i]} ${probabilities[i].toStringAsFixed(2)}').join(', ')}';
    }
    if (probabilities != null &&
        !identical(probabilities, _shownProbabilities)) {
      _shownProbabilities = probabilities;
      _lastRateLogMs = tMs;
      // One line per tick (5 a second), read with adb logcat.
      debugPrint('SignVoice tick: $text');
    } else if (tMs - _lastRateLogMs >= 1000) {
      // No new tick (nobody in view): still log the rate once a second for
      // the performance run (plan 15.2).
      _lastRateLogMs = tMs;
      debugPrint('SignVoice rate: $fps fps');
    }
    _diagnosticText.value = text;
  }

  void _onFrameError(Object error) {
    if (_disposed) return;
    _wantRunning = false;
    unawaited(source.stop());
    final detail = error is LandmarkSourceException ? error.message : '$error';
    _fail(RecognitionError(RecognitionErrorKind.processingFailed, detail));
  }

  bool get _permissionError => switch (_error?.kind) {
    RecognitionErrorKind.permissionDenied ||
    RecognitionErrorKind.permissionPermanentlyDenied ||
    RecognitionErrorKind.permissionRestricted => true,
    _ => false,
  };

  bool get _isLive => switch (_status.value) {
    RecognitionStatus.warmingUp ||
    RecognitionStatus.running ||
    RecognitionStatus.noHands ||
    RecognitionStatus.noShoulders => true,
    _ => false,
  };

  /// Plan 13.5: the processed rate over the last [slowWindow] of frame
  /// time stays below F.
  void _trackRate(int tMs) {
    final info = _info;
    if (info == null) return;
    final windowMs = slowWindow.inMilliseconds;
    _firstFrameMs ??= tMs;
    _recentFrames.addLast(tMs);
    while (_recentFrames.first < tMs - windowMs) {
      _recentFrames.removeFirst();
    }
    if (tMs - _firstFrameMs! < windowMs) return;
    final rate = _recentFrames.length / slowWindow.inSeconds;
    _slow.value = rate < info.fps;
  }

  void _fail(RecognitionError error) {
    if (_disposed) return;
    _error = error;
    _setStatus(RecognitionStatus.error);
  }

  void _setStatus(RecognitionStatus status) {
    if (!_disposed) _status.value = status;
  }

  Future<void> _serialised(Future<void> Function() action) {
    final next = _lifecycle.then((_) => action());
    // Keep the chain alive after a failure; the caller still sees it.
    _lifecycle = next.catchError((Object _) {});
    return next;
  }
}
