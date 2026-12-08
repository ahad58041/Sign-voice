"""Export one typical ISLR clip per sign as an animated drawing for the app.

The Library shows how each sign moves as a drawing of the signer's arms and
hands, made from real Deaf signers' landmarks (ISLR, plan 12.0), not from
copied dictionary pictures or video. For each sign this tool:

1. keeps clips by right-handed signers where the right hand and the arms are
   visible in most frames and the clip is a normal length;
2. describes each clip by its right-wrist and fingertip path relative to the
   shoulders, resampled to a fixed length;
3. picks the medoid clip (the one closest to all the others), so the drawing
   shows the typical way the sign is made, not an odd one;
   Only clips of typical length (the middle half of the sign's clip
   lengths) take part, so the medoid is not just the shortest clip;
4. fills short hand gaps by linear interpolation and writes every frame,
   relative to the shoulders. The app plays it slowed down.

Output: signvoice/assets/signs/sign_demos.json

    {"version": 1, "fps": 30, "source": "...",
     "signs": {"hello": {"participant": "...", "sequence": "...",
                         "frames": [{"pose": [x, y, ...] (POSE order),
                                     "right": [x, y, ...] or null,
                                     "left": [x, y, ...] or null}]}}}

Coordinates: origin at the mid-shoulder point, x to the viewer's right,
y down, one unit = shoulder width. The image is 3:4 portrait (islr.py).

Run: ml/.venv/Scripts/python.exe -I ml/tools/make_sign_demos.py
"""

from __future__ import annotations

import json
import math
import sys
from collections import defaultdict
from pathlib import Path

import numpy as np
import pyarrow.parquet as pq

ML = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ML / "src"))

import islr  # noqa: E402

OUT = ML.parent / "signvoice" / "assets" / "signs" / "sign_demos.json"

# Pose points drawn: nose, eyes (outer), mouth corners, shoulders, elbows,
# wrists. The app's painter uses the same order (sign_demo.dart).
POSE = (0, 3, 6, 9, 10, 11, 12, 13, 14, 15, 16)
SRC_FPS = 30
OUT_FPS = 30
MIN_FRAMES, MAX_FRAMES = 12, 90
MAX_GAP = 6  # frames of a missing hand filled by interpolation
PATH_POINTS = 24


def read_clip(path: Path):
    """Arrays (frames, points, 2) for pose, right hand and left hand."""
    t = pq.read_table(path, columns=["frame", "type", "landmark_index", "x", "y"]).to_pydict()
    frame = np.asarray(t["frame"])
    kind = np.asarray(t["type"])
    index = np.asarray(t["landmark_index"])
    xy = np.stack([np.asarray(t["x"], float), np.asarray(t["y"], float)], axis=1)
    # Portrait 3:4: scale y so one unit is the same length on both axes.
    xy[:, 1] *= islr.ISLR_IMAGE_H / islr.ISLR_IMAGE_W
    numbers = np.unique(frame)
    n = len(numbers)
    pose = np.full((n, len(POSE), 2), np.nan)
    right = np.full((n, 21, 2), np.nan)
    left = np.full((n, 21, 2), np.nan)
    pos = {int(v): i for i, v in enumerate(numbers)}
    for f, k, i, p in zip(frame, kind, index, xy):
        row = pos[int(f)]
        if k == "pose" and int(i) in POSE:
            pose[row, POSE.index(int(i))] = p
        elif k == "right_hand":
            right[row, int(i)] = p
        elif k == "left_hand":
            left[row, int(i)] = p
    return pose, right, left


def fill_gaps(hand: np.ndarray) -> np.ndarray:
    """Linear fill of missing frames between two seen frames, up to MAX_GAP."""
    seen = ~np.isnan(hand).any(axis=(1, 2))
    out = hand.copy()
    idx = np.flatnonzero(seen)
    for a, b in zip(idx[:-1], idx[1:]):
        if 1 < b - a <= MAX_GAP + 1:
            for j in range(a + 1, b):
                w = (j - a) / (b - a)
                out[j] = hand[a] * (1 - w) + hand[b] * w
    return out


def normalise(pose, right, left):
    """Shift to mid-shoulder, scale by shoulder width (median over frames)."""
    ls, rs = pose[:, POSE.index(11)], pose[:, POSE.index(12)]
    centre = np.nanmedian((ls + rs) / 2, axis=0)
    width = np.nanmedian(np.linalg.norm(ls - rs, axis=1))
    return [(a - centre) / width for a in (pose, right, left)]


def path_vector(pose, right) -> np.ndarray:
    """Right wrist and index tip path, resampled to PATH_POINTS frames."""
    pts = np.concatenate([right[:, [0, 8]], pose[:, [POSE.index(15)]]], axis=1)
    pts = pts.reshape(len(pts), -1)
    ok = ~np.isnan(pts).any(axis=1)
    pts = pts[ok]
    src = np.linspace(0, 1, len(pts))
    dst = np.linspace(0, 1, PATH_POINTS)
    return np.stack([np.interp(dst, src, pts[:, c]) for c in range(pts.shape[1])], axis=1).ravel()


def candidates(rows, dominant):
    for row in rows:
        if dominant.get(row["participant_id"]) != "right":
            continue
        pose, right, left = read_clip(islr.ROOT / row["path"])
        n = len(pose)
        if not MIN_FRAMES <= n <= MAX_FRAMES:
            continue
        right = fill_gaps(right)
        left = fill_gaps(left)
        arms_ok = ~np.isnan(pose[:, 5:]).any(axis=(1, 2))
        right_ok = ~np.isnan(right).any(axis=(1, 2))
        if arms_ok.mean() < 0.95 or right_ok.mean() < 0.85:
            continue
        pose, right, left = normalise(pose, right, left)
        if not math.isfinite(float(np.nanmax(np.abs(pose)))):
            continue
        yield row, pose, right, left


def hands_per_clip(rows):
    """Dominant hand per signer, from hand presence counts in the clips."""
    counts = defaultdict(lambda: [0, 0])
    for row in rows:
        _, right, left = read_clip(islr.ROOT / row["path"])
        counts[row["participant_id"]][0] += int((~np.isnan(right).any(axis=(1, 2))).sum())
        counts[row["participant_id"]][1] += int((~np.isnan(left).any(axis=(1, 2))).sum())
    return {pid: "right" if r >= l else "left" for pid, (r, l) in counts.items()}


def flat(a: np.ndarray):
    if np.isnan(a).any():
        return None
    return [round(float(v), 3) for v in a.ravel()]


def main() -> None:
    rows = [r for r in islr.read_index() if r["sign"] in islr.SIGN_IDS]
    dominant = hands_per_clip(rows)
    by_sign = defaultdict(list)
    for r in rows:
        by_sign[r["sign"]].append(r)

    out = {
        "version": 1,
        "fps": OUT_FPS,
        "pose_points": list(POSE),
        "source": "Google Isolated Sign Language Recognition (Kaggle asl-signs, "
        "2023), landmarks of PopSign videos (CC BY 4.0)",
        "signs": {},
    }
    step = SRC_FPS // OUT_FPS
    for sign, sign_rows in sorted(by_sign.items()):
        clips = list(candidates(sign_rows, dominant))
        lengths = np.array([len(c[1]) for c in clips])
        lo_len, hi_len = np.percentile(lengths, [25, 75])
        clips = [c for c in clips if lo_len <= len(c[1]) <= hi_len]
        vectors = np.stack([path_vector(p, r) for _, p, r, _ in clips])
        dist = np.linalg.norm(vectors[:, None] - vectors[None], axis=2).sum(axis=1)
        best = int(np.argmin(dist))
        row, pose, right, left = clips[best]
        frames = [
            {"pose": flat(pose[i]), "right": flat(right[i]), "left": flat(left[i])}
            for i in range(0, len(pose), step)
        ]
        frames = [f for f in frames if f["pose"] is not None]
        out["signs"][islr.SIGN_IDS[sign]] = {
            "participant": row["participant_id"],
            "sequence": row["sequence_id"],
            "frames": frames,
        }
        allxy = np.concatenate([a.reshape(-1, 2) for a in (pose, right, left)])
        lo, hi = np.nanmin(allxy, axis=0), np.nanmax(allxy, axis=0)
        print(f"{sign:9s} {len(clips):4d} candidates, {len(frames):3d} frames, "
              f"x {lo[0]:+.2f}..{hi[0]:+.2f} y {lo[1]:+.2f}..{hi[1]:+.2f}")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(out, separators=(",", ":")), encoding="utf-8")
    print(f"wrote {OUT} ({OUT.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
