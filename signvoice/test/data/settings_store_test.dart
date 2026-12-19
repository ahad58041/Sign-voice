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
    expect(s.showOverlay, isTrue);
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

  group('appearance (plan 14.13)', () {
    test('defaults to system', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await SettingsStore.load();
      expect(s.appearance, Appearance.system);
      expect(s.appearanceListenable.value, Appearance.system);
    });

    test('every value survives a reload', () async {
      for (final value in Appearance.values) {
        SharedPreferences.setMockInitialValues({});
        final s = await SettingsStore.load();
        s.appearance = value;
        final again = await SettingsStore.load();
        expect(again.appearance, value);
      }
    });

    test('an unknown stored value is read as system', () async {
      SharedPreferences.setMockInitialValues({'theme_mode': 'sepia'});
      final s = await SettingsStore.load();
      expect(s.appearance, Appearance.system);
    });

    test('the listenable changes only with the appearance', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await SettingsStore.load();
      var changes = 0;
      s.appearanceListenable.addListener(() => changes++);

      s
        ..ttsRate = 0.7
        ..ttsPitch = 1.2
        ..vibration = false;
      expect(changes, 0);

      s
        ..appearance = Appearance.dark
        ..appearance = Appearance.dark;
      expect(changes, 1);
      expect(s.appearanceListenable.value, Appearance.dark);
    });
  });

  group('ui style', () {
    test('defaults to folders, and unknown values read as folders', () async {
      SharedPreferences.setMockInitialValues({});
      expect((await SettingsStore.load()).uiStyle, UiStyle.folders);
      SharedPreferences.setMockInitialValues({'ui_style': 'neon'});
      expect((await SettingsStore.load()).uiStyle, UiStyle.folders);
    });

    test('classic survives a reload and notifies once', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await SettingsStore.load();
      var changes = 0;
      s.uiStyleListenable.addListener(() => changes++);
      s
        ..uiStyle = UiStyle.classic
        ..uiStyle = UiStyle.classic
        ..ttsRate = 0.7;
      expect(changes, 1);
      expect((await SettingsStore.load()).uiStyle, UiStyle.classic);
    });
  });
}
