import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/core/theme/hand_colors.dart';

/// Colours the Material [ColorScheme] has no role for: the Home hero tile,
/// its hand panel and sample pill, and caption text (plan 14.13).
///
/// Read with `AppPalette.of(context)`. The hero is ink on the light theme
/// and bone on the dark theme, so it stands out on both backgrounds.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  /// Creates a palette. Use [light] or [dark].
  const AppPalette({
    required this.hero,
    required this.onHero,
    required this.onHeroMuted,
    required this.heroPanel,
    required this.heroAction,
    required this.onHeroAction,
    required this.samplePill,
    required this.onSamplePill,
    required this.samplePillIcon,
    required this.textMuted,
    required this.hand,
  });

  /// The light theme's palette.
  static const AppPalette light = AppPalette(
    hero: AppColors.ink,
    onHero: AppColors.onDark,
    onHeroMuted: AppColors.onDarkMuted,
    heroPanel: AppColors.inkRaised,
    heroAction: AppColors.onDark,
    onHeroAction: AppColors.ink,
    samplePill: AppColors.lightSurface,
    onSamplePill: AppColors.lightTextPrimary,
    samplePillIcon: AppColors.lilacAccentLight,
    textMuted: AppColors.lightTextMuted,
    hand: HandIllustrationColors.onInk,
  );

  /// The dark theme's palette.
  static const AppPalette dark = AppPalette(
    hero: AppColors.bone,
    onHero: AppColors.ink,
    onHeroMuted: AppColors.boneMuted,
    heroPanel: AppColors.boneRaised,
    heroAction: AppColors.ink,
    onHeroAction: AppColors.onDark,
    samplePill: AppColors.ink,
    onSamplePill: AppColors.onDark,
    samplePillIcon: AppColors.lilacAccentDark,
    textMuted: AppColors.darkTextMuted,
    hand: HandIllustrationColors.onBone,
  );

  /// The hero tile on Home.
  final Color hero;

  /// Headings on the hero.
  final Color onHero;

  /// Secondary text on the hero.
  final Color onHeroMuted;

  /// The panel behind the hand; equals [hand]'s ground.
  final Color heroPanel;

  /// The start button on the hero.
  final Color heroAction;

  /// The start button's label.
  final Color onHeroAction;

  /// The "Hello" sample pill on the hand panel.
  final Color samplePill;

  /// The sample pill's label.
  final Color onSamplePill;

  /// The sample pill's speaker icon.
  final Color samplePillIcon;

  /// Captions, dates and eyebrows on the background or a surface.
  final Color textMuted;

  /// The animated hand's colours.
  final HandIllustrationColors hand;

  /// The palette of the theme around [context] (light if none is set).
  static AppPalette of(BuildContext context) {
    return Theme.of(context).extension<AppPalette>() ?? light;
  }

  @override
  AppPalette copyWith({
    Color? hero,
    Color? onHero,
    Color? onHeroMuted,
    Color? heroPanel,
    Color? heroAction,
    Color? onHeroAction,
    Color? samplePill,
    Color? onSamplePill,
    Color? samplePillIcon,
    Color? textMuted,
    HandIllustrationColors? hand,
  }) {
    return AppPalette(
      hero: hero ?? this.hero,
      onHero: onHero ?? this.onHero,
      onHeroMuted: onHeroMuted ?? this.onHeroMuted,
      heroPanel: heroPanel ?? this.heroPanel,
      heroAction: heroAction ?? this.heroAction,
      onHeroAction: onHeroAction ?? this.onHeroAction,
      samplePill: samplePill ?? this.samplePill,
      onSamplePill: onSamplePill ?? this.onSamplePill,
      samplePillIcon: samplePillIcon ?? this.samplePillIcon,
      textMuted: textMuted ?? this.textMuted,
      hand: hand ?? this.hand,
    );
  }

  @override
  AppPalette lerp(covariant ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      hero: Color.lerp(hero, other.hero, t)!,
      onHero: Color.lerp(onHero, other.onHero, t)!,
      onHeroMuted: Color.lerp(onHeroMuted, other.onHeroMuted, t)!,
      heroPanel: Color.lerp(heroPanel, other.heroPanel, t)!,
      heroAction: Color.lerp(heroAction, other.heroAction, t)!,
      onHeroAction: Color.lerp(onHeroAction, other.onHeroAction, t)!,
      samplePill: Color.lerp(samplePill, other.samplePill, t)!,
      onSamplePill: Color.lerp(onSamplePill, other.onSamplePill, t)!,
      samplePillIcon: Color.lerp(samplePillIcon, other.samplePillIcon, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      hand: HandIllustrationColors.lerp(hand, other.hand, t),
    );
  }
}
