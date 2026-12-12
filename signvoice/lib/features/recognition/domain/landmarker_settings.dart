/// Which camera a landmark source uses. The project's own enum, so the
/// source interface does not depend on the camera plugin (plan 5).
enum CameraFacing { front, back }

/// The MediaPipe delegate (plan 4.1).
enum LandmarkerDelegate {
  cpu('cpu'),
  gpu('gpu');

  const LandmarkerDelegate(this.wireName);

  final String wireName;
}

/// The camera resolution preset (plan 4.1, fixed at Gate 1).
enum CameraResolution {
  low('low'),
  medium('medium');

  const CameraResolution(this.wireName);

  final String wireName;
}

/// Detector settings that are part of the contract (plan 4.1). Capture and
/// live recognition use the same values; they are written into every clip
/// and into `model_info.json`.
class LandmarkerSettings {
  const LandmarkerSettings({
    this.handDetection = 0.7,
    this.handPresence = 0.7,
    this.handTracking = 0.7,
    this.numHands = 2,
    this.delegate = LandmarkerDelegate.cpu,
    this.resolution = CameraResolution.medium,
  });

  final double handDetection;
  final double handPresence;
  final double handTracking;
  final int numHands;
  final LandmarkerDelegate delegate;
  final CameraResolution resolution;

  /// Only the lite pose model is used (plan 4.1).
  static const String poseModel = 'lite';

  LandmarkerSettings copyWith({
    LandmarkerDelegate? delegate,
    CameraResolution? resolution,
  }) {
    return LandmarkerSettings(
      handDetection: handDetection,
      handPresence: handPresence,
      handTracking: handTracking,
      numHands: numHands,
      delegate: delegate ?? this.delegate,
      resolution: resolution ?? this.resolution,
    );
  }

  /// The `landmarker` block of a clip header (plan 4.3).
  Map<String, Object> toJson() => {
    'hand_det': handDetection,
    'hand_presence': handPresence,
    'hand_track': handTracking,
    'num_hands': numHands,
    'pose': poseModel,
    'delegate': delegate.wireName,
    'resolution': resolution.wireName,
  };
}
