import 'package:flutter/material.dart';

/// The SignVoice mark: a sign-language glyph on a rounded tile in the
/// theme's primary colour (ink on the light theme, white on the dark one),
/// used next to the app name and on the licence page.
///
/// Drawn rather than loaded from the launcher icon, so it follows the
/// theme (plan 14.13); the launcher icon is recoloured in a later step.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      label: 'SignVoice logo',
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(size * 0.3),
          ),
          child: Icon(
            Icons.sign_language_rounded,
            size: size * 0.6,
            color: colors.onPrimary,
          ),
        ),
      ),
    );
  }
}
