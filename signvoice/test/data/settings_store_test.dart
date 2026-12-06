import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:signvoice/core/services/settings_store.dart';
import 'package:signvoice/features/recognition/domain/landmarker_settings.dart';
import 'package:signvoice/features/recognition/domain/prediction_stabiliser.dart';

void main() {
  test('defaults follow plan 14.9', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await SettingsStore.load();
    expect(s.onboardingDone, isFalse);
    expect(s.ttsRate, 0.5);
    expect(s.ttsPitch, 1.0);
    expect(s.autoSpeak, isTrue);
    expect(s.vibration, isTrue);
    expect(s.saveHistory, isTrue);
    expect(s.defaultCamera, CameraFacing.front);
    expect(s.dominantHand, DominantHand.right);
    expect(s.showOverlay, isFalse);
    expect(s.sensitivity, Sensitivity.normal);
  });

  test('changes notify once and survive a reload', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await SettingsStore.load();
    var notified = 0;
    s.addListener(() => notified++);

    s
      ..dominantHand = DominantHand.left
      ..dominantHand = DominantHand.left
      ..sensitivity = Sensitivity.low
      ..defaultCamera = CameraFacing.back
      ..saveHistory = false
      ..ttsRate = 0.7;
    expect(notified, 5);

    final again = await SettingsStore.load();
    expect(again.dominantHand, DominantHand.left);
    expect(again.sensitivity, Sensitivity.low);
    expect(again.defaultCamera, CameraFacing.back);
    expect(again.saveHistory, isFalse);
    expect(again.ttsRate, 0.7);
  });

  test('out-of-range or unknown stored values fall back safely', () async {
    SharedPreferences.setMockInitialValues({
      'tts_rate': 5.0,
      'sensitivity': 'extreme',
      'dominant_hand': 'both',
    });
    final s = await SettingsStore.load();
    expect(s.ttsRate, SettingsStore.maxRate);
    expect(s.sensitivity, Sensitivity.normal);
    expect(s.dominantHand, DominantHand.right);
  });
}
