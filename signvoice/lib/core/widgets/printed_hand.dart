import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/core/theme/hand_colors.dart';

/// A landmark of a hand: x and y on the plane, z towards the viewer.
typedef HandPoint = ({double x, double y, double z});

/// Draws a hand from its 21 MediaPipe landmarks as an inked illustration:
/// tapered fingers, palm creases, hatched shading and a striped sleeve
/// (plan 14.14).
///
/// One drawing for the moving Home hand and for every sign, so a sign's
/// picture is always the recorded handshape and never invented.
abstract final class PrintedHand {
  static const List<List<int>> _fingers = [
    [1, 2, 3, 4],
    [5, 6, 7, 8],
    [9, 10, 11, 12],
    [13, 14, 15, 16],
    [17, 18, 19, 20],
  ];

  /// Finger widths from base to tip, as a share of the usual finger width.
  static const List<double> _thumbTaper = [1.25, 1.18, 1.08, 0.86];
  static const List<double> _fingerTaper = [1.1, 1.0, 0.94, 0.8];
  static const List<double> _littleTaper = [0.95, 0.88, 0.82, 0.7];

  /// Paints [hand] (21 points in pixels, y down) on [canvas]. The sleeve
  /// runs from the wrist towards [elbow] for [sleeveLength] pixels.
  static void paint(
    Canvas canvas,
    List<HandPoint> hand, {
    required HandIllustrationColors colors,
    required Offset elbow,
    required double sleeveLength,
  }) {
    assert(hand.length == 21, 'A hand has 21 landmarks.');
    _Drawing(canvas, hand, colors).draw(elbow, sleeveLength);
  }
}

class _Drawing {
  _Drawing(this.canvas, this.hand, this.colors)
    : palmWidth = math.max(
        _distance(hand[5], hand[17]),
        _distance(hand[0], hand[9]) * 0.62,
      );

  final Canvas canvas;
  final List<HandPoint> hand;
  final HandIllustrationColors colors;

  /// Every size in the drawing is a share of this.
  final double palmWidth;

  late final double fingerWidth = palmWidth * 0.31;
  late final double line = math.max(palmWidth * 0.03, 1);
  late final Offset wrist = _at(0);

  /// Unit vector from the wrist to the middle of the knuckles.
  late final Offset up = _unit((_at(9) + _at(13)) / 2 - wrist);

  /// Unit vector across the palm, towards the little finger.
  late final Offset across = () {
    final side = Offset(-up.dy, up.dx);
    final little = _at(17) - wrist;
    return little.dx * side.dx + little.dy * side.dy > 0 ? side : -side;
  }();

  static double _distance(HandPoint a, HandPoint b) {
    final dx = a.x - b.x, dy = a.y - b.y, dz = a.z - b.z;
    return math.sqrt(dx * dx + dy * dy + dz * dz);
  }

  static Offset _unit(Offset v) =>
      v.distance == 0 ? const Offset(0, -1) : v / v.distance;

  Offset _at(int i) => Offset(hand[i].x, hand[i].y);

  /// A point on the palm: [a] palm widths up from the wrist, [b] across.
  Offset _onPalm(double a, double b) =>
      wrist + up * (a * palmWidth) + across * (b * palmWidth);

  Paint _fill(Color color) => Paint()..color = color;

  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void draw(Offset elbow, double sleeveLength) {
    _sleeve(elbow, sleeveLength);

    final palm = _palmPath();
    final palmZ = (hand[0].z + hand[5].z + hand[17].z) / 3;
    double depth(List<int> f) =>
        f.fold<double>(0, (sum, i) => sum + hand[i].z) / 4;
    final byDepth = [...PrintedHand._fingers]
      ..sort((a, b) => depth(a).compareTo(depth(b)));

    // Open fingers join the palm, so the palm is drawn over their roots;
    // curled fingers and a thumb laid across it are drawn over the palm.
    final middle = wrist + up * (palmWidth * 0.6);
    bool overPalm(List<int> f) {
      if (f.first == 1) {
        return (_at(4) - middle).distance < palmWidth * 0.62 &&
            hand[4].z >= palmZ - palmWidth * 0.1;
      }
      return depth(f) >= palmZ - palmWidth * 0.18 &&
          (_at(f.last) - wrist).distance < (_at(f[1]) - wrist).distance * 1.02;
    }

    canvas
      ..drawPath(palm, _fill(AppColors.handLine))
      ..drawPath(
        palm,
        _stroke(AppColors.handLine, fingerWidth * 0.75 + line * 2),
      );
    byDepth.where((f) => !overPalm(f)).forEach(_finger);
    canvas
      ..drawPath(palm, _fill(colors.skin))
      ..drawPath(palm, _stroke(colors.skin, fingerWidth * 0.75));
    _palmDetail(palm);
    byDepth.where((f) => overPalm(f) && f.first != 1).forEach(_finger);
    byDepth.where((f) => overPalm(f) && f.first == 1).forEach(_finger);
  }

  Path _palmPath() {
    final low = wrist - up * (palmWidth * 0.06);
    return Path()..addPolygon([
      low - across * (palmWidth * 0.36),
      for (final i in const [1, 2, 5, 9, 13, 17]) _at(i),
      low + across * (palmWidth * 0.36),
    ], true);
  }

  void _palmDetail(Path palm) {
    final shaded = Path()
      ..moveTo(_onPalm(-0.2, 0.16).dx, _onPalm(-0.2, 0.16).dy)
      ..quadraticBezierTo(
        _onPalm(0.55, 0.34).dx,
        _onPalm(0.55, 0.34).dy,
        _onPalm(1.25, 0.28).dx,
        _onPalm(1.25, 0.28).dy,
      )
      ..lineTo(_onPalm(1.2, 0.9).dx, _onPalm(1.2, 0.9).dy)
      ..lineTo(_onPalm(-0.3, 0.9).dx, _onPalm(-0.3, 0.9).dy)
      ..close();
    canvas
      ..save()
      ..clipPath(palm);
    _hatch(shaded);
    for (final (from, control, to) in [
      (_onPalm(0.98, -0.42), _onPalm(0.8, 0), _onPalm(0.12, -0.1)),
      (_onPalm(0.93, -0.4), _onPalm(0.72, 0.1), _onPalm(0.52, 0.44)),
      (_onPalm(1.04, 0.5), _onPalm(0.98, 0.1), _onPalm(1.16, -0.12)),
    ]) {
      _curve(from, control, to, _stroke(colors.shade, line * 1.1));
    }
    canvas.restore();
  }

  void _curve(Offset from, Offset control, Offset to, Paint paint) {
    canvas.drawPath(
      Path()
        ..moveTo(from.dx, from.dy)
        ..quadraticBezierTo(control.dx, control.dy, to.dx, to.dy),
      paint,
    );
  }

  double _widthAt(List<int> finger, int joint) =>
      fingerWidth *
      switch (finger.first) {
        1 => PrintedHand._thumbTaper,
        17 => PrintedHand._littleTaper,
        _ => PrintedHand._fingerTaper,
      }[joint];

  /// The finger as one shape, [grow] pixels wider on each side: a circle at
  /// every joint and a tapered piece between them, so a bent joint stays
  /// round. All parts turn the same way, so they add up instead of cutting
  /// holes in each other.
  Path _outline(List<int> finger, double grow) {
    double radius(int j) => math.max(_widthAt(finger, j) / 2 + grow, 0.1);
    final path = Path();
    for (var j = 0; j < finger.length; j++) {
      final to = _at(finger[j]);
      path.addOval(Rect.fromCircle(center: to, radius: radius(j)));
      if (j == 0) continue;
      final from = _at(finger[j - 1]);
      if ((to - from).distance < 0.01) continue;
      final along = _unit(to - from);
      final side = Offset(-along.dy, along.dx);
      path.addPolygon([
        from - side * radius(j - 1),
        to - side * radius(j),
        to + side * radius(j),
        from + side * radius(j - 1),
      ], true);
    }
    return path;
  }

  void _finger(List<int> finger) {
    final shape = _outline(finger, 0);
    canvas
      ..drawPath(_outline(finger, line), _fill(AppColors.handLine))
      ..drawPath(shape, _fill(colors.skin))
      ..save()
      ..clipPath(shape);
    _hatch(shape.shift(Offset(fingerWidth * 0.46, fingerWidth * 0.16)));

    // Two creases at each joint.
    for (final j in const [1, 2]) {
      final bend = _at(finger[j + 1]) - _at(finger[j - 1]);
      if (bend.distance < fingerWidth * 0.5) continue;
      final along = _unit(bend);
      final side = Offset(-along.dy, along.dx) * (_widthAt(finger, j) * 0.36);
      for (final shift in const [0.0, 0.16]) {
        final middle = _at(finger[j]) + along * (fingerWidth * shift);
        _curve(
          middle + side,
          middle - along * (fingerWidth * 0.16),
          middle - side * 0.6,
          _stroke(colors.shade, line * 0.8),
        );
      }
    }

    // A thin shine near the tip.
    final from = _at(finger[2]), to = _at(finger[3]);
    canvas
      ..drawLine(
        Offset.lerp(from, to, 0.35)! - Offset(fingerWidth * 0.19, 0),
        to - Offset(fingerWidth * 0.17, fingerWidth * 0.06),
        _stroke(
          AppColors.handShine.withValues(alpha: 0.55),
          fingerWidth * 0.11,
        ),
      )
      ..restore();
  }

  /// Short slanted strokes inside [area]. They are laid out from the wrist,
  /// so they move with the hand instead of sliding over it.
  void _hatch(Path area) {
    final gap = palmWidth * 0.075;
    final dash = gap * 6, step = gap * 7;
    final angle = math.atan2(up.dy, up.dx) + 52 * math.pi / 180;
    final u = Offset(math.cos(angle), math.sin(angle));
    final v = Offset(-u.dy, u.dx);
    final box = area.getBounds();
    if (box.isEmpty || gap <= 0) return;
    var minU = double.infinity, maxU = -minU, minV = minU, maxV = maxU;
    for (final corner in [
      box.topLeft,
      box.topRight,
      box.bottomLeft,
      box.bottomRight,
    ]) {
      final d = corner - wrist;
      final du = d.dx * u.dx + d.dy * u.dy, dv = d.dx * v.dx + d.dy * v.dy;
      minU = math.min(minU, du);
      maxU = math.max(maxU, du);
      minV = math.min(minV, dv);
      maxV = math.max(maxV, dv);
    }
    final strokes = Path();
    for (var i = (minU / gap).floor(); i * gap <= maxU; i++) {
      for (var j = (minV / step).floor(); j * step <= maxV; j++) {
        final from = wrist + u * (i * gap) + v * (j * step);
        final to = from + v * dash;
        strokes
          ..moveTo(from.dx, from.dy)
          ..lineTo(to.dx, to.dy);
      }
    }
    canvas
      ..save()
      ..clipPath(area)
      ..drawPath(strokes, _stroke(colors.shade, math.max(gap * 0.32, 0.6)))
      ..restore();
  }

  void _sleeve(Offset elbow, double length) {
    final along = _unit(elbow - wrist);
    final side = Offset(-along.dy, along.dx);
    Offset at(double t, double k) => wrist + along * t + side * k;
    final edge = _stroke(AppColors.handLine, line * 2);

    final r = palmWidth * 0.4;
    final skin = Path()
      ..addPolygon([
        at(-palmWidth * 0.1, -r),
        at(palmWidth * 0.75, -r),
        at(palmWidth * 0.75, r),
        at(-palmWidth * 0.1, r),
      ], true);
    final w = palmWidth * 0.62;
    final cuff = at(palmWidth * 0.42, 0);
    final cloth = Path()
      ..moveTo(at(palmWidth * 0.5, -w).dx, at(palmWidth * 0.5, -w).dy)
      ..quadraticBezierTo(
        cuff.dx,
        cuff.dy,
        at(palmWidth * 0.5, w).dx,
        at(palmWidth * 0.5, w).dy,
      )
      ..lineTo(at(length, w * 1.25).dx, at(length, w * 1.25).dy)
      ..lineTo(at(length, -w * 1.25).dx, at(length, -w * 1.25).dy)
      ..close();
    canvas
      ..drawPath(skin, _fill(colors.skin))
      ..drawPath(skin, edge)
      ..drawPath(cloth, _fill(AppColors.sleeve))
      ..drawPath(cloth, edge);
    final stripe = _stroke(AppColors.sleeveStripe, palmWidth * 0.06);
    for (var t = palmWidth * 0.78; t < length; t += palmWidth * 0.34) {
      _curve(
        at(t, -w * 0.98),
        at(t - palmWidth * 0.08, 0),
        at(t, w * 0.98),
        stripe,
      );
    }
  }
}
