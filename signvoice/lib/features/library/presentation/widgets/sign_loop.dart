import 'package:flutter/material.dart';

import 'package:signvoice/features/library/data/sign_demo_assets.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_clip_player.dart';

/// The 3D signer making one sign over and over, without controls, for
/// decoration that still teaches (the Home header, onboarding). Plays at
/// half speed like the sign page's default, and shows the clearest still
/// when the system asks for reduced motion. Empty while the recording loads.
class SignLoop extends StatelessWidget {
  const SignLoop({
    super.key,
    required this.signId,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
  });

  final String signId;
  final BoxFit fit;
  final Alignment alignment;

  /// Same calm pace as the sign page's "Slow".
  static const double speed = 0.5;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return FutureBuilder(
      future: SignDemoAssets.load(DefaultAssetBundle.of(context)),
      builder: (context, snapshot) {
        final demo = snapshot.data?[signId];
        if (demo == null) return const SizedBox.expand();
        return SignClipPlayer(
          asset: SignDemoAssets.clip(signId),
          fps: demo.fps * SignDemoAssets.clipFramesPerRecorded,
          speed: speed,
          playing: !still,
          stillFrame: demo.keyFrameIndex * SignDemoAssets.clipFramesPerRecorded,
          fit: fit,
          alignment: alignment,
        );
      },
    );
  }
}
