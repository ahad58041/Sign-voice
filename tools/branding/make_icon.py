"""Draws the SignVoice logo: a raised hand whose fingers are level bars, with
two sound arcs beside it (a sign becoming voice).

Writes the launcher icon sources into signvoice/assets/branding/:
  icon.png             full square, ink ground (legacy Android, iOS, web)
  icon_foreground.png  transparent, mark inside the adaptive-icon safe zone

Then run `dart run flutter_launcher_icons` in signvoice/.

  py -3 -I tools/branding/make_icon.py

The shapes are in the same unit box as lib/core/widgets/brand_mark.dart
(_BrandMarkPainter); change both together.
"""

import math
import pathlib

from PIL import Image, ImageDraw

OUT = pathlib.Path(__file__).resolve().parents[2] / 'signvoice' / 'assets' / 'branding'

INK = (0x0E, 0x0E, 0x10)  # AppColors.ink
HAND = (0xC3, 0xB1, 0xF5)  # AppColors.handBoneOnInk (lilac)
VOICE = (0x9C, 0xC4, 0xF2)  # AppColors.handCornerOnInk (sky)

SIZE = 1024
SS = 4  # supersampling for smooth edges

# Unit box geometry (x right, y down), shared with brand_mark.dart.
FINGER_W = 0.12
FINGER_GAP = 0.045
FINGER_X0 = 0.20
FINGER_TOPS = (0.20, 0.06, 0.13, 0.28)  # index, middle, ring, little
FINGER_BOTTOM = 0.62
PALM = (0.20, 0.50, 0.815, 0.90)  # left, top, right, bottom
PALM_RADIUS = 0.17
THUMB = ((0.28, 0.72), (0.10, 0.53))  # base, tip
THUMB_W = 0.12
ARC_CENTRE = (0.80, 0.30)
ARC_RADII = (0.13, 0.23)
ARC_SWEEP = 46  # degrees each side of horizontal
ARC_W = 0.065


def _shapes(draw, tx, colour_hand, colour_voice):
    """Paints the mark; tx maps unit coordinates to pixels."""
    for i, top in enumerate(FINGER_TOPS):
        x = FINGER_X0 + i * (FINGER_W + FINGER_GAP)
        (x0, y0), (x1, y1) = tx((x, top)), tx((x + FINGER_W, FINGER_BOTTOM))
        draw.rounded_rectangle((x0, y0, x1, y1), radius=(x1 - x0) / 2, fill=colour_hand)
    (x0, y0), (x1, y1) = tx(PALM[:2]), tx(PALM[2:])
    pr = tx((PALM_RADIUS, 0))[0] - tx((0, 0))[0]
    # Only the bottom corners are round, so the fingers join cleanly.
    draw.rounded_rectangle((x0, y0, x1, y1), radius=pr, fill=colour_hand,
                           corners=(False, False, True, True))
    _capsule(draw, tx(THUMB[0]), tx(THUMB[1]), _len(tx, THUMB_W), colour_hand)
    cx, cy = tx(ARC_CENTRE)
    w = _len(tx, ARC_W)
    for radius in ARC_RADII:
        rr = _len(tx, radius)
        draw.arc((cx - rr - w / 2, cy - rr - w / 2, cx + rr + w / 2, cy + rr + w / 2),
                 -ARC_SWEEP, ARC_SWEEP, fill=colour_voice, width=round(w))
        for sign in (-1, 1):  # round caps
            a = math.radians(sign * ARC_SWEEP)
            ex, ey = cx + rr * math.cos(a), cy + rr * math.sin(a)
            draw.ellipse((ex - w / 2, ey - w / 2, ex + w / 2, ey + w / 2), fill=colour_voice)


def _len(tx, d):
    return tx((d, 0))[0] - tx((0, 0))[0]


def _capsule(draw, a, b, width, fill):
    ax, ay = a
    bx, by = b
    dx, dy = bx - ax, by - ay
    n = math.hypot(dx, dy)
    px, py = -dy / n * width / 2, dx / n * width / 2
    draw.polygon([(ax + px, ay + py), (bx + px, by + py), (bx - px, by - py), (ax - px, ay - py)],
                 fill=fill)
    for x, y in (a, b):
        draw.ellipse((x - width / 2, y - width / 2, x + width / 2, y + width / 2), fill=fill)


def _bounds():
    """Unit-box bounds of the whole mark, for centring."""
    xs, ys = [], []
    xs += [PALM[0], PALM[2]]
    ys += [min(FINGER_TOPS), PALM[3]]
    for x, y in THUMB:
        xs += [x - THUMB_W / 2, x + THUMB_W / 2]
        ys += [y - THUMB_W / 2]
    cx, cy = ARC_CENTRE
    outer = ARC_RADII[-1] + ARC_W / 2
    xs.append(cx + outer)
    ys += [cy - outer * math.sin(math.radians(ARC_SWEEP)),
           cy + outer * math.sin(math.radians(ARC_SWEEP))]
    return min(xs), min(ys), max(xs), max(ys)


def render(mark_fraction, ground):
    """The mark scaled so its larger side is mark_fraction of the canvas."""
    big = SIZE * SS
    img = Image.new('RGBA', (big, big), ground)
    draw = ImageDraw.Draw(img)
    x0, y0, x1, y1 = _bounds()
    scale = mark_fraction * big / max(x1 - x0, y1 - y0)
    ox = big / 2 - (x0 + x1) / 2 * scale
    oy = big / 2 - (y0 + y1) / 2 * scale

    def tx(p):
        return (ox + p[0] * scale, oy + p[1] * scale)

    _shapes(draw, tx, HAND + (255,), VOICE + (255,))
    return img.resize((SIZE, SIZE), Image.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    print('mark bounds', [round(v, 3) for v in _bounds()])
    # Full icon: launchers mask it to a circle or squircle, so keep margin.
    render(0.60, INK + (255,)).convert('RGB').save(OUT / 'icon.png', optimize=True)
    # Adaptive foreground: the safe zone is the centre 66 of 108 dp; a mark
    # 0.52 of the canvas keeps every pixel inside that circle (radius 297 of 313 px).
    render(0.52, (0, 0, 0, 0)).save(OUT / 'icon_foreground.png', optimize=True)
    print('wrote', OUT)


if __name__ == '__main__':
    main()
