import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/app_colors.dart';

/// The colours of a drawn hand: skin, its shading, the line round it and
/// the sleeve (plan 14.14). The same in the light and the dark theme.
@immutable
class HandIllustrationColors {
  /// Creates a hand colour set.
  const HandIllustrationColors({required this.skin, required this.shade});

  static const HandIllustrationColors mid = HandIllustrationColors(
    skin: AppColors.skinMid,
    shade: AppColors.skinMidShade,
  );
  static const HandIllustrationColors deep = HandIllustrationColors(
    skin: AppColors.skinDeep,
    shade: AppColors.skinDeepShade,
  );
  static const HandIllustrationColors light = HandIllustrationColors(
    skin: AppColors.skinLight,
    shade: AppColors.skinLightShade,
  );

  /// The skin tones used in turn across the signs.
  static const List<HandIllustrationColors> tones = [mid, deep, light];

  final Color skin;

  /// Hatching and the creases of the palm and joints.
  final Color shade;

  @override
  bool operator ==(Object other) =>
      other is HandIllustrationColors &&
      other.skin == skin &&
      other.shade == shade;

  @override
  int get hashCode => Object.hash(skin, shade);
}
