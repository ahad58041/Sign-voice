import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';

/// Rounded tile with a sign's initials. Stands in for the sign animation
/// until the team records them (plan 14.6).
class SignMonogram extends StatelessWidget {
  const SignMonogram({super.key, required this.text, this.size = 48});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(
              size >= 64 ? AppRadius.lg : AppRadius.sm,
            ),
          ),
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                fontSize: size * 0.36,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: colors.onPrimaryContainer,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
