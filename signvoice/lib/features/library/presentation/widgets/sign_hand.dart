import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/hand_colors.dart';
import 'package:signvoice/core/widgets/printed_hand.dart';
import 'package:signvoice/features/library/data/sign_demo_assets.dart';
import 'package:signvoice/features/library/domain/sign_demo.dart';

/// The hand of one sign, drawn from the sign's recording (plan 14.14), with
/// its sleeve running towards the elbow. Clip it: the sleeve leaves the box.
///
/// Decorative: the sign's name is always next to it. Empty while the
/// recordings load, or if they cannot be read.
class SignHand extends StatelessWidget {
  const SignHand({
    super.key,
    required this.signId,
    this.colors = HandIllustrationColors.mid,
  });

  final String signId;
  final HandIllustrationColors colors;

  /// The frame of each recording that shows the handshape most clearly,
  /// picked by eye. Other signs use [SignDemo.keyFrameIndex].
  static const Map<String, int> _clearest = {
    'hello': 12,
    'thank_you': 4,
    'please': 13,
    'yes': 10,
    'no': 8,
    'water': 5,
    'bye': 4,
    'sick': 8,
  };

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: FutureBuilder<SignDemoSet>(
        future: SignDemoAssets.load(DefaultAssetBundle.of(context)),
        builder: (context, snapshot) {
          final demo = snapshot.data?[signId];
          if (demo == null) return const SizedBox.expand();
          final index = (_clearest[signId] ?? demo.keyFrameIndex).clamp(
            0,
            demo.frames.length - 1,
          );
          return RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: _SignHandPainter(demo.frames[index], colors),
            ),
          );
        },
      ),
    );
  }
}

class _SignHandPainter extends CustomPainter {
  const _SignHandPainter(this.frame, this.colors);

  final SignDemoFrame frame;
  final HandIllustrationColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final right = frame.right;
    final hand = right ?? frame.left;
    if (hand == null) return;
    final elbow =
        frame.pose[right != null ? DemoPose.rightElbow : DemoPose.leftElbow];

    // The hand fills the box whatever its shape. Only the sleeve may leave
    // it, towards the elbow; the folder or tile around it cuts it off.
    var box = Rect.fromPoints(_flat(hand.first), _flat(hand.first));
    for (final p in hand) {
      box = box.expandToInclude(Rect.fromPoints(_flat(p), _flat(p)));
    }
    final palm = (_flat(hand[9]) - _flat(hand[0])).distance;
    final scale = [
      size.width * 0.78 / box.width,
      size.height * 0.68 / box.height,
      // A closed fist would otherwise be drawn far larger than open hands.
      if (palm > 0) size.shortestSide * 0.36 / palm,
    ].reduce(math.min);
    final centre = Offset(size.width * 0.5, size.height * 0.46);
    Offset place(Offset p) => centre + (p - box.center) * scale;
    PrintedHand.paint(
      canvas,
      [
        for (final p in hand)
          (x: place(_flat(p)).dx, y: place(_flat(p)).dy, z: p.z * scale),
      ],
      colors: colors,
      elbow: place(_flat(elbow)),
      sleeveLength: size.longestSide * 2,
    );
  }

  static Offset _flat(DemoPoint p) => Offset(p.x, p.y);

  @override
  bool shouldRepaint(_SignHandPainter oldDelegate) =>
      oldDelegate.frame != frame || oldDelegate.colors != colors;
}
