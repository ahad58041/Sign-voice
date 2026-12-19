import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/hand_colors.dart';
import 'package:signvoice/core/widgets/hand_model.dart';
import 'package:signvoice/core/widgets/printed_hand.dart';

/// The handshape of one sign, drawn by [PrintedHand] from [HandModel], with
/// its sleeve running towards the elbow. Clip it: the sleeve leaves the box.
///
/// The recorded landmarks are too noisy for a still picture (thumbs come
/// out as stubs, fingers cross), so each sign has its handshape written
/// down here, the way a signing dictionary draws it.
///
/// Decorative: the sign's name is always next to it.
class SignHand extends StatelessWidget {
  const SignHand({
    super.key,
    required this.signId,
    this.colors = HandIllustrationColors.mid,
  });

  final String signId;
  final HandIllustrationColors colors;

  /// Whether [signId] has a drawn handshape.
  static bool hasShape(String signId) => _shapes.containsKey(signId);

  /// The 21 landmarks of [signId]'s handshape as seen in its pictures: wrist
  /// at the origin, y down, z towards the viewer, about 0.8 from wrist to
  /// fingertip. Null for a sign with no drawn handshape.
  static List<HandPoint>? landmarksFor(String signId) {
    final shape = _shapes[signId];
    return shape == null ? null : _turn(shape);
  }

  /// Camera distance for the perspective, in hand lengths (as on Home).
  static const double _eye = 3.2;

  static List<HandPoint> _turn((HandShape, double, double) shape) {
    final (handShape, yaw, pitch) = shape;
    final cy = math.cos(yaw), sy = math.sin(yaw);
    final cp = math.cos(pitch), sp = math.sin(pitch);
    return [
      for (final p in HandModel.pose(handShape, handShape, 0))
        () {
          final x = p.x * cy + p.z * sy;
          final z1 = -p.x * sy + p.z * cy;
          final y = p.y * cp - z1 * sp;
          final z = p.y * sp + z1 * cp;
          final k = _eye / (_eye - z);
          return (x: x * k, y: -y * k, z: z);
        }(),
    ];
  }

  // Thumbs, as three segment directions (see HandModel).
  // Beside the hand and angled a little away from it, so it reads as a
  // thumb even when the picture is small.
  static const List<HandPoint> _thumbAlongside = [
    (x: -0.6, y: 0.8, z: 0.1),
    (x: -0.42, y: 0.9, z: 0.05),
    (x: -0.3, y: 0.95, z: 0.0),
  ];
  static const List<HandPoint> _thumbToLittle = [
    (x: 0.3, y: 0.75, z: 0.6),
    (x: 0.85, y: 0.35, z: 0.45),
    (x: 0.95, y: -0.05, z: 0.3),
  ];

  /// Each sign's handshape and the angle it is seen from: a turn about the
  /// forearm (yaw) and a tilt (pitch), in radians.
  static const Map<String, (HandShape, double, double)> _shapes = {
    // Flat hand, fingers together, thumb alongside: a salute.
    'hello': (
      HandShape(
        [
          HandModel.straight,
          HandModel.straight,
          HandModel.straight,
          HandModel.straight,
        ],
        _thumbAlongside,
        spread: 0.25,
      ),
      0.35,
      0.0,
    ),
    // Flat hand from the chin, palm turning up.
    'thank_you': (
      HandShape(
        [
          HandModel.straight,
          HandModel.straight,
          HandModel.straight,
          HandModel.straight,
        ],
        _thumbAlongside,
        spread: 0.2,
      ),
      -0.2,
      0.95,
    ),
    // Flat hand on the chest, thumb out.
    'please': (
      HandShape(
        [
          HandModel.straight,
          HandModel.straight,
          HandModel.straight,
          HandModel.straight,
        ],
        HandModel.thumbOpen,
        spread: 0.35,
      ),
      0.0,
      0.0,
    ),
    // Open hand, fingers spread, for the wave.
    'bye': (
      HandShape(
        [
          HandModel.straight,
          HandModel.straight,
          HandModel.straight,
          HandModel.straight,
        ],
        HandModel.thumbOpen,
        spread: 1.7,
      ),
      0.0,
      0.0,
    ),
    // S hand: a fist with the thumb across the front.
    'yes': (
      HandShape([
        HandModel.curled,
        HandModel.curled,
        HandModel.curled,
        HandModel.curled,
      ], HandModel.thumbAcross),
      -0.35,
      0.1,
    ),
    // Index and middle together, thumb out, before they snap shut.
    'no': (
      HandShape(
        [
          HandModel.straight,
          HandModel.straight,
          HandModel.curled,
          HandModel.curled,
        ],
        HandModel.thumbOpen,
        spread: 0.3,
      ),
      -0.45,
      0.0,
    ),
    // W: three fingers spread, the thumb holding the little finger down.
    'water': (
      HandShape(
        [
          HandModel.straight,
          HandModel.straight,
          HandModel.straight,
          HandModel.curled,
        ],
        _thumbToLittle,
        spread: 1.6,
      ),
      0.0,
      0.0,
    ),
    // Open hand with the middle finger bent forward, seen from the side so
    // the bend shows.
    'sick': (
      HandShape(
        [
          HandModel.straight,
          (1.45, 0.7, 0.35),
          HandModel.straight,
          HandModel.straight,
        ],
        HandModel.thumbOpen,
        spread: 0.7,
      ),
      -0.6,
      -0.25,
    ),
  };

  /// A turn of the whole picture (radians, clockwise), so signs with the
  /// same flat hand still look different: how the hand is held in each.
  static const Map<String, double> _roll = {
    'hello': 0.4, // tipped out, like a salute
    'thank_you': -0.35, // tipped forward from the chin, palm turning up
    'please': -1.4, // lying across the chest
    'bye': -0.15, // a wave
  };

  @override
  Widget build(BuildContext context) {
    final shape = _shapes[signId];
    if (shape == null) return const SizedBox.expand();
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _SignHandPainter(shape, _roll[signId] ?? 0, colors),
        ),
      ),
    );
  }
}

class _SignHandPainter extends CustomPainter {
  const _SignHandPainter(this.shape, this.roll, this.colors);

  final (HandShape, double, double) shape;
  final double roll;
  final HandIllustrationColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final c = math.cos(roll), r = math.sin(roll);
    final turned = [
      for (final p in SignHand._turn(shape))
        (x: p.x * c - p.y * r, y: p.x * r + p.y * c, z: p.z),
    ];

    // The hand fills the box whatever its shape; only the sleeve leaves it.
    var box = Rect.fromLTWH(turned.first.x, turned.first.y, 0, 0);
    for (final p in turned) {
      box = box.expandToInclude(Rect.fromLTWH(p.x, p.y, 0, 0));
    }
    final scale = [
      size.width * 0.78 / box.width,
      size.height * 0.74 / box.height,
      // A fist would otherwise be drawn far larger than an open hand: keep
      // every palm the size an open hand's palm has.
      size.height * 0.85,
    ].reduce(math.min);
    final centre = Offset(size.width * 0.5, size.height * 0.48);
    Offset place(double x, double y) =>
        centre + (Offset(x, y) - box.center) * scale;

    final points = [
      for (final p in turned)
        (x: place(p.x, p.y).dx, y: place(p.x, p.y).dy, z: p.z * scale),
    ];
    final wrist = Offset(points.first.x, points.first.y);
    // The arm comes from below, away from the fingers.
    final up = Offset(points[9].x, points[9].y) - wrist;
    final away = up.distance == 0 ? const Offset(0, 1) : -up / up.distance;
    final down = Offset(away.dx * 0.7, math.max(away.dy, 0.3) + 0.3);
    PrintedHand.paint(
      canvas,
      points,
      colors: colors,
      elbow: wrist + down * size.longestSide,
      sleeveLength: size.longestSide * 2,
    );
  }

  @override
  bool shouldRepaint(_SignHandPainter oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.roll != roll ||
      oldDelegate.colors != colors;
}
