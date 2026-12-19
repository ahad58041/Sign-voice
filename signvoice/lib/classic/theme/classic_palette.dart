import 'package:flutter/material.dart';

import 'package:signvoice/classic/theme/classic_colors.dart';
import 'package:signvoice/classic/theme/classic_hand_colors.dart';

/// Colours the Material [ColorScheme] has no role for: the Home hero tile,
/// its hand panel and sample pill, and caption text (plan 14.13).
///
/// Read with `ClassicPalette.of(context)`. The hero is ink on the light theme
/// and bone on the dark theme, so it stands out on both backgrounds.
@immutable
class ClassicPalette extends ThemeExtension<ClassicPalette> {
  /// Creates a palette. Use [light] or [dark].
  const ClassicPalette({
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
  static const ClassicPalette light = ClassicPalette(
    hero: ClassicColors.ink,
    onHero: ClassicColors.onDark,
    onHeroMuted: ClassicColors.onDarkMuted,
    heroPanel: ClassicColors.inkRaised,
    heroAction: ClassicColors.onDark,
    onHeroAction: ClassicColors.ink,
    samplePill: ClassicColors.lightSurface,
    onSamplePill: ClassicColors.lightTextPrimary,
    samplePillIcon: ClassicColors.lilacAccentLight,
    textMuted: ClassicColors.lightTextMuted,
    hand: ClassicHandColors.onInk,
  );

  /// The dark theme's palette.
  static const ClassicPalette dark = ClassicPalette(
    hero: ClassicColors.bone,
    onHero: ClassicColors.ink,
    onHeroMuted: ClassicColors.boneMuted,
    heroPanel: ClassicColors.boneRaised,
    heroAction: ClassicColors.ink,
    onHeroAction: ClassicColors.onDark,
    samplePill: ClassicColors.ink,
    onSamplePill: ClassicColors.onDark,
    samplePillIcon: ClassicColors.lilacAccentDark,
    textMuted: ClassicColors.darkTextMuted,
    hand: ClassicHandColors.onBone,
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
  final ClassicHandColors hand;

  /// The palette of the theme around [context] (light if none is set).
  static ClassicPalette of(BuildContext context) {
    return Theme.of(context).extension<ClassicPalette>() ?? light;
  }

  @override
  ClassicPalette copyWith({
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
    ClassicHandColors? hand,
  }) {
    return ClassicPalette(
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
  ClassicPalette lerp(
    covariant ThemeExtension<ClassicPalette>? other,
    double t,
  ) {
    if (other is! ClassicPalette) return this;
    return ClassicPalette(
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
      hand: ClassicHandColors.lerp(hand, other.hand, t),
    );
  }
}
