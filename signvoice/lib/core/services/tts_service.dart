/// Speaks recognised phrases with the phone's built-in voice (plan 14.7).
library;

/// Whether speech can work right now.
enum TtsReadiness {
  /// The English voice is installed.
  ready,

  /// The engine works but has no English voice: open the TTS settings.
  languageMissing,

  /// No speech engine was found.
  unavailable,
}

/// One instance in `AppScope`. The language is fixed to US English, the
/// language of the signs (plan 3).
abstract interface class TtsService {
  /// Checks the engine and the English voice. Safe to call more than once.
  Future<TtsReadiness> check();

  /// Stops any phrase still being spoken, then speaks [text], so a new sign
  /// interrupts the old one instead of queueing behind it.
  Future<void> speak(
    String text, {
    required double rate,
    required double pitch,
  });

  /// Stops speaking.
  Future<void> stop();
}

/// A silent [TtsService] for tests and builds without speech.
class SilentTtsService implements TtsService {
  SilentTtsService({this.readiness = TtsReadiness.ready});

  /// What [check] reports.
  TtsReadiness readiness;

  /// Every phrase passed to [speak], oldest first.
  final List<String> spoken = [];

  @override
  Future<TtsReadiness> check() async => readiness;

  @override
  Future<void> speak(
    String text, {
    required double rate,
    required double pitch,
  }) async {
    spoken.add(text);
  }

  @override
  Future<void> stop() async {}
}
