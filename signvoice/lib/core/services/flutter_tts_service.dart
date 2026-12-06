import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'package:signvoice/core/services/tts_service.dart';

/// [TtsService] on `flutter_tts`: the Android text-to-speech engine on the
/// phone and the browser's speech synthesis in the web preview.
class FlutterTtsService implements TtsService {
  FlutterTtsService();

  /// The language of the signs (plan 14.7).
  static const String language = 'en-US';

  final FlutterTts _tts = FlutterTts();
  Future<TtsReadiness>? _ready;

  @override
  Future<TtsReadiness> check() => _ready ??= _init();

  Future<TtsReadiness> _init() async {
    try {
      final available = await _tts.isLanguageAvailable(language);
      if (available != true) return TtsReadiness.languageMissing;
      if (defaultTargetPlatform == TargetPlatform.android && !kIsWeb) {
        final installed = await _tts.isLanguageInstalled(language);
        if (installed != true) return TtsReadiness.languageMissing;
      }
      await _tts.setLanguage(language);
      // Do not wait for the end of a phrase: the next sign interrupts it.
      await _tts.awaitSpeakCompletion(false);
      return TtsReadiness.ready;
    } on Object catch (error) {
      debugPrint('Text to speech is not available: $error');
      _ready = null;
      return TtsReadiness.unavailable;
    }
  }

  @override
  Future<void> speak(
    String text, {
    required double rate,
    required double pitch,
  }) async {
    if (await check() == TtsReadiness.unavailable) return;
    await _tts.stop();
    await _tts.setSpeechRate(rate);
    await _tts.setPitch(pitch);
    await _tts.speak(text);
  }

  @override
  Future<void> stop() async {
    await _tts.stop();
  }
}
