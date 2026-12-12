/// One practice attempt as a small state machine (plan 14.12), in plain
/// Dart with the time passed in, so every rule is unit-tested.
library;

/// Where the attempt is.
enum PracticePhase {
  /// "3, 2, 1" before listening starts.
  countdown,

  /// Waiting for the target sign.
  listening,

  /// The target sign fired in time.
  success,

  /// The time ran out.
  timeout,
}

/// Counts down, then listens for [target] for [limit].
class PracticeRound {
  PracticeRound({
    required this.target,
    this.countdown = const Duration(seconds: 3),
    this.limit = const Duration(seconds: 10),
  });

  /// The sign id being practised.
  final String target;

  final Duration countdown;

  /// How long the user has to sign after the countdown (plan 14.12).
  final Duration limit;

  PracticePhase _phase = PracticePhase.countdown;
  Duration _elapsed = Duration.zero;
  Duration? _successAt;
  String? _lookedLike;

  PracticePhase get phase => _phase;

  /// Whole seconds left in the countdown (3, 2, 1), or 0 after it.
  int get countdownLeft {
    if (_phase != PracticePhase.countdown) return 0;
    final left = countdown - _elapsed;
    return (left.inMilliseconds / 1000).ceil();
  }

  /// Time left to sign while listening.
  Duration get listeningLeft {
    if (_phase != PracticePhase.listening) return Duration.zero;
    final left = countdown + limit - _elapsed;
    return left.isNegative ? Duration.zero : left;
  }

  /// Whole seconds left to sign, rounded up: 10 at the start of listening,
  /// 1 in the last second.
  int get listeningSecondsLeft => (listeningLeft.inMilliseconds / 1000).ceil();

  /// The last other sign that fired while listening ("That looked like").
  String? get lookedLike => _lookedLike;

  /// Time from the end of the countdown to the success, or the full limit.
  Duration get duration => _successAt ?? limit;

  /// Whether the attempt has ended.
  bool get finished =>
      _phase == PracticePhase.success || _phase == PracticePhase.timeout;

  /// Moves the clock to [elapsed] since the round started.
  void update(Duration elapsed) {
    if (finished) return;
    _elapsed = elapsed;
    if (_phase == PracticePhase.countdown && elapsed >= countdown) {
      _phase = PracticePhase.listening;
    }
    if (_phase == PracticePhase.listening && elapsed >= countdown + limit) {
      _phase = PracticePhase.timeout;
    }
  }

  /// A sign fired at [elapsed]. Signs during the countdown are ignored.
  void onSign(String label, Duration elapsed) {
    update(elapsed);
    if (_phase != PracticePhase.listening) return;
    if (label == target) {
      _phase = PracticePhase.success;
      _successAt = elapsed - countdown;
    } else {
      _lookedLike = label;
    }
  }
}
