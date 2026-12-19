"""Draws the SignVoice logo: the "I love you" handshape with three short marks
beside it for the voice (plan 14.14).

Writes the launcher icon sources into signvoice/assets/branding/:
  icon.png             full square, forest green (legacy Android, iOS, web)
  icon_foreground.png  transparent, mark inside the adaptive-icon safe zone

Then run `dart run flutter_launcher_icons` in signvoice/. Needs Pillow.

  py -3 -I tools/branding/make_icon.py

The path data is the same as in lib/core/widgets/brand_mark.dart
(_BrandMarkPainter); change both together.
"""

import math
import pathlib
import re

from PIL import Image, ImageDraw

OUT = pathlib.Path(__file__).resolve().parents[2] / 'signvoice' / 'assets' / 'branding'

GROUND = (0x08, 0x24, 0x12)  # AppColors.ink
MARK = (0xFF, 0xE0, 0x7A)  # AppColors.yellow

SIZE = 1024
SS = 3  # supersampling for smooth edges

# SVG path data, absolute M, L, C, Q, Z only, shared with brand_mark.dart.
HAND = ('M132 372C104 336 92 296 86 246L62 158C52 120 102 106 114 142L136 214'
        'C142 176 238 170 248 208L236 98C232 58 286 52 292 92L304 226L338 194'
        'C364 168 400 200 378 228L324 308C306 334 290 348 284 370')
# The plain curl: launcher icons are seen small.
CURL = 'M136 214L141 252C148 300 246 300 250 250L248 208'
CUFF = ('M116 374C114 358 132 352 146 356Q208 370 272 354C292 350 306 358 304 '
        '376L298 404C294 424 276 428 258 431Q206 438 160 432C140 429 126 422 '
        '122 404Z')
VOICE = (((322, 92), (334, 58)), ((356, 118), (386, 92)), ((380, 158), (414, 148)))
LINE = 27


def points(data, steps=40):
    """The path as a list of points."""
    tokens = re.findall(r'[MLCQZ]|[\d.]+', data)
    out, i = [], 0

    def take(n):
        nonlocal i
        values = [float(t) for t in tokens[i:i + 2 * n]]
        i += 2 * n
        return list(zip(values[::2], values[1::2]))

    while i < len(tokens):
        command = tokens[i]
        i += 1
        if command in 'ML':
            out += take(1)
        elif command == 'Z':
            out.append(out[0])
        else:
            curve = [out[-1]] + take(3 if command == 'C' else 2)
            for s in range(1, steps + 1):
                out.append(_bezier(curve, s / steps))
    return out


def _bezier(curve, t):
    while len(curve) > 1:
        curve = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
                 for a, b in zip(curve, curve[1:])]
    return curve[0]


def _stroke(draw, line, width):
    """A line with round caps and joins."""
    r = width / 2
    for (ax, ay), (bx, by) in zip(line, line[1:]):
        n = math.hypot(bx - ax, by - ay)
        if n:
            px, py = -(by - ay) / n * r, (bx - ax) / n * r
            draw.polygon([(ax + px, ay + py), (bx + px, by + py),
                          (bx - px, by - py), (ax - px, ay - py)], fill=MARK)
    for x, y in line:
        draw.ellipse((x - r, y - r, x + r, y + r), fill=MARK)


LINES = [(points(HAND), LINE), (points(CURL), LINE), (points(CUFF), 10)]
LINES += [(list(pair), LINE) for pair in VOICE]


def _circle():
    """Centre and radius of a circle that holds the whole mark."""
    edge = [(x, y, w / 2) for line, w in LINES for x, y in line]
    x0, x1 = min(x - r for x, _, r in edge), max(x + r for x, _, r in edge)
    y0, y1 = min(y - r for _, y, r in edge), max(y + r for _, y, r in edge)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    for _ in range(4000):  # walk towards the farthest point
        x, y, r = max(edge, key=lambda e: math.hypot(e[0] - cx, e[1] - cy) + e[2])
        cx += (x - cx) * 0.002
        cy += (y - cy) * 0.002
    return cx, cy, max(math.hypot(x - cx, y - cy) + r for x, y, r in edge)


def render(radius, ground):
    """The mark inside a circle of `radius` pixels round the centre."""
    big = SIZE * SS
    img = Image.new('RGBA', (big, big), ground)
    draw = ImageDraw.Draw(img)
    cx, cy, r = _circle()
    k = radius * SS / r

    def tx(line):
        return [(big / 2 + (x - cx) * k, big / 2 + (y - cy) * k) for x, y in line]

    draw.polygon(tx(points(CUFF)), fill=MARK)
    for line, width in LINES:
        _stroke(draw, tx(line), width * k)
    return img.resize((SIZE, SIZE), Image.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    # Full icon: launchers mask it to a circle or squircle, so keep margin.
    render(370, GROUND + (255,)).convert('RGB').save(OUT / 'icon.png', optimize=True)
    # Adaptive foreground: the safe zone is the centre 66 of 108 dp, a circle
    # of radius 313 px here.
    render(305, MARK + (0,)).save(OUT / 'icon_foreground.png', optimize=True)
    print('wrote', OUT)


if __name__ == '__main__':
    main()
