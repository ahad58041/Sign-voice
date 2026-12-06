"""Google ISLR (Kaggle "asl-signs") clips in SignVoice's clip format (plan 4.3).

The dataset was recorded on phones and processed with MediaPipe Holistic. It
has the same 21 hand points and 33 pose points as our Hand and Pose
landmarkers, in the same upright unmirrored frame: pose point 11 (the
person's left shoulder) has the larger x, and "right_hand" is the person's
right hand (checked on 461 clips, 6 Dec 2026). Differences handled here:

- No timestamps: frames are numbered at an assumed ISLR_FPS. Training uses a
  wide time-stretch augmentation so the guess does not matter much.
- No image size: ISLR_ASPECT is estimated from finger bone lengths (which
  only stay constant across hand rotations with the right aspect); the
  estimate was 0.80, so the clips are taken as 3:4 portrait, the same shape
  as the app's 480 x 640 camera image.
- No handedness score and no pose visibility: set to 1.0.
- Clips are trimmed to the sign, without rest frames before or after.
"""

from __future__ import annotations

import csv
import math
from collections import Counter, defaultdict
from pathlib import Path

import numpy as np
import pyarrow.parquet as pq

ROOT = Path(__file__).resolve().parents[1] / "data" / "external" / "asl-signs"

ISLR_FPS = 30.0
ISLR_IMAGE_W = 480
ISLR_IMAGE_H = 640

# Kaggle sign name -> SignVoice sign id (signvoice/lib/.../sign_catalogue.dart).
SIGN_IDS = {
    "hello": "hello",
    "thankyou": "thank_you",
    "please": "please",
    "yes": "yes",
    "no": "no",
    "water": "water",
    "bye": "bye",
    "sick": "sick",
}

_POSE_POINTS = {"nose": 0, "l_shoulder": 11, "r_shoulder": 12}


def read_index() -> list[dict]:
    """train.csv rows whose parquet file has been downloaded."""
    with (ROOT / "train.csv").open(newline="", encoding="utf-8") as f:
        rows = list(csv.DictReader(f))
    return [r for r in rows if (ROOT / r["path"]).exists()]


def load_frames(path: Path) -> list[dict]:
    """One ISLR parquet file as clip frames (plan 4.3)."""
    table = pq.read_table(path, columns=["frame", "type", "landmark_index", "x", "y", "z"])
    d = table.to_pydict()
    frame = np.asarray(d["frame"])
    kind = np.asarray(d["type"])
    index = np.asarray(d["landmark_index"])
    xyz = np.stack([np.asarray(d[k], dtype=np.float64) for k in ("x", "y", "z")], axis=1)
    numbers = np.unique(frame)
    first = int(numbers[0])
    frames = []
    for number in numbers:
        in_frame = frame == number
        hands = []
        for name, side in (("right_hand", "person_right"), ("left_hand", "person_left")):
            m = in_frame & (kind == name)
            pts = xyz[m][np.argsort(index[m])]
            if len(pts) == 21 and not np.isnan(pts).any():
                hands.append({"side": side, "score": 1.0, "lm": pts.tolist()})
        pose = None
        m = in_frame & (kind == "pose")
        if m.any():
            by_index = {int(i): p for i, p in zip(index[m], xyz[m])}
            pts = {name: by_index.get(i) for name, i in _POSE_POINTS.items()}
            if all(p is not None and not math.isnan(p[0]) for p in pts.values()):
                pose = {name: [float(p[0]), float(p[1]), 1.0] for name, p in pts.items()}
        frames.append({
            "t_ms": int(round((int(number) - first) * 1000.0 / ISLR_FPS)),
            "hands": hands,
            "pose": pose,
        })
    return frames


def dominant_hands(rows: list[dict], clips: dict[str, list[dict]]) -> dict[str, str]:
    """Each signer's dominant hand: the hand seen in more frames overall."""
    counts: dict[str, Counter] = defaultdict(Counter)
    for row in rows:
        for fr in clips[row["path"]]:
            for hand in fr["hands"]:
                counts[row["participant_id"]][hand["side"]] += 1
    return {
        pid: "right" if c["person_right"] >= c["person_left"] else "left"
        for pid, c in counts.items()
    }
