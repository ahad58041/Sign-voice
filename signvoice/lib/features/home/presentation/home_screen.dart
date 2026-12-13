import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_info.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/app_palette.dart';
import 'package:signvoice/core/theme/sign_tints.dart';
import 'package:signvoice/core/widgets/brand_mark.dart';
import 'package:signvoice/core/widgets/hand_landmarks_illustration.dart';
import 'package:signvoice/features/home/presentation/widgets/home_folders.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/sign_detail_screen.dart';
import 'package:signvoice/features/settings/presentation/help_screen.dart';
import 'package:signvoice/features/translate/presentation/live_translate_screen.dart';

/// Home tab (plan 14.14): the moving hand rising out of a stack of folders,
/// and one main action below it that nothing covers.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenCategory});

  /// Opens the Signs tab on a category.
  final ValueChanged<SignCategory> onOpenCategory;

  /// Above this text scale the folder tabs no longer fit their words, so
  /// the folders become plain buttons under each other.
  static const double _listAboveScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final sign = SignCatalogue.signOfTheDay(DateTime.now());
    void openSign() => SignDetailScreen.open(context, sign);
    final largeText =
        MediaQuery.textScalerOf(context).scale(16) / 16 > _listAboveScale;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: AppSpacing.screen,
        title: const _BrandTitle(),
        actions: const [
          _HelpButton(),
          SizedBox(width: AppSpacing.screen),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: largeText
                ? _LargeTextBody(
                    sign: sign,
                    onSign: openSign,
                    onCategory: onOpenCategory,
                  )
                : _FolderBody(
                    sign: sign,
                    onSign: openSign,
                    onCategory: onOpenCategory,
                  ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screen,
              vertical: AppSpacing.md,
            ),
            child: _StartButton(
              onPressed: () => LiveTranslateScreen.open(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// The hand with the folders over its sleeve. Fills the space there is, and
/// scrolls on phones too short for it.
class _FolderBody extends StatelessWidget {
  const _FolderBody({
    required this.sign,
    required this.onSign,
    required this.onCategory,
  });

  static const double _minHeight = 430;

  final SignEntry sign;
  final VoidCallback onSign;
  final ValueChanged<SignCategory> onCategory;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = math.max(constraints.maxHeight, _minHeight);
        final folders = math.max<double>(236, height * 0.46);
        return SingleChildScrollView(
          child: SizedBox(
            height: height,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: height - folders + HomeFolders.behind + 24,
                  child: const _MovingHand(),
                ),
                const Positioned(
                  left: AppSpacing.screen,
                  top: AppSpacing.sm,
                  child: _Promise(),
                ),
                Positioned(
                  left: AppSpacing.screen,
                  right: AppSpacing.screen,
                  bottom: 0,
                  height: folders,
                  child: HomeFolders(
                    sign: sign,
                    onSign: onSign,
                    onCategory: onCategory,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The same content as plain buttons, for large text.
class _LargeTextBody extends StatelessWidget {
  const _LargeTextBody({
    required this.sign,
    required this.onSign,
    required this.onCategory,
  });

  final SignEntry sign;
  final VoidCallback onSign;
  final ValueChanged<SignCategory> onCategory;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      children: [
        const _Promise(),
        const SizedBox(height: AppSpacing.md),
        _LargeButton(
          title: sign.displayText,
          caption: 'Sign of the day',
          color: scheme.surface,
          onColor: scheme.onSurface,
          onTap: onSign,
        ),
        const SizedBox(height: AppSpacing.md),
        _LargeButton(
          title: SignCategory.greetings.label,
          color: SignTints.indigo.container,
          onColor: SignTints.indigo.onContainer,
          onTap: () => onCategory(SignCategory.greetings),
        ),
        const SizedBox(height: AppSpacing.md),
        _LargeButton(
          title: SignCategory.needs.label,
          color: SignTints.orange.container,
          onColor: SignTints.orange.onContainer,
          onTap: () => onCategory(SignCategory.needs),
        ),
        const SizedBox(height: 220, child: _MovingHand()),
      ],
    );
  }
}

class _LargeButton extends StatelessWidget {
  const _LargeButton({
    required this.title,
    required this.color,
    required this.onColor,
    required this.onTap,
    this.caption,
  });

  final String title;
  final String? caption;
  final Color color;
  final Color onColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final small = caption;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: color,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (small != null)
                    Text(
                      small,
                      style: textTheme.bodyMedium?.copyWith(color: onColor),
                    ),
                  Text(
                    title,
                    style: textTheme.titleLarge?.copyWith(color: onColor),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MovingHand extends StatelessWidget {
  const _MovingHand();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Illustration: a moving hand.',
      child: HandLandmarksIllustration(ring: AppPalette.of(context).ring),
    );
  }
}

/// What the app does, in four words.
class _Promise extends StatelessWidget {
  const _Promise();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        'Sign it.\nHear it.',
        style: Theme.of(context).textTheme.titleLarge,
      ),
    );
  }
}

/// App bar title: the logo and the app name.
class _BrandTitle extends StatelessWidget {
  const _BrandTitle();

  @override
  Widget build(BuildContext context) {
    // Shrinks at very large text so the help button still fits.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ExcludeSemantics(child: BrandMark(size: 46)),
          const SizedBox(width: AppSpacing.sm),
          Text(
            AppInfo.name,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontSize: 26, color: AppPalette.of(context).brand),
          ),
        ],
      ),
    );
  }
}

class _HelpButton extends StatelessWidget {
  const _HelpButton();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Tooltip(
        message: 'How to sign clearly',
        child: TextButton.icon(
          onPressed: () => HelpScreen.open(context),
          style: TextButton.styleFrom(
            backgroundColor: scheme.surface,
            foregroundColor: scheme.onSurface,
            minimumSize: const Size(0, 52),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            shape: const StadiumBorder(),
          ),
          icon: Icon(Icons.question_mark_rounded, color: scheme.onSurface),
          label: const Text('Help'),
        ),
      ),
    );
  }
}

class _StartButton extends StatelessWidget {
  const _StartButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(68),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        textStyle: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontSize: 22),
      ),
      icon: const Icon(Icons.photo_camera_outlined, size: 28),
      label: const Text('Start signing'),
    );
  }
}
