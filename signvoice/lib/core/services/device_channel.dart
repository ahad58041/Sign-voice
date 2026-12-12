/// Small phone features without a package (plan 7): vibration, keeping
/// the screen on, the TTS settings page and the media volume.
library;

/// The `signvoice/device` channel, or a stand-in where it does not exist.
abstract interface class DeviceChannel {
  /// Vibrates once. Uses the system vibrator, not haptic feedback, which
  /// is silent when touch feedback is off (plan 14.4).
  Future<void> vibrate(Duration duration);

  /// Keeps the screen on while the live screen is open and running.
  Future<void> setKeepScreenOn(bool on);

  /// Opens Android's text-to-speech settings to install a voice.
  Future<void> openTtsSettings();

  /// Media volume from 0 to 1, or null when unknown.
  Future<double?> mediaVolume();
}

/// A [DeviceChannel] that does nothing: the browser preview and tests.
class NoDeviceChannel implements DeviceChannel {
  NoDeviceChannel({this.volume});

  /// What [mediaVolume] reports.
  double? volume;

  /// Vibrations requested, for tests.
  int vibrations = 0;

  /// The last value passed to [setKeepScreenOn].
  bool keepScreenOn = false;

  @override
  Future<void> vibrate(Duration duration) async => vibrations++;

  @override
  Future<void> setKeepScreenOn(bool on) async => keepScreenOn = on;

  @override
  Future<void> openTtsSettings() async {}

  @override
  Future<double?> mediaVolume() async => volume;
}
