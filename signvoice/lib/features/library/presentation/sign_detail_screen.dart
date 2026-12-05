import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/widgets/section_header.dart';
import 'package:signvoice/core/widgets/sign_monogram.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';

/// How to perform one sign: steps, and the handshape, location and movement
/// the recogniser looks for.
///
/// The recorded animation (plan 14.6) and the "Practise this sign" button
/// (plan 14.12) are added here when those phases start.
class SignDetailScreen extends StatelessWidget {
  const SignDetailScreen({super.key, required this.sign});

  final SignEntry sign;

  /// Pushes the detail page for [sign].
  static Future<void> open(BuildContext context, SignEntry sign) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SignDetailScreen(sign: sign)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(sign.displayText)),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.xxl,
            AppSpacing.screen,
            AppSpacing.xxxl,
          ),
          children: [
            Row(
              children: [
                SignMonogram(text: sign.monogram, size: 72),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          sign.displayText,
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Spoken as "${sign.spokenText}"',
                        style: theme.textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _Tag(label: sign.category.label),
                _Tag(label: sign.handsLabel),
              ],
            ),
            const SizedBox(height: AppSpacing.section),
            const SectionHeader(title: 'How to sign'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    for (var i = 0; i < sign.steps.length; i++) ...[
                      if (i > 0) const SizedBox(height: AppSpacing.md),
                      _Step(number: i + 1, text: sign.steps[i]),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.section),
            const SectionHeader(title: 'What the camera looks for'),
            Card(
              child: Column(
                children: [
                  _Feature(
                    icon: Icons.back_hand_outlined,
                    label: 'Handshape',
                    value: sign.handshape,
                  ),
                  const Divider(indent: 56),
                  _Feature(
                    icon: Icons.accessibility_new_rounded,
                    label: 'Location',
                    value: sign.location,
                  ),
                  const Divider(indent: 56),
                  _Feature(
                    icon: Icons.swipe_rounded,
                    label: 'Movement',
                    value: sign.movement,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.tips_and_updates_outlined,
                      color: colors.onPrimaryContainer,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Start and finish with your hands resting at your '
                        'sides. The pause tells SignVoice where the sign '
                        'begins and ends.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small outlined label such as "Greetings" or "One hand".
class _Tag extends StatelessWidget {
  const _Tag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.colorScheme.outline),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs + 2,
        ),
        child: Text(label, style: theme.textTheme.labelMedium),
      ),
    );
  }
}

/// Numbered instruction line.
class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Semantics(
      label: 'Step $number: $text',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox.square(
            dimension: 28,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.primary,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '$number',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onPrimary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                text,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSurface,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One of handshape, location or movement.
class _Feature extends StatelessWidget {
  const _Feature({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
    );
  }
}
