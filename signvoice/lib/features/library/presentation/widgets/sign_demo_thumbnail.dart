import 'package:flutter/material.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/core/widgets/sign_monogram.dart';
import 'package:signvoice/features/library/data/sign_demo_assets.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';

/// Small still picture of the 3D signer at the clearest moment of a sign,
/// for lists. Shows the monogram if the sign has no picture.
class SignDemoThumbnail extends StatelessWidget {
  const SignDemoThumbnail({
    super.key,
    required this.sign,
    this.size = 56,
    this.radius = AppRadius.md,
  });

  final SignEntry sign;
  final double size;

  /// Corner radius; the Home sign row uses the tile radius.
  final double radius;

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(radius);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: corners,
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
            borderRadius: corners,
            child: Image.asset(
              SignDemoAssets.still(sign.id),
              width: size,
              height: size,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
              errorBuilder: (context, _, _) =>
                  SignMonogram(text: sign.monogram, size: size, radius: radius),
            ),
          ),
        ),
      ),
    );
  }
}
