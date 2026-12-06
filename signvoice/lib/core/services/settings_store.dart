import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:signvoice/features/recognition/domain/landmarker_settings.dart';
import 'package:signvoice/features/recognition/domain/prediction_stabiliser.dart';

/// Which hand the user signs with (plan 4.4 step 2).
enum DominantHand { right, left }

/// The user's preferences, kept in `shared_preferences` (plan 14.9).
///
/// One instance lives in `AppScope`; widgets listen to it with a
/// `ListenableBuilder`. Every setter saves at once, so nothing is lost when
/// the app is closed.
class SettingsStore extends ChangeNotifier {
  SettingsStore(this._prefs);

  /// Loads the saved values.
  static Future<SettingsStore> load() async =>
      SettingsStore(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  static const String _onboardingDone = 'onboarding_done';
  static const String _displayName = 'display_name';
  static const String _ttsRate = 'tts_rate';
  static const String _ttsPitch = 'tts_pitch';
  static const String _autoSpeak = 'auto_speak';
  static const String _vibration = 'vibration';
  static const String _saveHistory = 'save_history';
  static const String _defaultCamera = 'default_camera';
  static const String _dominantHand = 'dominant_hand';
  static const String _showOverlay = 'show_overlay';
  static const String _sensitivity = 'sensitivity';

  /// Speech rate and pitch limits offered in Settings.
  static const double minRate = 0.2;
  static const double maxRate = 0.8;
  static const double minPitch = 0.6;
  static const double maxPitch = 1.4;

  bool get onboardingDone => _prefs.getBool(_onboardingDone) ?? false;
  set onboardingDone(bool value) => _setBool(_onboardingDone, value);

  /// Optional, local only, used for the greeting (plan 2.3).
  String get displayName => _prefs.getString(_displayName) ?? '';
  set displayName(String value) => _setString(_displayName, value.trim());

  double get ttsRate =>
      (_prefs.getDouble(_ttsRate) ?? 0.5).clamp(minRate, maxRate);
  set ttsRate(double value) => _setDouble(_ttsRate, value);

  double get ttsPitch =>
      (_prefs.getDouble(_ttsPitch) ?? 1.0).clamp(minPitch, maxPitch);
  set ttsPitch(double value) => _setDouble(_ttsPitch, value);

  bool get autoSpeak => _prefs.getBool(_autoSpeak) ?? true;
  set autoSpeak(bool value) => _setBool(_autoSpeak, value);

  bool get vibration => _prefs.getBool(_vibration) ?? true;
  set vibration(bool value) => _setBool(_vibration, value);

  /// Off means no record of what was signed is kept (plan 14.9).
  bool get saveHistory => _prefs.getBool(_saveHistory) ?? true;
  set saveHistory(bool value) => _setBool(_saveHistory, value);

  CameraFacing get defaultCamera => _prefs.getString(_defaultCamera) == 'back'
      ? CameraFacing.back
      : CameraFacing.front;
  set defaultCamera(CameraFacing value) =>
      _setString(_defaultCamera, value == CameraFacing.back ? 'back' : 'front');

  DominantHand get dominantHand => _prefs.getString(_dominantHand) == 'left'
      ? DominantHand.left
      : DominantHand.right;
  set dominantHand(DominantHand value) => _setString(_dominantHand, value.name);

  bool get showOverlay => _prefs.getBool(_showOverlay) ?? false;
  set showOverlay(bool value) => _setBool(_showOverlay, value);

  Sensitivity get sensitivity => switch (_prefs.getString(_sensitivity)) {
    'high' => Sensitivity.high,
    'low' => Sensitivity.low,
    _ => Sensitivity.normal,
  };
  set sensitivity(Sensitivity value) => _setString(_sensitivity, value.name);

  void _setBool(String key, bool value) {
    if (_prefs.getBool(key) == value) return;
    _save(_prefs.setBool(key, value));
  }

  void _setDouble(String key, double value) {
    if (_prefs.getDouble(key) == value) return;
    _save(_prefs.setDouble(key, value));
  }

  void _setString(String key, String value) {
    if (_prefs.getString(key) == value) return;
    _save(_prefs.setString(key, value));
  }

  /// `shared_preferences` updates its cache before the write finishes, so
  /// listeners see the new value at once; the write itself is not awaited.
  void _save(Future<bool> write) {
    notifyListeners();
    unawaited(write);
  }
}
