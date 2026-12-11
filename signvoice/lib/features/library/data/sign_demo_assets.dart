import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:signvoice/features/library/domain/sign_demo.dart';

/// Loads the sign recordings bundled in `assets/signs/sign_demos.json` once
/// and keeps them for the app's lifetime (about 100 KB), and names the
/// signer clips rendered from them by `tools/avatar/`.
abstract final class SignDemoAssets {
  static const String path = 'assets/signs/sign_demos.json';

  /// Views rendered round the signer (`tools/avatar/render.mjs --angles`),
  /// evenly spaced; view 0 is the front.
  static const int views = 12;

  /// The animated signer clip of a sign, seen from [view].
  static String clip(String signId, {int view = 0}) =>
      'assets/signs/${signId}_v${view.toString().padLeft(2, '0')}.webp';

  /// The clearest moment of a sign from every view, one frame per view, in
  /// view order: what the signer looks like while being turned.
  static String turn(String signId) => 'assets/signs/${signId}_turn.webp';

  /// The still picture of a sign's clearest moment, for lists.
  static String still(String signId) => 'assets/signs/${signId}_still.webp';

  /// The clips are rendered at twice the recording's frame rate
  /// (`tools/avatar/pack.py` STEPS).
  static const int clipFramesPerRecorded = 2;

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
