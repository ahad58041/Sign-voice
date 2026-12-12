import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/app_colors.dart';

/// The four colours of the animated Home hand (plan 14.13 step 4).
///
/// [ground] must equal the panel the hand is drawn on: the solid bands are
/// blended from it, so a different panel would show the wrong blend. Lives
/// in `core/theme/` so the theme never imports a widget.
@immutable
class HandIllustrationColors {
  /// Creates a hand colour set.
  const HandIllustrationColors({
    required this.ground,
    required this.bone,
    required this.joint,
    required this.corner,
  });

  /// Lilac bands and white joints on the ink panel (light theme).
  static const HandIllustrationColors onInk = HandIllustrationColors(
    ground: AppColors.inkRaised,
    bone: AppColors.handBoneOnInk,
    joint: AppColors.handJointOnInk,
    corner: AppColors.handCornerOnInk,
  );

  /// Violet bands and ink joints on the bone panel (dark theme).
  static const HandIllustrationColors onBone = HandIllustrationColors(
    ground: AppColors.boneRaised,
    bone: AppColors.handBoneOnBone,
    joint: AppColors.handJointOnBone,
    corner: AppColors.handCornerOnBone,
  );

  /// The panel behind the hand.
  final Color ground;

  /// Finger bands and palm.
  final Color bone;

  /// The 21 landmark dots.
  final Color joint;

  /// The viewfinder corners.
  final Color corner;

  /// Blends two sets, for the theme change animation.
  static HandIllustrationColors lerp(
    HandIllustrationColors a,
    HandIllustrationColors b,
    double t,
  ) {
    return HandIllustrationColors(
      ground: Color.lerp(a.ground, b.ground, t)!,
      bone: Color.lerp(a.bone, b.bone, t)!,
      joint: Color.lerp(a.joint, b.joint, t)!,
      corner: Color.lerp(a.corner, b.corner, t)!,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is HandIllustrationColors &&
        other.ground == ground &&
        other.bone == bone &&
        other.joint == joint &&
        other.corner == corner;
  }

  @override
  int get hashCode => Object.hash(ground, bone, joint, corner);
}
