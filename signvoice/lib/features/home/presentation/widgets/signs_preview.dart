import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/sign_tints.dart';
import 'package:signvoice/core/widgets/sign_monogram.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';

/// Every supported sign as a tinted tile with its name, in a row that
/// scrolls sideways. Tapping one opens its detail page.
class SignsPreview extends StatelessWidget {
  const SignsPreview({super.key, required this.onSignTap, this.padding});

  final ValueChanged<SignEntry> onSignTap;

  /// Space before the first and after the last tile, so the row can run to
  /// the screen edges while lining up with the content above.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;

    // A Row in a scroll view rather than a ListView, so the height follows
    // the names at any text size.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, sign) in SignCatalogue.all.indexed) ...[
            if (i > 0) const SizedBox(width: AppSpacing.tileGap),
            _SignTile(
              sign: sign,
              tint: SignTints.forSign(sign.id, brightness),
              onTap: () => onSignTap(sign),
            ),
          ],
        ],
      ),
    );
  }
}

/// One sign: a 76 dp monogram tile with the name under it.
class _SignTile extends StatelessWidget {
  const _SignTile({
    required this.sign,
    required this.tint,
    required this.onTap,
  });

  static const double _size = 76;

  final SignEntry sign;
  final SignTint tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.tile),
          child: SizedBox(
            width: _size,
            child: Column(
              children: [
                SignMonogram(
                  text: sign.monogram,
                  size: _size,
                  tint: tint,
                  radius: AppRadius.tile,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  sign.displayText,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
