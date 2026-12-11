import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/features/recognition/domain/hand_topology.dart';

/// A hand as MediaPipe sees it, 21 landmarks joined by the hand connections
/// inside camera viewfinder corners, that keeps moving: it closes into a
/// fist, gives a thumbs up, points, makes a V, "I love you" and OK, and
/// turns slowly in 3D the whole time.
///
/// It explains the idea of the app (the camera tracks points on the hand)
/// without stock photos. Decorative, so it is hidden from screen readers;
/// the surrounding text carries the meaning. With reduced motion it shows
/// the open hand, still.
class HandLandmarksIllustration extends StatefulWidget {
  const HandLandmarksIllustration({super.key});

  /// One run through all the hand shapes.
  static const Duration cycle = Duration(milliseconds: 12000);

  /// The 21 landmarks at [t] (0 to 1 through [cycle]) in hand space: x to
  /// the viewer's right, y up, z towards the viewer, wrist at the origin,
  /// before the slow turn is applied.
  @visibleForTesting
  static List<HandPoint> landmarksAt(double t) => _HandModel.landmarks(t);

  @override
  State<HandLandmarksIllustration> createState() =>
      _HandLandmarksIllustrationState();
}

/// A landmark in hand space.
typedef HandPoint = ({double x, double y, double z});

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
        child: CustomPaint(painter: _HandPainter(_clock), size: Size.infinite),
      ),
    );
  }
}

/// Finger flexion at the three joints (radians, base to tip) and the thumb
/// as three segment directions.
class _Shape {
  const _Shape(
    this.fingers,
    this.thumb, {
    this.spread = 1,
    this.turn = 0,
    this.thumbReach = 1,
  });

  /// Index, middle, ring, little: (base, middle, end) joint bends.
  final List<(double, double, double)> fingers;
  final List<HandPoint> thumb;

  /// Scales the fan of the fingers (a V spreads them wider).
  final double spread;

  /// Turn of the whole hand about the forearm (radians): a thumbs up is
  /// shown side-on, as people make it.
  final double turn;

  /// Scales the thumb bones: in a thumbs up the thumb stands clear of the
  /// fist instead of resting on it.
  final double thumbReach;
}

abstract final class _HandModel {
  static const _straight = (0.0, 0.0, 0.0);
  static const _curled = (1.55, 1.75, 1.0);
  static const List<HandPoint> _thumbOpen = [
    (x: -0.62, y: 0.78, z: 0.1),
    (x: -0.5, y: 0.86, z: 0.05),
    (x: -0.45, y: 0.89, z: 0.0),
  ];
  static const List<HandPoint> _thumbAcross = [
    (x: 0.25, y: 0.75, z: 0.6),
    (x: 0.9, y: 0.25, z: 0.45),
    (x: 1.0, y: -0.25, z: 0.2),
  ];
  static const List<HandPoint> _thumbUp = [
    (x: -0.3, y: 0.95, z: 0.1),
    (x: -0.1, y: 1.0, z: 0.05),
    (x: 0.0, y: 1.0, z: 0.0),
  ];
  static const List<HandPoint> _thumbToIndex = [
    (x: 0.0, y: 0.8, z: 0.6),
    (x: 0.3, y: 0.85, z: 0.5),
    (x: 0.45, y: 0.8, z: 0.4),
  ];

  static const _open = _Shape([
    _straight,
    _straight,
    _straight,
    _straight,
  ], _thumbOpen);

  /// Open, fist, thumbs up, open, point, V, "I love you", OK.
  static const List<_Shape> _sequence = [
    _open,
    _Shape([_curled, _curled, _curled, _curled], _thumbAcross, turn: -0.5),
    _Shape(
      [_curled, _curled, _curled, _curled],
      _thumbUp,
      turn: -0.95,
      thumbReach: 1.6,
    ),
    _open,
    _Shape([_straight, _curled, _curled, _curled], _thumbAcross),
    _Shape([_straight, _straight, _curled, _curled], _thumbAcross, spread: 2),
    _Shape([_straight, _curled, _curled, _straight], _thumbOpen),
    _Shape([(0.75, 1.0, 0.7), _straight, _straight, _straight], _thumbToIndex),
  ];

  // Knuckle positions and bone lengths of a right hand, palm to the camera,
  // in hand space (wrist at the origin, about 0.8 from wrist to fingertip).
  static const List<HandPoint> _knuckles = [
    (x: -0.11, y: 0.36, z: 0),
    (x: 0.0, y: 0.38, z: 0),
    (x: 0.09, y: 0.36, z: 0),
    (x: 0.18, y: 0.31, z: 0),
  ];
  static const List<(double, double, double)> _bones = [
    (0.15, 0.10, 0.10),
    (0.17, 0.12, 0.11),
    (0.15, 0.10, 0.09),
    (0.11, 0.08, 0.08),
  ];

  /// Fan angle of each finger from straight up, towards the little finger.
  static const List<double> _fan = [-0.08, 0.0, 0.08, 0.2];
  static const HandPoint _thumbBase = (x: -0.15, y: 0.1, z: 0.02);
  static const List<double> _thumbBones = [0.13, 0.11, 0.09];

  /// Seconds-free timing: each shape holds, then eases into the next.
  static const double _hold = 0.55;

  static List<HandPoint> landmarks(double t) {
    final n = _sequence.length;
    final position = (t % 1) * n;
    final index = position.floor() % n;
    final within = position - position.floor();
    final blend = within < _hold
        ? 0.0
        : Curves.easeInOutCubic.transform((within - _hold) / (1 - _hold));
    return _pose(_sequence[index], _sequence[(index + 1) % n], blend);
  }

  static List<HandPoint> _pose(_Shape a, _Shape b, double k) {
    double mix(double p, double q) => p + (q - p) * k;
    final points = <HandPoint>[(x: 0, y: 0, z: 0)];

    // Thumb: from its base along three blended directions.
    final reach = mix(a.thumbReach, b.thumbReach);
    var at = _thumbBase;
    points.add(at);
    for (var s = 0; s < 3; s++) {
      final d = _unit((
        x: mix(a.thumb[s].x, b.thumb[s].x),
        y: mix(a.thumb[s].y, b.thumb[s].y),
        z: mix(a.thumb[s].z, b.thumb[s].z),
      ));
      at = (
        x: at.x + d.x * _thumbBones[s] * reach,
        y: at.y + d.y * _thumbBones[s] * reach,
        z: at.z + d.z * _thumbBones[s] * reach,
      );
      points.add(at);
    }

    // Fingers: each joint bends the rest of the finger towards the palm
    // side (+z), so the bends add up along the finger.
    for (var f = 0; f < 4; f++) {
      final fan = _fan[f] * mix(a.spread, b.spread);
      final bends = (
        mix(a.fingers[f].$1, b.fingers[f].$1),
        mix(a.fingers[f].$2, b.fingers[f].$2),
        mix(a.fingers[f].$3, b.fingers[f].$3),
      );
      final lengths = _bones[f];
      var p = _knuckles[f];
      points.add(p);
      var bend = 0.0;
      for (final (angle, length) in [
        (bends.$1, lengths.$1),
        (bends.$2, lengths.$2),
        (bends.$3, lengths.$3),
      ]) {
        bend += angle;
        p = (
          x: p.x + math.sin(fan) * math.cos(bend) * length,
          y: p.y + math.cos(fan) * math.cos(bend) * length,
          z: p.z + math.sin(bend) * length,
        );
        points.add(p);
      }
    }

    // The shape's own turn about the forearm (the y axis).
    final turn = mix(a.turn, b.turn);
    final c = math.cos(turn), s = math.sin(turn);
    return [
      for (final q in points)
        (x: q.x * c + q.z * s, y: q.y, z: -q.x * s + q.z * c),
    ];
  }

  static HandPoint _unit(HandPoint v) {
    final l = math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z);
    return l == 0 ? v : (x: v.x / l, y: v.y / l, z: v.z / l);
  }
}

class _HandPainter extends CustomPainter {
  _HandPainter(this.clock) : super(repaint: clock);

  final Animation<double> clock;

  static const List<(int, int)> _connections = HandTopology.connections;
  static const List<int> _fingertips = HandTopology.fingertips;

  /// Camera distance for the perspective, in hand lengths.
  static const double _eye = 3.2;

  @override
  void paint(Canvas canvas, Size size) {
    _paintCorners(canvas, size);

    final t = clock.value;
    final hand = _HandModel.landmarks(t);

    // The slow turn: side to side, a little nod, and a gentle bob, on
    // periods that do not line up with the shape cycle.
    final turns = 2 * math.pi * t;
    final yaw = 0.55 * math.sin(turns * 2);
    final pitch = 0.18 * math.sin(turns * 3 + 1);
    final cy = math.cos(yaw), sy = math.sin(yaw);
    final cp = math.cos(pitch), sp = math.sin(pitch);
    // Turn about the middle of the hand, not the wrist.
    const pivot = 0.4;
    final turned = [
      for (final p in hand)
        () {
          final x1 = p.x * cy + p.z * sy;
          final z1 = -p.x * sy + p.z * cy;
          final y0 = p.y - pivot;
          final y2 = y0 * cp - z1 * sp;
          final z2 = y0 * sp + z1 * cp;
          return (x: x1, y: y2, z: z2);
        }(),
    ];

    final side = size.shortestSide * 0.82;
    final centre = Offset(
      size.width / 2,
      size.height / 2 + side * 0.03 * math.sin(turns * 4),
    );
    double depthScale(double z) => _eye / (_eye - z);
    Offset place(HandPoint p) {
      final s = depthScale(p.z) * side;
      return centre + Offset(p.x * s, -p.y * s);
    }

    // Draw from the back to the front so near bones cover far ones.
    final bones = [..._connections]
      ..sort((a, b) {
        final za = turned[a.$1].z + turned[a.$2].z;
        final zb = turned[b.$1].z + turned[b.$2].z;
        return za.compareTo(zb);
      });
    for (final (from, to) in bones) {
      final z = (turned[from].z + turned[to].z) / 2;
      final paint = Paint()
        ..color = AppColors.mint.withValues(alpha: _fade(z, 0.85))
        ..strokeWidth = side * 0.014 * depthScale(z)
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(place(turned[from]), place(turned[to]), paint);
    }

    final order = List<int>.generate(turned.length, (i) => i)
      ..sort((a, b) => turned[a].z.compareTo(turned[b].z));
    for (final i in order) {
      final p = turned[i];
      final c = place(p);
      final r = side * 0.018 * depthScale(p.z);
      if (_fingertips.contains(i)) {
        canvas
          ..drawCircle(
            c,
            r * 2.4,
            Paint()..color = AppColors.mint.withValues(alpha: _fade(p.z, 0.22)),
          )
          ..drawCircle(
            c,
            r * 1.25,
            Paint()..color = AppColors.mint.withValues(alpha: _fade(p.z, 1)),
          );
      } else {
        canvas.drawCircle(
          c,
          r,
          Paint()..color = AppColors.cream.withValues(alpha: _fade(p.z, 1)),
        );
      }
    }
  }

  /// Points further from the viewer are drawn a little fainter.
  static double _fade(double z, double alpha) =>
      alpha * (0.62 + 0.38 * ((z + 0.35) / 0.7).clamp(0.0, 1.0));

  void _paintCorners(Canvas canvas, Size size) {
    final inset = size.shortestSide * 0.08;
    final arm = size.shortestSide * 0.12;
    final paint = Paint()
      ..color = AppColors.mintSoft.withValues(alpha: 0.55)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final left = inset;
    final top = inset;
    final right = size.width - inset;
    final bottom = size.height - inset;

    final path = Path()
      ..moveTo(left, top + arm)
      ..lineTo(left, top)
      ..lineTo(left + arm, top)
      ..moveTo(right - arm, top)
      ..lineTo(right, top)
      ..lineTo(right, top + arm)
      ..moveTo(right, bottom - arm)
      ..lineTo(right, bottom)
      ..lineTo(right - arm, bottom)
      ..moveTo(left + arm, bottom)
      ..lineTo(left, bottom)
      ..lineTo(left, bottom - arm);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_HandPainter oldDelegate) => oldDelegate.clock != clock;
}
