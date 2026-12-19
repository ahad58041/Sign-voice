import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/core/theme/sign_tints.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/domain/sign_demo.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_figure.dart';

/// One step of a sign: its drawing on the sign's folder colour with the
/// step number, and a few words beside it (plan 14.14).
class SignStepRow extends StatelessWidget {
  const SignStepRow({
    super.key,
    required this.number,
    required this.step,
    required this.tint,
    this.signId,
    this.demo,
  });

  static const double _pictureWidth = 112;
  static const double _pictureHeight = 100;
  static const double _badge = 32;

  final int number;
  final SignStep step;
  final SignTint tint;

  /// The recording to draw the step from; null while it loads.
  final SignDemo? demo;

  /// The sign, whose clean handshape the pictures draw; the recorded one
  /// if null.
  final String? signId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final frames = demo?.frames;

    return Semantics(
      label: 'Step $number: ${step.text}',
      excludeSemantics: true,
      child: Row(
        children: [
          SizedBox(
            width: _pictureWidth,
            height: _pictureHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: ColoredBox(
                color: tint.container,
                child: Stack(
                  children: [
                    if (frames != null)
                      Positioned.fill(
                        child: SignFigure(
                          signId: signId,
                          frame: frames[step.frame.clamp(0, frames.length - 1)],
                        ),
                      ),
                    Positioned(
                      right: AppSpacing.xs,
                      bottom: AppSpacing.xs,
                      child: SizedBox.square(
                        dimension: _badge,
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            color: AppColors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            // A fixed size: the circle does not grow.
                            child: Text(
                              '$number',
                              textScaler: TextScaler.noScaling,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: AppColors.folderInk,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(child: Text(step.text, style: theme.textTheme.titleMedium)),
        ],
      ),
    );
  }
}
