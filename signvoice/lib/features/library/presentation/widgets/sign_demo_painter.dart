import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/features/library/domain/sign_demo.dart';
import 'package:signvoice/features/recognition/domain/hand_topology.dart';

/// Draws one [SignDemoFrame] on the ink panel: a soft body outline, arms and
/// both hands, plus an optional fading trail of the index fingertip.
class SignDemoPainter extends CustomPainter {
  SignDemoPainter({
    required this.frame,
    this.trail = const [],
    this.detailed = true,
    this.view = fullView,
  });

  final SignDemoFrame frame;

  /// Earlier index fingertip positions of the moving hand, oldest first.
  final List<DemoPoint> trail;

  /// False for small thumbnails: thicker lines, no joints.
  final bool detailed;

  /// The part of the signer's space that is shown, in shoulder widths.
  final Rect view;

  /// Head to waist and both elbows: the bounds of all eight clips from
  /// make_sign_demos.py, plus a margin.
  static const Rect fullView = Rect.fromLTRB(-1.45, -1.35, 1.45, 1.75);

  /// Closer view for thumbnails: face, chest and hands.
  static const Rect closeView = Rect.fromLTRB(-1.2, -1.15, 1.2, 1.25);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final scale = math.min(size.width / view.width, size.height / view.height);
    final origin =
        size.center(Offset.zero) -
        Offset(view.center.dx, view.center.dy) * scale;
    Offset at(DemoPoint p) => origin + Offset(p.x, p.y) * scale;

    final pose = frame.pose;
    _paintBody(canvas, pose, at, scale);
    _paintTrail(canvas, at, scale);

    final armPaint = Paint()
      ..color = AppColors.mintSoft.withValues(alpha: 0.55)
      ..strokeWidth = scale * (detailed ? 0.11 : 0.16)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final (shoulder, elbow, wrist, hand) in [
      (
        DemoPose.rightShoulder,
        DemoPose.rightElbow,
        DemoPose.rightWrist,
        frame.right,
      ),
      (
        DemoPose.leftShoulder,
        DemoPose.leftElbow,
        DemoPose.leftWrist,
        frame.left,
      ),
    ]) {
      final end = hand == null ? pose[wrist] : hand[0];
      canvas.drawPath(
        Path()
          ..moveTo(at(pose[shoulder]).dx, at(pose[shoulder]).dy)
          ..lineTo(at(pose[elbow]).dx, at(pose[elbow]).dy)
          ..lineTo(at(end).dx, at(end).dy),
        armPaint,
      );
    }

    for (final hand in [frame.left, frame.right]) {
      if (hand != null) _paintHand(canvas, hand, at, scale);
    }
  }

  void _paintBody(
    Canvas canvas,
    List<DemoPoint> pose,
    Offset Function(DemoPoint) at,
    double scale,
  ) {
    final bodyPaint = Paint()
      ..color = AppColors.mintSoft.withValues(alpha: 0.12);
    final ls = pose[DemoPose.leftShoulder];
    final rs = pose[DemoPose.rightShoulder];
    // Torso: shoulders down to the bottom edge, slightly narrowing.
    final torso = Path()
      ..moveTo(at(rs).dx, at(rs).dy)
      ..lineTo(at(ls).dx, at(ls).dy)
      ..lineTo(
        at((x: ls.x - 0.1, y: view.bottom + 0.2)).dx,
        at((x: ls.x - 0.1, y: view.bottom + 0.2)).dy,
      )
      ..lineTo(
        at((x: rs.x + 0.1, y: view.bottom + 0.2)).dx,
        at((x: rs.x + 0.1, y: view.bottom + 0.2)).dy,
      )
      ..close();
    canvas.drawPath(torso, bodyPaint);

    // Head: centred between the eyes and the mouth, sized from eye spacing.
    final le = pose[DemoPose.leftEyeOuter];
    final re = pose[DemoPose.rightEyeOuter];
    final ml = pose[DemoPose.mouthLeft];
    final mr = pose[DemoPose.mouthRight];
    final centre = (
      x: (le.x + re.x + ml.x + mr.x) / 4,
      y: (le.y + re.y + ml.y + mr.y) / 4 - 0.05,
    );
    final eyeSpan = math.sqrt(
      math.pow(le.x - re.x, 2) + math.pow(le.y - re.y, 2),
    );
    final radius = math.max(0.26, eyeSpan * 1.05);
    final neckTop = at((x: centre.x, y: centre.y + radius * 0.8));
    final neckBottom = at((x: (ls.x + rs.x) / 2, y: (ls.y + rs.y) / 2));
    canvas.drawLine(
      neckTop,
      neckBottom,
      Paint()
        ..color = bodyPaint.color
        ..strokeWidth = scale * 0.22,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: at(centre),
        width: radius * 2 * scale,
        height: radius * 2.35 * scale,
      ),
      bodyPaint,
    );
    if (detailed) {
      // Mouth line: many signs are placed relative to the mouth and chin.
      canvas.drawLine(
        at(ml),
        at(mr),
        Paint()
          ..color = AppColors.mintSoft.withValues(alpha: 0.35)
          ..strokeWidth = scale * 0.025
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _paintTrail(Canvas canvas, Offset Function(DemoPoint) at, double scale) {
    for (var i = 0; i < trail.length; i++) {
      final age = (i + 1) / (trail.length + 1);
      canvas.drawCircle(
        at(trail[i]),
        scale * 0.03,
        Paint()..color = AppColors.mint.withValues(alpha: 0.45 * age),
      );
    }
  }

  void _paintHand(
    Canvas canvas,
    List<DemoPoint> hand,
    Offset Function(DemoPoint) at,
    double scale,
  ) {
    final bonePaint = Paint()
      ..color = AppColors.mint
      ..strokeWidth = scale * (detailed ? 0.035 : 0.06)
      ..strokeCap = StrokeCap.round;
    for (final (a, b) in HandTopology.connections) {
      canvas.drawLine(at(hand[a]), at(hand[b]), bonePaint);
    }
    if (!detailed) return;
    final jointPaint = Paint()..color = AppColors.cream;
    for (final point in hand) {
      canvas.drawCircle(at(point), scale * 0.022, jointPaint);
    }
  }

  @override
  bool shouldRepaint(SignDemoPainter old) =>
      old.frame != frame ||
      old.trail != trail ||
      old.detailed != detailed ||
      old.view != view;
}
