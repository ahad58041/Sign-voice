import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:signvoice/classic/theme/classic_palette.dart';

/// The SignVoice logo: a raised hand whose fingers stand like level bars,
/// with two sound arcs beside it (a sign becoming voice), on a rounded tile.
///
/// Uses the hero colours, so on the light theme it is the launcher icon
/// (lilac and sky on ink) and on the dark theme its bone counterpart. The
/// shapes match `tools/branding/make_icon.py`, which draws the launcher
/// icon; change both together.
class ClassicBrandMark extends StatelessWidget {
  const ClassicBrandMark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = ClassicPalette.of(context);

    return Semantics(
      label: 'SignVoice logo',
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.hero,
            borderRadius: BorderRadius.circular(size * 0.3),
          ),
          child: CustomPaint(
            painter: _ClassicBrandMarkPainter(
              hand: palette.hand.bone,
              voice: palette.hand.corner,
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints the mark in a unit box (x right, y down), scaled and centred.
class _ClassicBrandMarkPainter extends CustomPainter {
  const _ClassicBrandMarkPainter({required this.hand, required this.voice});

  final Color hand;
  final Color voice;

  // Geometry shared with tools/branding/make_icon.py.
  static const double _fingerWidth = 0.12;
  static const double _fingerGap = 0.045;
  static const double _fingerX0 = 0.20;
  static const List<double> _fingerTops = [0.20, 0.06, 0.13, 0.28];
  static const double _fingerBottom = 0.62;
  static const Rect _palm = Rect.fromLTRB(0.20, 0.50, 0.815, 0.90);
  static const double _palmRadius = 0.17;
  static const Offset _thumbBase = Offset(0.28, 0.72);
  static const Offset _thumbTip = Offset(0.10, 0.53);
  static const double _thumbWidth = 0.12;
  static const Offset _arcCentre = Offset(0.80, 0.30);
  static const List<double> _arcRadii = [0.13, 0.23];
  static const double _arcSweepDegrees = 46;
  static const double _arcWidth = 0.065;

  /// Share of the tile taken by the mark's larger side (the launcher icon
  /// uses 0.60 of its square; the tile is smaller, so a little more).
  static const double _markFraction = 0.64;

  /// The mark's bounds in the unit box, as in make_icon.py.
  static Rect get _bounds {
    const sweep = _arcSweepDegrees * math.pi / 180;
    final outer = _arcRadii.last + _arcWidth / 2;
    return Rect.fromLTRB(
      math.min(_palm.left, _thumbTip.dx - _thumbWidth / 2),
      _fingerTops.reduce(math.min),
      _arcCentre.dx + outer,
      math.max(_palm.bottom, _arcCentre.dy + outer * math.sin(sweep)),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = _bounds;
    final scale =
        _markFraction *
        size.shortestSide /
        math.max(bounds.width, bounds.height);
    canvas
      ..save()
      ..translate(
        size.width / 2 - bounds.center.dx * scale,
        size.height / 2 - bounds.center.dy * scale,
      )
      ..scale(scale);

    final fill = Paint()..color = hand;
    for (var i = 0; i < _fingerTops.length; i++) {
      final left = _fingerX0 + i * (_fingerWidth + _fingerGap);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            left,
            _fingerTops[i],
            left + _fingerWidth,
            _fingerBottom,
          ),
          const Radius.circular(_fingerWidth / 2),
        ),
        fill,
      );
    }
    // Only the bottom corners are round, so the fingers join cleanly.
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        _palm,
        bottomLeft: const Radius.circular(_palmRadius),
        bottomRight: const Radius.circular(_palmRadius),
      ),
      fill,
    );
    canvas.drawLine(
      _thumbBase,
      _thumbTip,
      Paint()
        ..color = hand
        ..strokeWidth = _thumbWidth
        ..strokeCap = StrokeCap.round,
    );

    final arc = Paint()
      ..color = voice
      ..style = PaintingStyle.stroke
      ..strokeWidth = _arcWidth
      ..strokeCap = StrokeCap.round;
    const sweep = _arcSweepDegrees * math.pi / 180;
    for (final radius in _arcRadii) {
      canvas.drawArc(
        Rect.fromCircle(center: _arcCentre, radius: radius),
        -sweep,
        2 * sweep,
        false,
        arc,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ClassicBrandMarkPainter oldDelegate) =>
      oldDelegate.hand != hand || oldDelegate.voice != voice;
}
