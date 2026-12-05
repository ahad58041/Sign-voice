import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/widgets/brand_mark.dart';
import 'package:signvoice/core/widgets/empty_state.dart';
import 'package:signvoice/core/widgets/section_header.dart';
import 'package:signvoice/features/home/presentation/widgets/home_header.dart';
import 'package:signvoice/features/home/presentation/widgets/sign_of_the_day_card.dart';
import 'package:signvoice/features/home/presentation/widgets/signs_preview.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/sign_detail_screen.dart';
import 'package:signvoice/features/settings/presentation/help_screen.dart';

/// Dashboard tab: what the app does, today's sign, the supported signs and
/// recent translations.
///
/// Every number shown comes from the catalogue. Live translation and history
/// are not built yet, so their parts say so instead of showing made-up data
/// (plan 14.10).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenLibrary});

  /// Switches the shell to the Library tab.
  final VoidCallback onOpenLibrary;

  void _startTranslating(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Live translation arrives in the next build. Until then, '
            'explore the signs in the library.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final todaysSign = SignCatalogue.signOfTheDay(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const _BrandTitle(),
        actions: [
          IconButton(
            tooltip: 'How to sign clearly',
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: () => HelpScreen.open(context),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
        children: [
          HomeHeader(onStart: () => _startTranslating(context)),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.section,
              AppSpacing.screen,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader(title: 'Sign of the day'),
                SignOfTheDayCard(
                  sign: todaysSign,
                  onTap: () => SignDetailScreen.open(context, todaysSign),
                ),
                const SizedBox(height: AppSpacing.section),
                SectionHeader(
                  title: 'Signs you can use',
                  actionLabel: 'See all',
                  onAction: onOpenLibrary,
                ),
                SignsPreview(
                  onSignTap: (sign) => SignDetailScreen.open(context, sign),
                ),
                const SizedBox(height: AppSpacing.section),
                const SectionHeader(title: 'Recent translations'),
                const Card(
                  child: EmptyState(
                    compact: true,
                    icon: Icons.history_rounded,
                    title: 'No translations yet',
                    message:
                        'Phrases SignVoice recognises will show up here, '
                        'newest first.',
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                const _PrivacyNote(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// App bar title: the brand mark and the app name.
class _BrandTitle extends StatelessWidget {
  const _BrandTitle();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: BrandMark()),
        SizedBox(width: AppSpacing.md),
        Text('SignVoice'),
      ],
    );
  }
}

/// One-line reminder that nothing leaves the phone.
class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.lock_outline_rounded,
          size: 18,
          color: textTheme.bodySmall?.color,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            'Everything runs on this phone. There is no account, and no video '
            'or audio is uploaded.',
            style: textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
