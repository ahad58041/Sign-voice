"""Packs the frames from render.mjs into the app's sign clips.

render.mjs renders every sign from VIEWS angles round the signer (view 0 is
the front). For every sign this writes, into signvoice/assets/signs/:
  <id>_v00.webp ...  one animated clip per view (the app plays them frame by
                     frame, so the frame timing stored here is a default)
  <id>_turn.webp     the clearest moment from every view, one frame per
                     view: shown while the user drags the signer round
  <id>_still.webp    head and hands at the clearest moment, front view, for
                     lists

The clips are opaque: the stage's backdrop gradient is painted in behind
the signer, which halves their size (WebP keeps transparency lossless).
BACKDROP must match AppColors.avatarBackdropTop and avatarBackdropBottom.

The clearest moment is the same frame SignDemo.keyFrameIndex picks in the
app: the one where the dominant index fingertip is furthest from where it
started.

    py -3 -I tools/avatar/pack.py [frames-dir] [--size N] [--quality Q] [--only id]
"""

import argparse
import json
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
DEMOS = ROOT / "signvoice/assets/signs/sign_demos.json"
OUT = ROOT / "signvoice/assets/signs"

# Rendered frames per recorded frame (render.js startSign steps).
STEPS = 2
# AppColors.avatarBackdropTop and avatarBackdropBottom.
BACKDROP = ((0xF6, 0xF5, 0xF2), (0xE4, 0xE2, 0xDD))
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


def backdrop(size):
    top, bottom = BACKDROP
    column = Image.new("RGB", (1, size))
    for y in range(size):
        t = y / (size - 1)
        column.putpixel((0, y), tuple(round(a + (b - a) * t) for a, b in zip(top, bottom)))
    return column.resize((size, size)).convert("RGBA")


def on_backdrop(image, size):
    """The frame scaled to size, painted over the stage backdrop, opaque."""
    canvas = backdrop(size)
    canvas.alpha_composite(image.resize((size, size), Image.LANCZOS))
    return canvas.convert("RGB")


def save_animated(path, images, duration, quality):
    images[0].save(
        path,
        save_all=True,
        append_images=images[1:],
        duration=duration,
        loop=0,
        quality=quality,
        # Method 6 is far slower with alpha for no visible gain.
        method=4,
    )


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("frames", nargs="?", default=str(HERE / "out"))
    # The sign page shows the clip about 370 dp wide (about 970 px on the
    # test phone). Every view as sharp as the front: the team chose quality
    # over APK size (11 Dec 2026). Lower --size for a lighter build.
    parser.add_argument("--front-size", type=int, default=576)
    parser.add_argument("--size", type=int, default=576)
    parser.add_argument("--quality", type=int, default=82)
    parser.add_argument("--only")
    args = parser.parse_args()

    frames_dir = Path(args.frames)
    demos = json.loads(DEMOS.read_text(encoding="utf-8"))
    duration = round(1000 / (demos["fps"] * STEPS))
    total = 0
    for sign, demo in demos["signs"].items():
        if args.only and sign != args.only:
            continue
        views = sorted(p for p in (frames_dir / sign).iterdir() if p.is_dir())
        # The recording, then render.js's way back to the first pose: at
        # least the recorded frames, and the same count in every view.
        expected = len(sorted((views[0]).glob("*.png")))
        if expected < len(demo["frames"]) * STEPS:
            raise SystemExit(f"{sign}: {expected} frames, fewer than the recording")
        key = key_index(demo["frames"]) * STEPS
        turn = []
        size = 0
        for k, view in enumerate(views):
            files = sorted(view.glob("*.png"))
            if len(files) != expected:
                raise SystemExit(f"{sign} {view.name}: {len(files)} frames, expected {expected}")
            size_px = args.front_size if k == 0 else args.size
            clip = [on_backdrop(Image.open(f).convert("RGBA"), size_px) for f in files]
            path = OUT / f"{sign}_v{k:02d}.webp"
            save_animated(path, clip, duration, args.quality)
            size += path.stat().st_size
            turn.append(clip[key].resize((args.size, args.size), Image.LANCZOS))
            if k == 0:
                front = Image.open(files[key]).convert("RGBA")
                w, h = front.size
                box = tuple(round(v * s) for v, s in zip(STILL_BOX, (w, h, w, h)))
                still = front.crop(box).resize((STILL_SIZE, STILL_SIZE), Image.LANCZOS)
                still.save(OUT / f"{sign}_still.webp", quality=STILL_QUALITY, method=4)
        path = OUT / f"{sign}_turn.webp"
        save_animated(path, turn, 100, args.quality)
        size += path.stat().st_size
        total += size
        print(f"{sign}: {len(views)} views of {expected} frames, {size // 1024} KB", flush=True)
    print(f"total {total // 1024} KB")


if __name__ == "__main__":
    main()
