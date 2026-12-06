/// Landmark source backed by Kotlin: CameraX and MediaPipe run natively, the
/// preview arrives as a Flutter texture and only landmarks cross the channel
/// (plan 10.2, Option B, chosen in the spike, 10.4).
///
/// Channel contract (keep identical to the doc comment at the top of
/// android/app/src/main/kotlin/com/signvoice/signvoice/LandmarkerChannel.kt):
///
/// Method channel "signvoice/landmarker" (standard codec, main thread; all
/// MediaPipe work runs on one single-thread executor that owns both
/// landmarkers):
///
/// start(args) -> Map
///   contract: int           must equal Kotlin's CONTRACT_VERSION (plan 4.1)
///   generation: int         echoed in every frame event (plan 10.2)
///   facing: String          "front" or "back"
///   resolution: String      "low" (320 x 240) or "medium" (640 x 480), 4:3
///   handDet, handPresence, handTrack: double   confidences, 0.0 to 1.0
///   numHands: int           1 or 2
///   delegate: String        "cpu" or "gpu"
///   result:
///     textureId: int        Flutter texture with the camera preview
///     previewW, previewH: int   size of the preview buffer, unrotated
///     quarterTurns: int     clockwise quarter turns Flutter applies to the
///                           texture to make it upright (0 when the texture
///                           is already upright)
///   The preview buffer is never mirrored; Flutter mirrors the front preview
///   for display (plan 4.1).
///   Errors: "contract_mismatch", "bad_args", "camera_unavailable", "init_failed"
///
/// stop() -> null            unbinds the camera, releases the texture and
///                           both landmarkers; safe to call twice
///
/// deviceModel() -> String    android.os.Build.MODEL, for clip headers (plan 4.3)
///
/// Event channel "signvoice/landmarks": one event per processed frame:
///     generation: int, tMs: int  frame time from the camera timestamp,
///                           relative to the first frame after start (plan 4.6)
///     imageW, imageH: int   upright size (portrait: imageW < imageH)
///     hands: List of { side: "person_right" | "person_left",
///                      score: double, lm: Float64List of 63 (x, y, z) * 21 }
///     pose: null, or { nose, l_shoulder, r_shoulder: Float64List of 3 (x, y, v) }
///           null on frames where pose did not run (every second frame, plan 4.2)
///     nativeMs: double      time from the frame reaching Kotlin to its event
///     stageMs: Float64List of 3: upright conversion, hand landmarker, pose
///                           landmarker (0 when pose did not run)
///   Errors on the event stream: "process_failed"
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:signvoice/features/recognition/data/landmark_source.dart';
import 'package:signvoice/features/recognition/data/landmarker_channel_codec.dart';
import 'package:signvoice/features/recognition/domain/contract_versions.dart';
import 'package:signvoice/features/recognition/domain/landmark_frame.dart';
import 'package:signvoice/features/recognition/domain/landmarker_settings.dart';

/// The camera preview texture as Kotlin reported it.
class _PreviewTexture {
  const _PreviewTexture({
    required this.id,
    required this.width,
    required this.height,
    required this.quarterTurns,
  });

  final int id;
  final int width;
  final int height;
  final int quarterTurns;

  /// Width over height after the texture is turned upright.
  double get uprightAspect =>
      quarterTurns.isOdd ? height / width : width / height;
}

/// Starts and stops the native camera and turns its events into
/// [LandmarkFrame]s. CameraX drops frames while one is being processed, so
/// at most one frame is in flight (plan 10.2).
class PlatformLandmarkSource implements LandmarkSource {
  PlatformLandmarkSource();

  static const MethodChannel _methods = MethodChannel('signvoice/landmarker');
  static const EventChannel _events = EventChannel('signvoice/landmarks');

  final StreamController<LandmarkFrame> _frames =
      StreamController<LandmarkFrame>.broadcast();
  final StreamController<FrameTiming> _timings =
      StreamController<FrameTiming>.broadcast();
  final ValueNotifier<_PreviewTexture?> _preview = ValueNotifier(null);

  StreamSubscription<Object?>? _subscription;
  CameraFacing _facing = CameraFacing.front;
  int _generation = 0;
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

  /// The phone model, for clip headers (plan 4.3).
  static Future<String> deviceModel() async =>
      await _methods.invokeMethod<String>('deviceModel') ?? 'unknown';

  @override
  Future<void> start(CameraFacing facing, LandmarkerSettings settings) {
    return _serialised(() async {
      await _stopNow();
      if (_disposed) return;
      final generation = ++_generation;
      _facing = facing;
      _subscription ??= _events.receiveBroadcastStream().listen(
        _onEvent,
        onError: _onEventError,
      );
      final Map<String, Object?>? reply;
      try {
        reply = await _methods.invokeMapMethod<String, Object?>('start', {
          'contract': ContractVersions.contract,
          'generation': generation,
          'facing': facing.name,
          'resolution': settings.resolution.wireName,
          'handDet': settings.handDetection,
          'handPresence': settings.handPresence,
          'handTrack': settings.handTracking,
          'numHands': settings.numHands,
          'delegate': settings.delegate.wireName,
        });
      } on PlatformException catch (e) {
        throw _mapError(e);
      }
      if (reply case {
        'textureId': final int id,
        'previewW': final int width,
        'previewH': final int height,
        'quarterTurns': final int quarterTurns,
      }) {
        if (generation != _generation) return;
        _preview.value = _PreviewTexture(
          id: id,
          width: width,
          height: height,
          quarterTurns: quarterTurns,
        );
      } else {
        throw const LandmarkProcessingFailed('Malformed start reply');
      }
    });
  }

  void _onEvent(Object? event) {
    final ChannelResult result;
    try {
      result = LandmarkerChannelCodec.parseProcessResult(event);
    } on FormatException catch (e) {
      if (!_frames.isClosed) {
        _frames.addError(LandmarkProcessingFailed(e.message));
      }
      return;
    }
    // Events from before a camera switch never reach the new window
    // (plan 10.2).
    if (result.generation != _generation || _frames.isClosed) return;
    _frames.add(result.frame);
    _timings.add(
      FrameTiming(
        tMs: result.frame.tMs,
        nativeMs: result.nativeMs,
        stageMs: result.stageMs,
        // The whole path is native now; the channel hop adds well under a
        // millisecond.
        roundTripMs: result.nativeMs,
        // CameraX drops frames itself and does not count them.
        droppedSinceLast: 0,
      ),
    );
  }

  void _onEventError(Object error) {
    if (_frames.isClosed) return;
    _frames.addError(
      error is PlatformException
          ? _mapError(error)
          : LandmarkProcessingFailed(error.toString()),
    );
  }

  @override
  Future<void> stop() => _serialised(_stopNow);

  Future<void> _stopNow() async {
    _generation++;
    _preview.value = null;
    try {
      await _methods.invokeMethod<void>('stop');
    } on MissingPluginException {
      // Not on Android (tests); nothing to stop.
    }
  }

  @override
  Future<void> dispose() {
    return _serialised(() async {
      if (_disposed) return;
      _disposed = true;
      await _stopNow();
      await _subscription?.cancel();
      _subscription = null;
      _preview.dispose();
      await _frames.close();
      await _timings.close();
    });
  }

  @override
  Widget buildPreview() {
    return ValueListenableBuilder<_PreviewTexture?>(
      valueListenable: _preview,
      builder: (context, preview, _) {
        if (preview == null) return const ColoredBox(color: Colors.black);
        Widget view = RotatedBox(
          quarterTurns: preview.quarterTurns,
          child: AspectRatio(
            aspectRatio: preview.width / preview.height,
            child: Texture(textureId: preview.id),
          ),
        );
        if (previewMirrored) {
          // The buffer is never mirrored; mirroring the front preview is a
          // display effect only (plan 4.1).
          view = Transform.flip(flipX: true, child: view);
        }
        return AspectRatio(aspectRatio: preview.uprightAspect, child: view);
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
      'camera_unavailable' => CameraUnavailable(message),
      _ => LandmarkProcessingFailed(message),
    };
  }
}
