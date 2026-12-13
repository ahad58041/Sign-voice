import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/sign_tints.dart';
import 'package:signvoice/core/widgets/folder_card.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_hand.dart';

/// The front folder on Home: today's sign, how it moves, and its hand. The
/// whole folder opens the sign's page.
class SignOfTheDayFolder extends StatelessWidget {
  const SignOfTheDayFolder({
    super.key,
    required this.sign,
    required this.onTap,
  });

  final SignEntry sign;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return FolderCard(
      label: 'Today',
      semanticLabel: 'Sign of the day, ${sign.displayText}, ${sign.movement}',
      tint: SignTint(
        container: scheme.surface,
        onContainer: scheme.onSurface,
        accent: scheme.onSurfaceVariant,
      ),
      tabStart: 4,
      tabWidth: 112,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 11,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                0,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      sign.displayText,
                      style: theme.textTheme.displaySmall,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      sign.movement,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(flex: 9, child: SignHand(signId: sign.id)),
        ],
      ),
    );
  }
}
