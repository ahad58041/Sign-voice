import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/app_palette.dart';

/// The SignVoice logo: the "I love you" handshape, one of the best known ASL
/// signs, with three short marks beside it for the voice (plan 14.14).
///
/// Teal on the light theme and yellow on the dark theme unless [color] is
/// given. The shapes match `tools/branding/make_icon.py`, which draws the
/// launcher icon; change both together.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 32, this.color, this.voice = 1});

  final double size;
  final Color? color;

  /// How much of the voice marks is drawn, 0 to 1 (the splash pops them in).
  final double voice;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'SignVoice logo',
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: _BrandMarkPainter(
          color: color ?? AppPalette.of(context).brand,
          voice: voice,
        ),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({required this.color, required this.voice});

  final Color color;
  final double voice;

  // Geometry shared with tools/branding/make_icon.py: SVG path data
  // (absolute M, L, C, Q, Z only) in the box [_box].
  static const Rect _box = Rect.fromLTWH(27, 30, 420, 420);
  static const String _hand =
      'M132 372C104 336 92 296 86 246L62 158C52 120 102 106 114 142L136 214'
      'C142 176 238 170 248 208L236 98C232 58 286 52 292 92L304 226L338 194'
      'C364 168 400 200 378 228L324 308C306 334 290 348 284 370';
  static const String _curl =
      'M136 214L141 262C150 318 244 314 246 262C246 232 206 232 203 262';

  /// Below 64 dp the curl would fill in, so the fingers close plainly.
  static const String _smallCurl =
      'M136 214L141 252C148 300 246 300 250 250L248 208';
  static const String _cuff =
      'M116 374C114 358 132 352 146 356Q208 370 272 354C292 350 306 358 304 '
      '376L298 404C294 424 276 428 258 431Q206 438 160 432C140 429 126 422 '
      '122 404Z';
  static const List<(Offset, Offset)> _voice = [
    (Offset(322, 92), Offset(334, 58)),
    (Offset(356, 118), Offset(386, 92)),
    (Offset(380, 158), Offset(414, 148)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final small = size.shortestSide < 64;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = small ? 33 : 27
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final cuff = _parse(_cuff);
    canvas
      ..save()
      ..scale(size.shortestSide / _box.width)
      ..translate(-_box.left, -_box.top)
      ..drawPath(_parse(_hand), line)
      ..drawPath(_parse(small ? _smallCurl : _curl), line)
      ..drawPath(cuff, Paint()..color = color)
      ..drawPath(
        cuff,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeJoin = StrokeJoin.round,
      );
    if (voice > 0) {
      for (final (from, to) in _voice) {
        canvas.drawLine(from, Offset.lerp(from, to, voice)!, line);
      }
    }
    canvas.restore();
  }

  static final RegExp _token = RegExp(r'[MLCQZ]|[\d.]+');

  static Path _parse(String data) {
    final tokens = [for (final m in _token.allMatches(data)) m[0]!];
    final path = Path();
    var i = 0;
    double next() => double.parse(tokens[i++]);
    while (i < tokens.length) {
      switch (tokens[i++]) {
        case 'M':
          path.moveTo(next(), next());
        case 'L':
          path.lineTo(next(), next());
        case 'C':
          path.cubicTo(next(), next(), next(), next(), next(), next());
        case 'Q':
          path.quadraticBezierTo(next(), next(), next(), next());
        case 'Z':
          path.close();
      }
    }
    return path;
  }

  @override
  bool shouldRepaint(_BrandMarkPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.voice != voice;
}
