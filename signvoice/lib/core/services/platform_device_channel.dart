import 'package:flutter/services.dart';

import 'package:signvoice/core/services/device_channel.dart';

/// [DeviceChannel] over the `signvoice/device` method channel.
///
/// Contract (same text in `DeviceChannel.kt`):
/// - `vibrate` `{ms: int}` -> null
/// - `keepScreenOn` `{on: bool}` -> null
/// - `openTtsSettings` -> null
/// - `mediaVolume` -> double from 0 to 1
class PlatformDeviceChannel implements DeviceChannel {
  PlatformDeviceChannel();

  static const MethodChannel _channel = MethodChannel('signvoice/device');

  @override
  Future<void> vibrate(Duration duration) =>
      _call('vibrate', {'ms': duration.inMilliseconds});

  @override
  Future<void> setKeepScreenOn(bool on) => _call('keepScreenOn', {'on': on});

  @override
  Future<void> openTtsSettings() => _call('openTtsSettings');

  @override
  Future<double?> mediaVolume() async {
    try {
      final value = await _channel.invokeMethod<double>('mediaVolume');
      return value?.clamp(0.0, 1.0);
    } on PlatformException {
      return null;
    }
  }

  /// Device extras never stop recognition: a failure is ignored.
  Future<void> _call(String method, [Map<String, Object>? args]) async {
    try {
      await _channel.invokeMethod<void>(method, args);
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }
}
