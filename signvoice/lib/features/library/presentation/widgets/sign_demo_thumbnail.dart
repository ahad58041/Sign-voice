import 'package:flutter/material.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/core/widgets/sign_monogram.dart';
import 'package:signvoice/features/library/data/sign_demo_assets.dart';
import 'package:signvoice/features/library/domain/avatar/avatar_mesh.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/widgets/avatar_painter.dart';

/// Small still picture of the 3D signer at the clearest moment of a sign,
/// for lists. Shows the monogram while the recordings load, or if the sign
/// has none.
class SignDemoThumbnail extends StatelessWidget {
  const SignDemoThumbnail({super.key, required this.sign, this.size = 56});

  final SignEntry sign;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = SignMonogram(text: sign.monogram, size: size);

    return ExcludeSemantics(
      child: FutureBuilder(
        future: SignDemoAssets.load(DefaultAssetBundle.of(context)),
        builder: (context, snapshot) {
          final demo = snapshot.data?[sign.id];
          if (demo == null) return fallback;
          return SizedBox.square(
            dimension: size,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.md),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.avatarBackdropTop,
                    AppColors.avatarBackdropBottom,
                  ],
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: AvatarPainter(
                      frame: demo.keyFrame,
                      detail: AvatarDetail.thumbnail,
                      view: AvatarPainter.closeView,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
