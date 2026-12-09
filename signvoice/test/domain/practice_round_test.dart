import 'package:flutter_test/flutter_test.dart';
import 'package:signvoice/features/practice/domain/practice_round.dart';

void main() {
  Duration s(double seconds) =>
      Duration(milliseconds: (seconds * 1000).round());

  test('counts down 3, 2, 1, then listens', () {
    final r = PracticeRound(target: 'yes');
    expect(r.phase, PracticePhase.countdown);
    expect(r.countdownLeft, 3);
    r.update(s(1.2));
    expect(r.countdownLeft, 2);
    r.update(s(2.5));
    expect(r.countdownLeft, 1);
    r.update(s(3));
    expect(r.phase, PracticePhase.listening);
    expect(r.listeningLeft, s(10));
    expect(r.listeningSecondsLeft, 10);
  });

  test('whole seconds left round up and never exceed the limit', () {
    final r = PracticeRound(target: 'yes')..update(s(3));
    expect(r.listeningSecondsLeft, 10);
    r.update(s(3.1));
    expect(r.listeningSecondsLeft, 10);
    r.update(s(4));
    expect(r.listeningSecondsLeft, 9);
    r.update(s(12.95));
    expect(r.listeningSecondsLeft, 1);
  });

  test('the target sign in time is a success', () {
    final r = PracticeRound(target: 'yes')..onSign('yes', s(5.5));
    expect(r.phase, PracticePhase.success);
    expect(r.duration, s(2.5));
    expect(r.finished, isTrue);
    r.update(s(20));
    expect(r.phase, PracticePhase.success);
  });

  test('signs during the countdown are ignored', () {
    final r = PracticeRound(target: 'yes')..onSign('yes', s(1));
    expect(r.phase, PracticePhase.countdown);
  });

  test('another sign is reported but does not end the round', () {
    final r = PracticeRound(target: 'yes')..onSign('no', s(4));
    expect(r.phase, PracticePhase.listening);
    expect(r.lookedLike, 'no');
    r.onSign('yes', s(6));
    expect(r.phase, PracticePhase.success);
  });

  test('times out after 10 s of listening', () {
    final r = PracticeRound(target: 'yes')..update(s(12.9));
    expect(r.phase, PracticePhase.listening);
    r.update(s(13));
    expect(r.phase, PracticePhase.timeout);
    expect(r.duration, s(10));
    r.onSign('yes', s(13.1));
    expect(r.phase, PracticePhase.timeout);
  });
}
