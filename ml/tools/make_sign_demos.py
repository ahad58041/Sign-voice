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
   relative to the shoulders. The app plays it slowed down;
5. adds depth (version 2), so the app can draw a solid 3D signer:
   - hands: MediaPipe's hand z (relative to the wrist) gives the direction
     of each bone in depth, but its size is unreliable (often twice too
     large). Each bone's true length is taken as the longest it appears in
     2D over the clip; its depth is then whatever makes up the difference
     to that length, in the direction MediaPipe reports;
   - arms: pose z in ISLR is far too noisy (several shoulder widths of
     jitter), so it is ignored. Upper arm and forearm have fixed lengths;
     when an arm looks shorter in 2D it must point towards the viewer
     (signing happens in front of the body), which gives elbow and wrist
     depth;
   - depth is smoothed over a few frames, because the square roots above
     amplify small 2D jitter;
6. smooths all positions over time (MediaPipe's pose points shake by a few
   pixels from frame to frame, which made the drawn elbows tremble), and
7. scales each hand about its wrist to adult proportions (palm length
   PALM_LENGTH). Hands held towards the phone look much larger in the
   source video; drawn again with perspective they looked oversized.

Output: signvoice/assets/signs/sign_demos.json

    {"version": 2, "fps": 30, "source": "...",
     "signs": {"hello": {"participant": "...", "sequence": "...",
                         "frames": [{"pose": [x, y, z, ...] (POSE order),
                                     "right": [x, y, z, ...] or null,
                                     "left": [x, y, z, ...] or null}]}}}

Coordinates: origin at the mid-shoulder point, x to the viewer's right,
y down, z towards the viewer, one unit = shoulder width. The image is 3:4
portrait (islr.py).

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
# MediaPipe hand topology: (parent, child) for every bone, parents first.
HAND_BONES = (
    (0, 1), (1, 2), (2, 3), (3, 4),
    (0, 5), (5, 6), (6, 7), (7, 8),
    (0, 9), (9, 10), (10, 11), (11, 12),
    (0, 13), (13, 14), (14, 15), (15, 16),
    (0, 17), (17, 18), (18, 19), (19, 20),
)
# Arm segment lengths in shoulder widths, used when the clip never shows the
# arm flat to the camera (adult proportions: upper arm about 0.85, forearm
# to the wrist about 0.75 of the shoulder-point width).
MIN_UPPER_ARM, MIN_FOREARM = 0.85, 0.75
DEPTH_SMOOTH = 5  # frames in the moving average of depth
# Binomial smoothing kernels over time: wider for the body (slow, jittery
# pose points), narrow for the hands so fast handshape changes survive.
POSE_KERNEL = (1, 4, 6, 4, 1)
HAND_KERNEL = (1, 2, 1)
# Wrist to middle-finger knuckle, in shoulder widths. Anatomy says about
# 0.25 (9.5 cm against 38 cm), but MediaPipe's shoulder points sit inside
# the shoulder's edge; 0.31 matched the head size by eye (9 Dec 2026).
PALM_LENGTH = 0.31
SRC_FPS = 30
OUT_FPS = 30
MIN_FRAMES, MAX_FRAMES = 12, 90
MAX_GAP = 6  # frames of a missing hand filled by interpolation
PATH_POINTS = 24


def read_clip(path: Path):
    """Arrays (frames, points, 3) for pose, right hand and left hand."""
    t = pq.read_table(path, columns=["frame", "type", "landmark_index", "x", "y", "z"]).to_pydict()
    frame = np.asarray(t["frame"])
    kind = np.asarray(t["type"])
    index = np.asarray(t["landmark_index"])
    xy = np.stack([np.asarray(t[c], float) for c in ("x", "y", "z")], axis=1)
    # Portrait 3:4: scale y so one unit is the same length on both axes.
    xy[:, 1] *= islr.ISLR_IMAGE_H / islr.ISLR_IMAGE_W
    numbers = np.unique(frame)
    n = len(numbers)
    pose = np.full((n, len(POSE), 3), np.nan)
    right = np.full((n, 21, 3), np.nan)
    left = np.full((n, 21, 3), np.nan)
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
    ls, rs = pose[:, POSE.index(11), :2], pose[:, POSE.index(12), :2]
    centre = np.nanmedian((ls + rs) / 2, axis=0)
    width = np.nanmedian(np.linalg.norm(ls - rs, axis=1))
    out = []
    for a in (pose, right, left):
        a = a.copy()
        a[..., :2] = (a[..., :2] - centre) / width
        a[..., 2] = -a[..., 2] / width  # z towards the viewer
        out.append(a)
    return out


def _true_length(d2: np.ndarray, minimum: float = 0.0) -> float:
    """A bone's real length: the longest it appears in 2D (95th percentile,
    so one bad frame does not stretch it)."""
    ok = d2[np.isfinite(d2)]
    return max(float(np.percentile(ok, 95)) if len(ok) else minimum, minimum)


def _smooth(z: np.ndarray) -> np.ndarray:
    """Moving average over time of a (frames, ...) array, NaN-aware."""
    k = DEPTH_SMOOTH // 2
    out = np.full_like(z, np.nan)
    for i in range(len(z)):
        window = z[max(0, i - k):i + k + 1]
        with np.errstate(all="ignore"):
            out[i] = np.nanmean(window, axis=0)
    return np.where(np.isnan(z), np.nan, out)


def lift_hand(hand: np.ndarray) -> np.ndarray:
    """Depth of each hand point relative to the wrist, bone by bone."""
    out = hand.copy()
    rel = np.zeros(hand.shape[:2])
    for a, b in HAND_BONES:
        d2 = np.linalg.norm(hand[:, b, :2] - hand[:, a, :2], axis=1)
        length = _true_length(d2)
        dz_mp = hand[:, b, 2] - hand[:, a, 2]
        need = np.sqrt(np.clip(length**2 - d2**2, 0, None))
        # Follow MediaPipe's direction; use the missing length when MediaPipe
        # clearly sees the bone tilt, otherwise keep its (small) value.
        dz = np.where(np.abs(dz_mp) > 0.25 * need, np.sign(dz_mp) * need, dz_mp)
        rel[:, b] = rel[:, a] + dz
    out[..., 2] = _smooth(rel)
    return out


def smooth_xy(a: np.ndarray, kernel) -> np.ndarray:
    """Weighted moving average of x and y over time, NaN-aware."""
    w = np.asarray(kernel, float)
    k = len(w) // 2
    out = a.copy()
    for i in range(len(a)):
        lo, hi = max(0, i - k), min(len(a), i + k + 1)
        win = a[lo:hi, :, :2]
        ww = w[k - (i - lo):k + (hi - i)][:, None, None] * ~np.isnan(win)
        with np.errstate(all="ignore"):
            out[i, :, :2] = np.nansum(win * ww, axis=0) / ww.sum(axis=0)
    return np.where(np.isnan(a), np.nan, out)


def scale_hand(hand: np.ndarray) -> np.ndarray:
    """Scale the hand about its wrist so its median palm is PALM_LENGTH."""
    palm = np.linalg.norm(hand[:, 9] - hand[:, 0], axis=1)
    palm = palm[np.isfinite(palm)]
    if not len(palm):
        return hand
    factor = PALM_LENGTH / float(np.median(palm))
    return hand[:, :1] + (hand - hand[:, :1]) * factor


def lift(pose, right, left):
    """Fill in depth for the arms and hands (see the module docstring)."""
    pose = smooth_xy(pose, POSE_KERNEL)
    right = smooth_xy(right, HAND_KERNEL)
    left = smooth_xy(left, HAND_KERNEL)
    pose = pose.copy()
    pose[..., 2] = 0.0
    hands = []
    for shoulder, elbow, wrist, hand in ((12, 14, 16, right), (11, 13, 15, left)):
        s, e = POSE.index(shoulder), POSE.index(elbow)
        w = POSE.index(wrist)
        hand = lift_hand(hand)
        # The hand's own wrist point is more exact than the pose wrist.
        seen = ~np.isnan(hand[:, 0, 0])
        wrist2 = np.where(seen[:, None], hand[:, 0, :2], pose[:, w, :2])
        upper2 = np.linalg.norm(pose[:, e, :2] - pose[:, s, :2], axis=1)
        fore2 = np.linalg.norm(wrist2 - pose[:, e, :2], axis=1)
        upper = _true_length(upper2, MIN_UPPER_ARM)
        fore = _true_length(fore2, MIN_FOREARM)
        ez = np.sqrt(np.clip(upper**2 - upper2**2, 0, None))
        wz = ez + np.sqrt(np.clip(fore**2 - fore2**2, 0, None))
        pose[:, e, 2] = _smooth(ez)
        pose[:, w, 2] = _smooth(wz)
        hand[..., 2] += pose[:, w, 2:3]
        hands.append(scale_hand(hand))
    # Face points sit a little in front of the shoulder line.
    for i in range(POSE.index(11)):
        pose[:, i, 2] = 0.25
    return pose, hands[0], hands[1]


def path_vector(pose, right) -> np.ndarray:
    """Right wrist and index tip path, resampled to PATH_POINTS frames."""
    pts = np.concatenate([right[:, [0, 8], :2], pose[:, [POSE.index(15)], :2]], axis=1)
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
        "version": 2,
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
        pose, right, left = lift(pose, right, left)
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
        allxyz = np.concatenate([a.reshape(-1, 3) for a in (pose, right, left)])
        lo, hi = np.nanmin(allxyz, axis=0), np.nanmax(allxyz, axis=0)
        print(f"{sign:9s} {len(clips):4d} candidates, {len(frames):3d} frames, "
              f"x {lo[0]:+.2f}..{hi[0]:+.2f} y {lo[1]:+.2f}..{hi[1]:+.2f} "
              f"z {lo[2]:+.2f}..{hi[2]:+.2f}")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(out, separators=(",", ":")), encoding="utf-8")
    print(f"wrote {OUT} ({OUT.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
