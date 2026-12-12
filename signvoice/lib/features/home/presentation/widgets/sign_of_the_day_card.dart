import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/sign_tints.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_demo_thumbnail.dart';

/// Lilac bento tile with one sign from the catalogue, chosen by the date.
/// The whole tile is one button that opens the sign's detail page;
/// TalkBack reads it as one node: "Sign of the day", the sign, its
/// handshape and location, "Learn it".
class SignOfTheDayCard extends StatelessWidget {
  const SignOfTheDayCard({super.key, required this.sign, required this.onTap});

  final SignEntry sign;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tint = Theme.of(context).brightness == Brightness.dark
        ? SignTints.lilacDark
        : SignTints.lilacLight;

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: tint.container,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 128),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                'Sign of the day',
                                style: textTheme.labelMedium?.copyWith(
                                  color: tint.accent,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            SignDemoThumbnail(sign: sign, size: 44),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          sign.displayText,
                          style: textTheme.titleMedium?.copyWith(
                            color: tint.onContainer,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${sign.handshape}. ${sign.location}.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: tint.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Learn it',
                            style: textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: tint.onContainer,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: tint.onContainer,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
