/// Measurements of the landmark spike (plan 10.3 step 4): processed frames
/// per second, time per frame and hand counts.
///
/// Frames are counted in whole seconds of the session clock. The first and
/// the current (unfinished) second are left out of the rate figures, since
/// both are partial.
class SpikeStats {
  final Map<int, int> _framesPerSecond = {};
  final List<double> _nativeMs = [];
  final List<double> _roundTripMs = [];
  final List<List<double>> _stageMs = [[], [], []];
  final List<int> _handCounts = [0, 0, 0];
  int _dropped = 0;
  int _poseFrames = 0;
  int _firstSecond = -1;
  int _lastSecond = -1;

  /// Records one processed frame.
  void add({
    required int tMs,
    required double nativeMs,
    required double roundTripMs,
    required int dropped,
    required int handCount,
    required bool hasPose,
    List<double> stageMs = const [],
  }) {
    for (var i = 0; i < stageMs.length && i < 3; i++) {
      // Pose runs on every second frame; count only frames where it ran.
      if (i < 2 || stageMs[i] > 0) _stageMs[i].add(stageMs[i]);
    }
    final second = tMs ~/ 1000;
    if (_firstSecond == -1) _firstSecond = second;
    _lastSecond = second;
    _framesPerSecond.update(second, (n) => n + 1, ifAbsent: () => 1);
    _nativeMs.add(nativeMs);
    _roundTripMs.add(roundTripMs);
    _handCounts[handCount.clamp(0, 2)]++;
    _dropped += dropped;
    if (hasPose) _poseFrames++;
  }

  /// Total processed frames.
  int get frames => _nativeMs.length;

  /// Camera frames dropped because one was still in flight.
  int get dropped => _dropped;

  /// Frames with no hand, one hand and two hands.
  List<int> get handCounts => List.unmodifiable(_handCounts);

  /// Frames that carried a fresh pose.
  int get poseFrames => _poseFrames;

  /// Whole seconds measured (first and current second excluded).
  int get seconds => _completeSeconds().length;

  /// Median processed frames per second over complete seconds.
  double? get medianFps => _percentile(_completeSeconds(), 0.5);

  /// 10th percentile of processed frames per second (plan 10.3 go rule).
  double? get p10Fps => _percentile(_completeSeconds(), 0.1);

  /// Frames processed in the last complete second.
  int? get lastFps {
    final complete = _completeSeconds();
    return complete.isEmpty ? null : _framesPerSecond[_lastSecond - 1] ?? 0;
  }

  double? get medianNativeMs => _percentile(_nativeMs, 0.5);
  double? get p90NativeMs => _percentile(_nativeMs, 0.9);
  double? get medianRoundTripMs => _percentile(_roundTripMs, 0.5);

  /// Median Kotlin time of NV21 conversion, hands and pose (pose over the
  /// frames where it ran).
  List<double?> get medianStageMs => [
    for (final stage in _stageMs) _percentile(stage, 0.5),
  ];

  List<double> _completeSeconds() => [
    for (var s = _firstSecond + 1; s < _lastSecond; s++)
      (_framesPerSecond[s] ?? 0).toDouble(),
  ];

  /// Nearest-rank percentile; null when there are no values.
  static double? _percentile(List<double> values, double p) {
    if (values.isEmpty) return null;
    final sorted = [...values]..sort();
    final rank = (p * sorted.length).ceil().clamp(1, sorted.length);
    return sorted[rank - 1];
  }

  /// All figures as a JSON-ready map, for the measurement file.
  Map<String, Object?> toJson() => {
    'frames': frames,
    'seconds': seconds,
    'median_fps': medianFps,
    'p10_fps': p10Fps,
    'median_native_ms': medianNativeMs,
    'p90_native_ms': p90NativeMs,
    'median_round_trip_ms': medianRoundTripMs,
    'median_convert_ms': medianStageMs[0],
    'median_hands_ms': medianStageMs[1],
    'median_pose_ms': medianStageMs[2],
    'dropped': dropped,
    'frames_no_hand': _handCounts[0],
    'frames_one_hand': _handCounts[1],
    'frames_two_hands': _handCounts[2],
    'pose_frames': poseFrames,
  };
}
