import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/hand_colors.dart';
import 'package:signvoice/core/widgets/hand_model.dart';
import 'package:signvoice/core/widgets/printed_hand.dart';

/// A drawn hand with sound rings behind it that keeps moving: it closes into
/// a fist, gives a thumbs up, points, makes a V, "I love you" and OK, and
/// turns slowly in 3D the whole time. Its sleeve runs off the bottom edge.
///
/// It shows the idea of the app (signs becoming sound) without stock photos. Decorative, so it is hidden from screen readers;
/// the surrounding text carries the meaning. With reduced motion it shows
/// the open hand, still.
class HandLandmarksIllustration extends StatefulWidget {
  const HandLandmarksIllustration({
    super.key,
    this.colors = HandIllustrationColors.mid,
    this.ring,
  });

  /// The hand's skin tone.
  final HandIllustrationColors colors;

  /// Colour of the sound rings; none are drawn if null.
  final Color? ring;

  /// One run through all the hand shapes.
  static const Duration cycle = Duration(milliseconds: 12000);

  /// The 21 landmarks at [t] (0 to 1 through [cycle]) in hand space: x to
  /// the viewer's right, y up, z towards the viewer, wrist at the origin,
  /// before the slow turn is applied.
  @visibleForTesting
  static List<HandPoint> landmarksAt(double t) => HandModel.landmarks(t);

  @override
  State<HandLandmarksIllustration> createState() =>
      _HandLandmarksIllustrationState();
}

class _HandLandmarksIllustrationState extends State<HandLandmarksIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: HandLandmarksIllustration.cycle,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _clock.stop();
      _clock.value = 0;
    } else if (!_clock.isAnimating) {
      // Completes only when stopped; nothing to wait for.
      _clock.repeat().ignore();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _HandPainter(_clock, widget.colors, widget.ring),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _HandPainter extends CustomPainter {
  _HandPainter(this.clock, this.colors, this.ring) : super(repaint: clock);

  final Animation<double> clock;
  final HandIllustrationColors colors;
  final Color? ring;

  /// Camera distance for the perspective, in hand lengths.
  static const double _eye = 3.2;

  /// Wrist to fingertip is about 0.8 of this, so the hand and a little of
  /// its sleeve fill the height.
  static const double _handShare = 1.08;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    // The slow turn: side to side, a little nod, and a gentle bob, on
    // periods that do not line up with the shape cycle.
    final turns = 2 * math.pi * t;
    final yaw = 0.4 * math.sin(turns * 2);
    final pitch = 0.12 * math.sin(turns * 3 + 1);
    final cy = math.cos(yaw), sy = math.sin(yaw);
    final cp = math.cos(pitch), sp = math.sin(pitch);

    final side = math.min(size.height * _handShare, size.width * 0.95);
    final wrist = Offset(
      size.width / 2,
      size.height * 0.9 + side * 0.012 * math.sin(turns * 4),
    );
    _paintRings(canvas, size, wrist - Offset(0, side * 0.4));

    final points = [
      for (final p in HandModel.landmarks(t))
        () {
          final x = p.x * cy + p.z * sy;
          final z1 = -p.x * sy + p.z * cy;
          final y = p.y * cp - z1 * sp;
          final z = p.y * sp + z1 * cp;
          final scale = _eye / (_eye - z) * side;
          return (
            x: wrist.dx + x * scale,
            y: wrist.dy - y * scale,
            z: z * side,
          );
        }(),
    ];
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    PrintedHand.paint(
      canvas,
      points,
      colors: colors,
      elbow: Offset(points.first.x + side * 0.02, size.height * 2),
      sleeveLength: size.height,
    );
    canvas.restore();
  }

  void _paintRings(Canvas canvas, Size size, Offset centre) {
    final color = ring;
    if (color == null) return;
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    for (var i = 0; i < 5; i++) {
      canvas.drawCircle(
        centre,
        size.height * (0.36 + i * 0.115),
        Paint()
          ..color = color.withValues(alpha: 1 - i * 0.16)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9 - i * 1.3,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HandPainter oldDelegate) =>
      oldDelegate.clock != clock ||
      oldDelegate.colors != colors ||
      oldDelegate.ring != ring;
}
