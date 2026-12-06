/// Landmark source backed by the phone camera and the Kotlin MediaPipe
/// channel (plan 10.2, Option A).
///
/// Channel contract (keep identical to the doc comment at the top of
/// android/app/src/main/kotlin/com/signvoice/signvoice/LandmarkerChannel.kt):
///
/// Channel name: "signvoice/landmarker", standard method codec, served in
/// Kotlin on a background task queue and one single-thread executor.
///
/// start(args) -> null
///   contract: int           must equal Kotlin's CONTRACT_VERSION (plan 4.1)
///   handDet, handPresence, handTrack: double   confidences, 0.0 to 1.0
///   numHands: int           1 or 2
///   delegate: String        "cpu" or "gpu"
///   rotation: int           0, 90, 180 or 270: clockwise degrees that make
///                           the camera image upright (sensor orientation)
///   Errors: "contract_mismatch", "bad_args", "init_failed"
///
/// process(args) -> Map
///   bytes: Uint8List        NV21, width * height * 3 / 2 bytes, row stride = width
///   width, height: int      size of the unrotated camera image
///   tMs: int                frame time on the session clock (plan 4.6),
///                           strictly increasing within one start
///   generation: int         echoed back unchanged (plan 10.2)
///   result:
///     generation: int, tMs: int
///     imageW, imageH: int   upright size (portrait: imageW < imageH)
///     hands: List of { side: "person_right" | "person_left",
///                      score: double, lm: Float64List of 63 (x, y, z) * 21 }
///     pose: null, or { nose, l_shoulder, r_shoulder: Float64List of 3 (x, y, v) }
///           null on frames where pose did not run (every second frame, plan 4.2)
///     nativeMs: double      time spent in Kotlin for this call
///     stageMs: Float64List of 3: NV21 conversion, hand landmarker, pose
///                           landmarker (0 when pose did not run)
///   Errors: "not_started", "bad_args", "process_failed"
///
/// close() -> null           releases both landmarkers; safe to call twice
///
/// deviceModel() -> String    android.os.Build.MODEL, for clip headers (plan 4.3)
library;

import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:signvoice/features/recognition/data/landmark_source.dart';
import 'package:signvoice/features/recognition/data/landmarker_channel_codec.dart';
import 'package:signvoice/features/recognition/domain/contract_versions.dart';
import 'package:signvoice/features/recognition/domain/landmark_frame.dart';
import 'package:signvoice/features/recognition/domain/landmarker_settings.dart';

/// Camera frames go to Kotlin with at most one in flight; frames that
/// arrive meanwhile are dropped, so latency can never build up (plan 10.2).
class PlatformLandmarkSource implements LandmarkSource {
  PlatformLandmarkSource({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'signvoice/landmarker';

  final MethodChannel _channel;
  final StreamController<LandmarkFrame> _frames =
      StreamController<LandmarkFrame>.broadcast();
  final StreamController<FrameTiming> _timings =
      StreamController<FrameTiming>.broadcast();

  /// The open camera, exposed so the preview can rebuild when it changes.
  final ValueNotifier<CameraController?> controller = ValueNotifier(null);

  final Stopwatch _clock = Stopwatch();
  CameraFacing _facing = CameraFacing.front;
  int _generation = 0;
  bool _inFlight = false;
  int _dropped = 0;
  int _lastTMs = -1;
  bool _disposed = false;

  /// Serialises start, stop and dispose: a new open waits for the previous
  /// close to finish (plan 13.4).
  Future<void> _lifecycle = Future<void>.value();

  @override
  Stream<LandmarkFrame> get frames => _frames.stream;

  @override
  Stream<FrameTiming> get timings => _timings.stream;

  @override
  bool get previewMirrored => _facing == CameraFacing.front;

  @override
  Future<void> start(CameraFacing facing, LandmarkerSettings settings) {
    return _serialised(() async {
      await _stopNow();
      final generation = ++_generation;
      _facing = facing;

      final cameras = await availableCameras();
      final wanted = facing == CameraFacing.front
          ? CameraLensDirection.front
          : CameraLensDirection.back;
      final description = cameras
          .where((c) => c.lensDirection == wanted)
          .firstOrNull;
      if (description == null) {
        throw CameraUnavailable('This phone has no ${facing.name} camera.');
      }

      final camera = CameraController(
        description,
        switch (settings.resolution) {
          CameraResolution.low => ResolutionPreset.low,
          CameraResolution.medium => ResolutionPreset.medium,
        },
        // The default also asks for the microphone, which SignVoice never
        // uses (plan 10.2).
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      try {
        await camera.initialize();
      } on CameraException catch (e) {
        await camera.dispose();
        throw CameraUnavailable(e.description ?? e.code);
      }
      if (generation != _generation || _disposed) {
        // Stopped or switched while the camera was opening (plan 13.4).
        await camera.dispose();
        return;
      }

      try {
        await _channel.invokeMethod<void>('start', {
          'contract': ContractVersions.contract,
          'handDet': settings.handDetection,
          'handPresence': settings.handPresence,
          'handTrack': settings.handTracking,
          'numHands': settings.numHands,
          'delegate': settings.delegate.wireName,
          // The app is locked to portrait, so the sensor orientation alone
          // makes the image upright for both cameras (plan 4.1).
          'rotation': description.sensorOrientation,
        });
      } on PlatformException catch (e) {
        await camera.dispose();
        throw _mapError(e);
      }

      _inFlight = false;
      _dropped = 0;
      _lastTMs = -1;
      _clock
        ..reset()
        ..start();
      controller.value = camera;
      await camera.startImageStream((image) => _onImage(image, generation));
    });
  }

  void _onImage(CameraImage image, int generation) {
    if (generation != _generation) return;
    if (_inFlight) {
      _dropped++;
      return;
    }
    final tMs = _clock.elapsedMilliseconds;
    if (tMs <= _lastTMs) {
      // MediaPipe needs strictly increasing timestamps.
      _dropped++;
      return;
    }
    _lastTMs = tMs;
    _inFlight = true;
    final dropped = _dropped;
    _dropped = 0;
    unawaited(_process(image, generation, tMs, dropped));
  }

  Future<void> _process(
    CameraImage image,
    int generation,
    int tMs,
    int dropped,
  ) async {
    try {
      final reply = await _channel.invokeMethod<Object?>('process', {
        'bytes': image.planes.first.bytes,
        'width': image.width,
        'height': image.height,
        'tMs': tMs,
        'generation': generation,
      });
      final result = LandmarkerChannelCodec.parseProcessResult(reply);
      // A slow reply from before a camera switch never reaches the new
      // window (plan 10.2).
      if (result.generation != _generation || _frames.isClosed) return;
      _frames.add(result.frame);
      _timings.add(
        FrameTiming(
          tMs: tMs,
          nativeMs: result.nativeMs,
          stageMs: result.stageMs,
          roundTripMs: _clock.elapsedMicroseconds / 1000 - tMs,
          droppedSinceLast: dropped,
        ),
      );
    } on PlatformException catch (e) {
      if (generation == _generation && !_frames.isClosed) {
        _frames.addError(_mapError(e));
      }
    } on FormatException catch (e) {
      if (!_frames.isClosed) {
        _frames.addError(LandmarkProcessingFailed(e.message));
      }
    } finally {
      if (generation == _generation) _inFlight = false;
    }
  }

  /// The phone model, for clip headers (plan 4.3).
  static Future<String> deviceModel() async =>
      await const MethodChannel(channelName)
          .invokeMethod<String>('deviceModel') ??
      'unknown';

  @override
  Future<void> stop() => _serialised(_stopNow);

  Future<void> _stopNow() async {
    _generation++;
    _clock.stop();
    final camera = controller.value;
    controller.value = null;
    if (camera != null) {
      if (camera.value.isStreamingImages) {
        try {
          await camera.stopImageStream();
        } on CameraException {
          // The camera may already be gone (another app took it); disposing
          // below is still required.
        }
      }
      await camera.dispose();
    }
    try {
      await _channel.invokeMethod<void>('close');
    } on MissingPluginException {
      // Not on Android (tests); nothing to close.
    }
    _inFlight = false;
  }

  @override
  Future<void> dispose() {
    return _serialised(() async {
      if (_disposed) return;
      _disposed = true;
      await _stopNow();
      controller.dispose();
      await _frames.close();
      await _timings.close();
    });
  }

  @override
  Widget buildPreview() {
    return ValueListenableBuilder<CameraController?>(
      valueListenable: controller,
      builder: (context, camera, _) {
        if (camera == null || !camera.value.isInitialized) {
          return const ColoredBox(color: Colors.black);
        }
        return CameraPreview(camera);
      },
    );
  }

  Future<void> _serialised(Future<void> Function() action) {
    final next = _lifecycle.then((_) => action());
    // Keep the chain alive after a failure; the caller still sees the error.
    _lifecycle = next.catchError((Object _) {});
    return next;
  }

  static LandmarkSourceException _mapError(PlatformException e) {
    final message = e.message ?? e.code;
    return switch (e.code) {
      'contract_mismatch' => ContractMismatch(message),
      'init_failed' => LandmarkerInitFailed(message),
      _ => LandmarkProcessingFailed(message),
    };
  }
}
