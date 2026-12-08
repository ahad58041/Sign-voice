import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:signvoice/features/library/domain/sign_demo.dart';

/// Loads the sign drawings bundled in `assets/signs/sign_demos.json` once and
/// keeps them for the app's lifetime (about 70 KB).
abstract final class SignDemoAssets {
  static const String path = 'assets/signs/sign_demos.json';

  static Future<SignDemoSet>? _cached;

  /// The parsed drawings. A failed load is not cached, so the next call
  /// tries again.
  static Future<SignDemoSet> load(AssetBundle bundle) {
    return _cached ??= _read(bundle).catchError((Object error) {
      _cached = null;
      throw error;
    });
  }

  static Future<SignDemoSet> _read(AssetBundle bundle) async {
    final text = await bundle.loadString(path);
    return SignDemoSet.fromJson(jsonDecode(text) as Map<String, Object?>);
  }
}
