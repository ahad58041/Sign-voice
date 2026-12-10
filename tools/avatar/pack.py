"""Packs the frames from render.mjs into the app's sign clips.

For every sign it writes, into signvoice/assets/signs/:
  <id>.webp        animated, the whole movement (the app plays it frame by
                   frame, so the frame timing stored here is only a default)
  <id>_still.webp  head and hands at the clearest moment, for lists

The clearest moment is the same frame SignDemo.keyFrame picks in the app:
the one where the dominant index fingertip is furthest from where it started.

    py -3 -I tools/avatar/pack.py [frames-dir]
"""

import json
import sys
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
DEMOS = ROOT / "signvoice/assets/signs/sign_demos.json"
OUT = ROOT / "signvoice/assets/signs"

# Rendered frames per recorded frame (render.js startSign steps).
STEPS = 2
# Clip side in pixels: the sign page shows it about 370 dp wide.
CLIP_SIZE = 640
CLIP_QUALITY = 80
# The still crops the head and chest, where the hands are in every sign.
STILL_BOX = (0.17, 0.0, 0.83, 0.66)
STILL_SIZE = 192
STILL_QUALITY = 85


def key_index(frames):
    first = frames[0].get("right") or frames[0].get("left")
    if first is None:
        return len(frames) // 2
    best, best_distance = len(frames) // 2, -1.0
    for i, frame in enumerate(frames):
        hand = frame.get("right") or frame.get("left")
        if hand is None:
            continue
        d = sum((hand[24 + k] - first[24 + k]) ** 2 for k in range(3))
        if d > best_distance:
            best, best_distance = i, d
    return best


def main():
    frames_dir = Path(sys.argv[1]) if len(sys.argv) > 1 else HERE / "out"
    demos = json.loads(DEMOS.read_text(encoding="utf-8"))
    fps = demos["fps"] * STEPS
    for sign, demo in demos["signs"].items():
        files = sorted((frames_dir / sign).glob("*.png"))
        expected = (len(demo["frames"]) - 1) * STEPS + 1
        if len(files) != expected:
            raise SystemExit(f"{sign}: {len(files)} frames, expected {expected}")
        images = [Image.open(f).convert("RGBA") for f in files]
        clip = [im.resize((CLIP_SIZE, CLIP_SIZE), Image.LANCZOS) for im in images]
        clip[0].save(
            OUT / f"{sign}.webp",
            save_all=True,
            append_images=clip[1:],
            duration=round(1000 / fps),
            loop=0,
            quality=CLIP_QUALITY,
            method=4,
        )
        key = images[key_index(demo["frames"]) * STEPS]
        w, h = key.size
        box = tuple(round(v * s) for v, s in zip(STILL_BOX, (w, h, w, h)))
        still = key.crop(box).resize((STILL_SIZE, STILL_SIZE), Image.LANCZOS)
        still.save(OUT / f"{sign}_still.webp", quality=STILL_QUALITY, method=4)
        size = (OUT / f"{sign}.webp").stat().st_size
        print(f"{sign}: {len(clip)} frames, {size // 1024} KB")


if __name__ == "__main__":
    main()
