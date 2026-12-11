import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// The signer's clearest pose from every view round her (an animated WebP
/// from `tools/avatar/pack.py`, one frame per view), decoded up front so
/// dragging her round never waits for the decoder.
///
/// About 1 MB of memory per view at 512 px; the owner calls [dispose].
class SignTurnFrames {
  SignTurnFrames._(this.frames);

  /// One image per view, in view order (view 0 is the front).
  final List<ui.Image> frames;

  /// Decodes every frame of [asset].
  static Future<SignTurnFrames> load(AssetBundle bundle, String asset) async {
    final data = await bundle.load(asset);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    try {
      final frames = <ui.Image>[];
      for (var i = 0; i < codec.frameCount; i++) {
        frames.add((await codec.getNextFrame()).image);
      }
      return SignTurnFrames._(frames);
    } finally {
      codec.dispose();
    }
  }

  void dispose() {
    for (final frame in frames) {
      frame.dispose();
    }
  }
}
