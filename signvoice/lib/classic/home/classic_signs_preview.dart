import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_demo_thumbnail.dart';

/// Every supported sign as a still of the 3D signer with its name, in a row that
/// scrolls sideways. Tapping one opens its detail page.
class ClassicSignsPreview extends StatelessWidget {
  const ClassicSignsPreview({super.key, required this.onSignTap, this.padding});

  final ValueChanged<SignEntry> onSignTap;

  /// Space before the first and after the last tile, so the row can run to
  /// the screen edges while lining up with the content above.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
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
            _SignTile(sign: sign, onTap: () => onSignTap(sign)),
          ],
        ],
      ),
    );
  }
}

/// One sign: a 76 dp still of the signer with the name under it.
class _SignTile extends StatelessWidget {
  const _SignTile({required this.sign, required this.onTap});

  static const double _size = 76;

  final SignEntry sign;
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
                SignDemoThumbnail(
                  sign: sign,
                  size: _size,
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
