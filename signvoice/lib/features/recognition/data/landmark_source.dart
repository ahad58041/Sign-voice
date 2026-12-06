import 'package:flutter/widgets.dart';

import 'package:signvoice/features/recognition/domain/landmark_frame.dart';
import 'package:signvoice/features/recognition/domain/landmarker_settings.dart';

/// Where landmark frames come from (plan 13.1): the phone camera with
/// MediaPipe, or a replayed clip. Screens only know this interface, so they
/// can be widget-tested and previewed in the browser.
abstract interface class LandmarkSource {
  /// Opens the camera (or the clip) and starts producing [frames].
  Future<void> start(CameraFacing facing, LandmarkerSettings settings);

  /// Stops producing frames and releases the camera and native resources.
  /// Safe to call when not started.
  Future<void> stop();

  /// Processed frames, in time order. A broadcast stream that stays open
  /// across [start] and [stop]; closed by [dispose].
  Stream<LandmarkFrame> get frames;

  /// Per-frame timing for diagnostics (spike measurements, plan 10.3).
  Stream<FrameTiming> get timings;

  /// The camera preview, or a placeholder when nothing is running.
  Widget buildPreview();

  /// Whether [buildPreview] shows a mirrored image (front camera). The
  /// landmark overlay is mirrored only when drawn on a mirrored preview
  /// (plan 4.1).
  bool get previewMirrored;

  /// Stops and closes the streams. The source cannot be used afterwards.
  Future<void> dispose();
}

/// Timing of one processed frame.
class FrameTiming {
  const FrameTiming({
    required this.tMs,
    required this.nativeMs,
    this.stageMs = const [],
    required this.roundTripMs,
    required this.droppedSinceLast,
  });

  /// Frame time on the session clock (plan 4.6).
  final int tMs;

  /// Time spent in Kotlin (NV21 conversion and MediaPipe).
  final double nativeMs;

  /// Kotlin time per stage (NV21 conversion, hands, pose); empty when the
  /// source has no stages (replay).
  final List<double> stageMs;

  /// Time from the frame's arrival in Dart to its result.
  final double roundTripMs;

  /// Camera frames dropped while this one was in flight (plan 10.2).
  final int droppedSinceLast;
}

/// Base class of the errors a landmark source reports (plan 10.2).
sealed class LandmarkSourceException implements Exception {
  const LandmarkSourceException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// No camera with the requested facing, or it could not be opened.
final class CameraUnavailable extends LandmarkSourceException {
  const CameraUnavailable(super.message);
}

/// MediaPipe failed to load its models or start.
final class LandmarkerInitFailed extends LandmarkSourceException {
  const LandmarkerInitFailed(super.message);
}

/// Dart and Kotlin implement different contract versions.
final class ContractMismatch extends LandmarkSourceException {
  const ContractMismatch(super.message);
}

/// Processing a frame failed.
final class LandmarkProcessingFailed extends LandmarkSourceException {
  const LandmarkProcessingFailed(super.message);
}
