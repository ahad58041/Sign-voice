import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/sign_tints.dart';

/// Rounded tile with a sign's initials, used where a sign has no picture.
///
/// Lilac by default; pass the sign's [tint] so it keeps one colour
/// everywhere it appears (plan 14.13).
class SignMonogram extends StatelessWidget {
  const SignMonogram({
    super.key,
    required this.text,
    this.size = 48,
    this.tint,
    this.radius,
  });

  final String text;
  final double size;

  /// Background and letter colour; the theme's primary container if null.
  final SignTint? tint;

  /// Corner radius; 18 from 64 dp up and 10 below if null.
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tint?.container ?? colors.primaryContainer,
            borderRadius: BorderRadius.circular(
              radius ?? (size >= 64 ? AppRadius.lg : AppRadius.sm),
            ),
          ),
          child: Center(
            child: Text(
              text,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: size * 0.36,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: tint?.onContainer ?? colors.onPrimaryContainer,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
