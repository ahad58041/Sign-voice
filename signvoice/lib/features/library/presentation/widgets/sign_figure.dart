import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/core/theme/hand_colors.dart';
import 'package:signvoice/core/widgets/printed_hand.dart';
import 'package:signvoice/features/library/domain/sign_demo.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_hand.dart';

/// A drawn person at one moment of a sign: head, shoulders and the signing
/// hand where the recording has them (plan 14.14), so the picture shows
/// where the sign is made as well as the handshape. The hand stands where
/// the recorded one is, pointing the same way and as large, but its fingers
/// come from the sign's clean handshape ([SignHand.landmarksFor]): the
/// recorded fingers are too noisy to read.
///
/// Decorative: the step's words are always next to it.
class SignFigure extends StatelessWidget {
  const SignFigure({
    super.key,
    required this.frame,
    this.signId,
    this.colors = HandIllustrationColors.mid,
  });

  /// The sign whose handshape is drawn; the recorded fingers if null.
  final String? signId;

  /// The moment of the recording to draw.
  final SignDemoFrame frame;
  final HandIllustrationColors colors;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _SignFigurePainter(frame, colors, signId),
        ),
      ),
    );
  }
}

class _SignFigurePainter extends CustomPainter {
  const _SignFigurePainter(this.frame, this.colors, this.signId);

  final SignDemoFrame frame;
  final HandIllustrationColors colors;
  final String? signId;

  /// The part of the signer that is shown, in hundredths of a shoulder
  /// width from the middle of the shoulders: hair to stomach.
  static const Rect _view = Rect.fromLTRB(-122, -120, 82, 62);
  static const double _unit = 100;

  static final Paint _ink = Paint()..color = AppColors.handLine;

  static Paint _line(double width) => Paint()
    ..color = AppColors.handLine
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.max(
      size.width / _view.width,
      size.height / _view.height,
    );
    final origin =
        size.center(Offset.zero) -
        Offset(_view.center.dx, _view.center.dy) * scale;

    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(origin.dx, origin.dy)
      ..scale(scale);
    _person(canvas);
    canvas.restore();

    final right = frame.right;
    final hand = right ?? frame.left;
    if (hand == null) return;
    final elbow =
        frame.pose[right != null ? DemoPose.rightElbow : DemoPose.leftElbow];
    Offset place(DemoPoint p) => origin + Offset(p.x, p.y) * (_unit * scale);
    final recorded = [
      for (final p in hand)
        (x: place(p).dx, y: place(p).dy, z: p.z * _unit * scale),
    ];
    final points = _cleanHand(recorded) ?? recorded;
    final forearm = (place(elbow) - Offset(points[0].x, points[0].y)).distance;
    // The hand is drawn in pixels, so its lines never get thinner than one.
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    PrintedHand.paint(
      canvas,
      points,
      colors: colors,
      elbow: place(elbow),
      sleeveLength: forearm + 16 * scale,
    );
    canvas.restore();
  }

  /// The sign's clean handshape laid over [recorded]: same wrist, the wrist
  /// to middle knuckle line turned the same way, mirrored if the recorded
  /// thumb is on the other side, and as large as the recorded hand.
  List<HandPoint>? _cleanHand(List<HandPoint> recorded) {
    final id = signId;
    final model = id == null ? null : SignHand.landmarksFor(id);
    if (model == null) return null;
    Offset at(List<HandPoint> h, int i) => Offset(h[i].x, h[i].y);
    double cross(Offset a, Offset b) => a.dx * b.dy - a.dy * b.dx;

    final r0 = at(recorded, 0);
    final rUp = at(recorded, 9) - r0;
    final rAcross = at(recorded, 5) - at(recorded, 17);
    final mUp = at(model, 9) - at(model, 0);
    final mAcross = at(model, 5) - at(model, 17);
    final mirror = cross(rUp, rAcross).sign != cross(mUp, mAcross).sign;

    // As large as the recorded hand: the furthest point from the wrist, so
    // a fist stays fist-sized and a palm seen edge-on does not shrink.
    double reach(List<HandPoint> h) =>
        [for (final p in h) (Offset(p.x, p.y) - at(h, 0)).distance]
            .reduce(math.max);
    final k = reach(recorded) / reach(model);
    final angle =
        rUp.direction - (mirror ? Offset(-mUp.dx, mUp.dy) : mUp).direction;
    final c = math.cos(angle), s = math.sin(angle);
    return [
      for (final p in model)
        () {
          final x = (mirror ? -p.x : p.x) * k;
          final y = p.y * k;
          return (
            x: r0.dx + x * c - y * s,
            y: r0.dy + x * s + y * c,
            z: p.z * k,
          );
        }(),
    ];
  }

  /// Head, neck and shoulders, set by the recorded nose, eyes and mouth.
  void _person(Canvas canvas) {
    Offset at(int i) => Offset(frame.pose[i].x, frame.pose[i].y) * _unit;
    final nose = at(DemoPose.nose);
    final x = nose.dx;
    final mouth = (at(DemoPose.mouthLeft).dy + at(DemoPose.mouthRight).dy) / 2;
    final eyes =
        (at(DemoPose.leftEyeOuter).dy + at(DemoPose.rightEyeOuter).dy) / 2 - 1;
    final chin = mouth + 15;
    final top = eyes - 32;
    final skin = Paint()..color = colors.skin;

    void shape(Path path, Paint fill, double width) => canvas
      ..drawPath(path, fill)
      ..drawPath(path, _line(width));

    shape(
      Path()
        ..moveTo(-92, 170)
        ..cubicTo(-90, 66, -72, 22, -52, 10)
        ..quadraticBezierTo(-28, 2, x - 13, -5)
        ..lineTo(x + 13, -5)
        ..quadraticBezierTo(28, 2, 52, 10)
        ..cubicTo(72, 22, 90, 66, 92, 170)
        ..close(),
      Paint()..color = AppColors.sleeve,
      2.6,
    );
    shape(
      Path()
        ..moveTo(x - 14, chin - 14)
        ..lineTo(x - 15, -4)
        ..quadraticBezierTo(x, 16, x + 15, -4)
        ..lineTo(x + 14, chin - 14)
        ..close(),
      skin,
      2.4,
    );
    shape(
      Path()
        ..moveTo(x - 27, eyes - 4)
        ..quadraticBezierTo(x - 28, chin - 14, x - 9, chin - 1)
        ..quadraticBezierTo(x, chin + 4, x + 9, chin - 1)
        ..quadraticBezierTo(x + 28, chin - 14, x + 27, eyes - 4)
        ..quadraticBezierTo(x + 24, top, x, top)
        ..quadraticBezierTo(x - 24, top, x - 27, eyes - 4)
        ..close(),
      skin,
      2.6,
    );
    // Hair.
    shape(
      Path()
        ..moveTo(x - 30, eyes + 4)
        ..cubicTo(x - 40, top - 20, x + 6, top - 24, x + 22, top - 6)
        ..cubicTo(x + 38, top + 4, x + 32, eyes - 4, x + 29, eyes + 5)
        ..cubicTo(x + 26, eyes - 12, x + 20, eyes - 18, x + 8, eyes - 20)
        ..cubicTo(x - 6, eyes - 16, x - 22, eyes - 18, x - 30, eyes + 4)
        ..close(),
      _ink,
      3,
    );
    for (final side in const [-1, 1]) {
      canvas
        ..drawPath(
          Path()
            ..moveTo(x + side * 17, eyes - 7)
            ..quadraticBezierTo(
              x + side * 11,
              eyes - 11,
              x + side * 6,
              eyes - 7.5,
            ),
          _line(3),
        )
        ..drawCircle(Offset(x + side * 11, eyes + 0.6), 2.8, _ink);
    }
    canvas
      ..drawPath(
        Path()
          ..moveTo(x + 1, eyes + 3)
          ..quadraticBezierTo(x + 6, nose.dy + 3, x - 1, nose.dy + 4),
        _line(2.2),
      )
      ..drawPath(
        Path()
          ..moveTo(x - 8, mouth)
          ..quadraticBezierTo(x, mouth + 5, x + 8, mouth - 0.5),
        _line(2.8),
      );
  }

  @override
  bool shouldRepaint(_SignFigurePainter oldDelegate) =>
      oldDelegate.frame != frame ||
      oldDelegate.colors != colors ||
      oldDelegate.signId != signId;
}
