/// Turns per-tick model outputs into sign events (plan 13.3).
///
/// A sign is reported only after it wins several ticks in a row with enough
/// confidence, never twice in quick succession, and the same sign again
/// only after a pause ("none") in between. All times are seconds on the
/// session clock, so nothing here depends on the frame rate.
library;

import 'dart:math' as math;

import 'package:signvoice/features/recognition/domain/model_info.dart';

/// How eager recognition is (Settings, plan 14.9).
enum Sensitivity {
  high(0.9),
  normal(1),
  low(1.1);

  const Sensitivity(this.factor);

  /// Multiplies every threshold.
  final double factor;
}

/// One recognised sign.
class StabiliserEvent {
  const StabiliserEvent({
    required this.label,
    required this.confidence,
    required this.timeS,
  });

  final String label;
  final double confidence;

  /// Session time of the tick that fired, in seconds.
  final double timeS;
}

/// The state machine of plan 13.3.
class PredictionStabiliser {
  PredictionStabiliser(this.info, {this.sensitivity = Sensitivity.normal});

  final ModelInfo info;
  Sensitivity sensitivity;

  String _previous = _none;
  int _streak = 0;
  String? _lastEvent;
  double _lastEventS = double.negativeInfinity;
  bool _noneSinceLast = true;

  static const String _none = 'none';

  /// Handles one classification tick; returns an event when a sign fires.
  StabiliserEvent? onTick(List<double> probabilities, double timeS) {
    var top = 0;
    for (var i = 1; i < probabilities.length; i++) {
      if (probabilities[i] > probabilities[top]) top = i;
    }
    final label = info.labels[top];
    var candidate = _none;
    if (label != _none) {
      final needed = math.min(
        info.thresholds[label]! * sensitivity.factor,
        0.99,
      );
      if (probabilities[top] >= needed) candidate = label;
    }
    _streak = candidate == _previous ? _streak + 1 : 1;
    _previous = candidate;
    if (candidate == _none) {
      _noneSinceLast = true;
      return null;
    }
    final s = info.stabiliser;
    final sinceLast = timeS - _lastEventS;
    final repeatOk =
        candidate != _lastEvent ||
        (_noneSinceLast && sinceLast >= s.repeatGapS - 1e-9);
    if (_streak >= s.streak && sinceLast >= s.gapS - 1e-9 && repeatOk) {
      _lastEvent = candidate;
      _lastEventS = timeS;
      _noneSinceLast = false;
      _streak = 0;
      return StabiliserEvent(
        label: candidate,
        confidence: probabilities[top],
        timeS: timeS,
      );
    }
    return null;
  }

  /// No hand for a while (rule 5): the streak starts again.
  void resetStreak() {
    _streak = 0;
    _previous = _none;
    _noneSinceLast = true;
  }

  /// Forgets everything, as on a new session.
  void reset() {
    resetStreak();
    _lastEvent = null;
    _lastEventS = double.negativeInfinity;
  }
}
