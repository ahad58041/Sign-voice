import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';

/// Centred icon, title and explanation for a screen or section with no
/// content yet. An optional action button sits underneath.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  /// Smaller icon and spacing, for use inside a card.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tileSize = compact ? 48.0 : 72.0;
    final extraAction = action;

    return Padding(
      padding: EdgeInsets.all(compact ? AppSpacing.xl : AppSpacing.xxxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: tileSize,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: tileSize * 0.46,
                color: colors.onPrimaryContainer,
              ),
            ),
          ),
          SizedBox(height: compact ? AppSpacing.md : AppSpacing.xl),
          Text(
            title,
            textAlign: TextAlign.center,
            style: compact
                ? theme.textTheme.titleSmall
                : theme.textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: compact
                  ? theme.textTheme.bodyMedium
                  : theme.textTheme.bodyLarge,
            ),
          ),
          if (extraAction != null) ...[
            const SizedBox(height: AppSpacing.xl),
            extraAction,
          ],
        ],
      ),
    );
  }
}
