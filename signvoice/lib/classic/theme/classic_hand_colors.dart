import 'package:flutter/material.dart';

import 'package:signvoice/classic/theme/classic_colors.dart';

/// The four colours of the animated Home hand (plan 14.13 step 4).
///
/// [ground] must equal the panel the hand is drawn on: the solid bands are
/// blended from it, so a different panel would show the wrong blend. Lives
/// in `core/theme/` so the theme never imports a widget.
@immutable
class ClassicHandColors {
  /// Creates a hand colour set.
  const ClassicHandColors({
    required this.ground,
    required this.bone,
    required this.joint,
    required this.corner,
  });

  /// Lilac bands and white joints on the ink panel (light theme).
  static const ClassicHandColors onInk = ClassicHandColors(
    ground: ClassicColors.inkRaised,
    bone: ClassicColors.handBoneOnInk,
    joint: ClassicColors.handJointOnInk,
    corner: ClassicColors.handCornerOnInk,
  );

  /// Violet bands and ink joints on the bone panel (dark theme).
  static const ClassicHandColors onBone = ClassicHandColors(
    ground: ClassicColors.boneRaised,
    bone: ClassicColors.handBoneOnBone,
    joint: ClassicColors.handJointOnBone,
    corner: ClassicColors.handCornerOnBone,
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
  static ClassicHandColors lerp(
    ClassicHandColors a,
    ClassicHandColors b,
    double t,
  ) {
    return ClassicHandColors(
      ground: Color.lerp(a.ground, b.ground, t)!,
      bone: Color.lerp(a.bone, b.bone, t)!,
      joint: Color.lerp(a.joint, b.joint, t)!,
      corner: Color.lerp(a.corner, b.corner, t)!,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ClassicHandColors &&
        other.ground == ground &&
        other.bone == bone &&
        other.joint == joint &&
        other.corner == corner;
  }

  @override
  int get hashCode => Object.hash(ground, bone, joint, corner);
}
