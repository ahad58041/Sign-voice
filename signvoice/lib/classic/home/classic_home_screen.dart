import 'package:flutter/material.dart';

import 'package:signvoice/classic/home/classic_home_greeting.dart';
import 'package:signvoice/classic/home/classic_home_header.dart';
import 'package:signvoice/classic/home/classic_recent_translations.dart';
import 'package:signvoice/classic/home/classic_sign_of_the_day_card.dart';
import 'package:signvoice/classic/home/classic_signs_preview.dart';
import 'package:signvoice/classic/library/classic_sign_detail_screen.dart';
import 'package:signvoice/classic/theme/classic_palette.dart';
import 'package:signvoice/classic/theme/classic_sign_tints.dart';
import 'package:signvoice/classic/widgets/classic_brand_mark.dart';
import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/services/settings_store.dart';
import 'package:signvoice/core/widgets/section_header.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/settings/presentation/help_screen.dart';
import 'package:signvoice/features/translate/presentation/live_translate_screen.dart';

/// Dashboard tab, as a pastel bento (plan 14.13): greeting, the hero with
/// the animated hand and the main action, today's sign and the app's
/// status, the supported signs and recent translations.
///
/// Every number shown comes from the catalogue or the history repository;
/// nothing is invented (plan 14.10).
class ClassicHomeScreen extends StatelessWidget {
  const ClassicHomeScreen({
    super.key,
    required this.onOpenLibrary,
    required this.onOpenHistory,
  });

  /// Switches the shell to the Library tab.
  final VoidCallback onOpenLibrary;

  /// Switches the shell to the History tab.
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todaysSign = SignCatalogue.signOfTheDay(now);

    return Scaffold(
      appBar: AppBar(
        title: const _BrandTitle(),
        actions: [
          const _ThemeToggle(),
          IconButton(
            tooltip: 'How to sign clearly',
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: () => HelpScreen.open(context),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(
          top: AppSpacing.md,
          bottom: AppSpacing.xxxl,
        ),
        children: [
          _Edge(child: ClassicHomeGreeting(now: now)),
          const SizedBox(height: AppSpacing.xl),
          _Edge(
            child: ClassicHomeHeader(
              onStart: () => LiveTranslateScreen.open(context),
            ),
          ),
          const SizedBox(height: AppSpacing.tileGap),
          _Edge(
            child: _TileRow(
              first: ClassicSignOfTheDayCard(
                sign: todaysSign,
                onTap: () => ClassicSignDetailScreen.open(context, todaysSign),
              ),
              second: _StatusTile(onTap: onOpenLibrary),
            ),
          ),
          const SizedBox(height: AppSpacing.section),
          _Edge(
            child: SectionHeader(
              title: 'Signs you can use',
              actionLabel: 'See all',
              onAction: onOpenLibrary,
            ),
          ),
          ClassicSignsPreview(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            onSignTap: (sign) => ClassicSignDetailScreen.open(context, sign),
          ),
          const SizedBox(height: AppSpacing.section),
          _Edge(
            child: SectionHeader(
              title: 'Recent translations',
              actionLabel: 'See all',
              onAction: onOpenHistory,
            ),
          ),
          const _Edge(child: ClassicRecentTranslations()),
          const SizedBox(height: AppSpacing.xxl),
          const _Edge(child: _PrivacyNote()),
        ],
      ),
    );
  }
}

/// The screen's side padding; the sign row runs to the edges instead.
class _Edge extends StatelessWidget {
  const _Edge({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      child: child,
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
        ExcludeSemantics(child: ClassicBrandMark()),
        SizedBox(width: AppSpacing.md),
        // Shrinks at very large text so the two action buttons still fit.
        Flexible(
          child: Text(
            'SignVoice',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Switches between light and dark. It stores the opposite of what is on
/// screen as an explicit choice; "System" stays available in Settings.
class _ThemeToggle extends StatelessWidget {
  const _ThemeToggle();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return IconButton(
      tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
      icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
      onPressed: () => AppScope.of(context).settings.appearance = isDark
          ? Appearance.light
          : Appearance.dark,
    );
  }
}

/// Two bento tiles side by side at the same height, or stacked full width
/// when the text is large (two narrow tiles at 2x text would overflow).
class _TileRow extends StatelessWidget {
  const _TileRow({required this.first, required this.second});

  static const double _stackAboveScale = 1.3;

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(1) > _stackAboveScale) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          first,
          const SizedBox(height: AppSpacing.tileGap),
          second,
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: first),
          const SizedBox(width: AppSpacing.tileGap),
          Expanded(child: second),
        ],
      ),
    );
  }
}

/// Sky tile with what works right now: the number of signs (from the
/// catalogue) and that it runs offline. Opens the Library.
class _StatusTile extends StatelessWidget {
  const _StatusTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final tint = theme.brightness == Brightness.dark
        ? ClassicSignTints.skyDark
        : ClassicSignTints.skyLight;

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
                        Text(
                          'Ready to use',
                          style: textTheme.labelMedium?.copyWith(
                            color: tint.accent,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${SignCatalogue.length} ASL signs',
                          style: textTheme.titleMedium?.copyWith(
                            color: tint.onContainer,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DecoratedBox(
                      decoration: ShapeDecoration(
                        color: theme.colorScheme.surfaceContainerLowest,
                        shape: const StadiumBorder(),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs + 2,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.wifi_off_rounded,
                              size: 16,
                              color: tint.accent,
                            ),
                            const SizedBox(width: AppSpacing.xs + 2),
                            Flexible(
                              child: Text(
                                'Works offline',
                                style: textTheme.labelMedium?.copyWith(
                                  color: tint.accent,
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
            ),
          ),
        ),
      ),
    );
  }
}

/// One-line reminder that nothing leaves the phone and there is no account.
class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = ClassicPalette.of(context).textMuted;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.lock_outline_rounded, size: 18, color: muted),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            'Runs on this phone. No account, nothing uploaded.',
            style: textTheme.bodySmall?.copyWith(color: muted),
          ),
        ),
      ],
    );
  }
}
