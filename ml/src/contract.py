"""Landmark contract shared with the Dart app (plan 4.2 and 4.4).

Python and Dart implement these rules line by line; parity tests prove they
agree (plan 13.6). Input frames use the clip format of plan 4.3:

    {"t_ms": int,
     "hands": [{"side": "person_right" | "person_left", "score": float,
                "lm": [[x, y, z] * 21]}],
     "pose": None | {"nose": [x, y, v], "l_shoulder": [...],
                     "r_shoulder": [...]}}

Coordinates are MediaPipe's, normalised to [0, 1] by image width and height
separately, in the upright unmirrored canonical frame (plan 4.1).
"""

from __future__ import annotations

import math
from dataclasses import dataclass, field

import numpy as np

CONTRACT_VERSION = 1
FEATURE_VERSION = 1
FEATURES_PER_HAND = 45
FEATURE_SIZE = 2 * FEATURES_PER_HAND  # 90 for feature version 1

# Plan 4.2: a hand slot is held for at most 2 grid frames, a pose for 1 s.
HAND_HOLD_FRAMES = 2
POSE_HOLD_S = 1.0
# Plan 4.4 guards: palm size and shoulder width are clamped before dividing.
MIN_SCALE = 0.02
# Plan 4.4 step 3b: a lone hand is placed by its side label only when sure.
SIDE_SCORE_MIN = 0.8
WRIST = 0
MIDDLE_MCP = 9


@dataclass
class GridFrame:
    """One frame on the fixed time grid after sample and hold (plan 4.2)."""

    hands: list[dict]
    pose: dict | None
    pose_age_s: float  # 0 for a fresh pose; inf when there is none


def resample(frames: list[dict], fps: float) -> list[GridFrame]:
    """Sample and hold onto a grid with step 1/fps (plan 4.2).

    Each grid frame takes the most recent processed frame at or before its
    time. Hands are held for HAND_HOLD_FRAMES grid frames, poses for
    POSE_HOLD_S seconds; nothing is interpolated.
    """
    if not frames:
        return []
    step_ms = 1000.0 / fps
    end_ms = frames[-1]["t_ms"]
    grid: list[GridFrame] = []
    source = 0
    last_hands: list[dict] = []
    hands_age = math.inf  # grid frames since the hands were last seen
    last_pose: dict | None = None
    pose_t_ms = -math.inf
    n = int(math.floor(end_ms / step_ms)) + 1
    for i in range(n):
        t = i * step_ms
        fresh = None
        while source < len(frames) and frames[source]["t_ms"] <= t + 1e-6:
            fresh = frames[source]
            source += 1
            if fresh.get("pose") is not None:
                last_pose = fresh["pose"]
                pose_t_ms = fresh["t_ms"]
        if fresh is not None and fresh["hands"]:
            last_hands = fresh["hands"]
            hands_age = 0
        elif fresh is not None:
            # A processed frame without hands: the slots empty once the hold
            # runs out.
            hands_age += 1
        else:
            hands_age += 1
        hands = last_hands if hands_age <= HAND_HOLD_FRAMES else []
        pose_age = (t - pose_t_ms) / 1000.0 if last_pose is not None else math.inf
        pose = last_pose if pose_age <= POSE_HOLD_S else None
        grid.append(GridFrame(hands=hands, pose=pose, pose_age_s=pose_age))
    return grid


def shoulder_anchor(pose: dict | None, aspect: float) -> tuple[float, float, float] | None:
    """Shoulder midpoint (x, y) and width, x scaled by aspect; None if unusable."""
    if pose is None:
        return None
    lx, ly = pose["l_shoulder"][0] * aspect, pose["l_shoulder"][1]
    rx, ry = pose["r_shoulder"][0] * aspect, pose["r_shoulder"][1]
    width = math.hypot(lx - rx, ly - ry)
    if width < MIN_SCALE:
        return None  # counts as "no pose" (plan 4.4 guards)
    return (lx + rx) / 2.0, (ly + ry) / 2.0, width


def can_classify(window: list[GridFrame], aspect: float) -> bool:
    """Plan 4.2 canClassify: newest frame has a usable pose."""
    return bool(window) and shoulder_anchor(window[-1].pose, aspect) is not None


@dataclass
class FeatureState:
    """Slot memory across grid frames for rule 3c (plan 4.4)."""

    prev_wrists: list[tuple[float, float] | None] = field(
        default_factory=lambda: [None, None],
    )


def _canonical_hand(hand: dict, aspect: float, left_handed: bool) -> tuple[np.ndarray, str, float]:
    lm = np.asarray(hand["lm"], dtype=np.float64).copy()
    lm[:, 0] *= aspect
    lm[:, 2] *= aspect
    side = hand["side"]
    if left_handed:
        lm[:, 0] = aspect - lm[:, 0]
        side = "person_left" if side == "person_right" else "person_right"
    return lm, side, float(hand.get("score", 1.0))


def _assign_slots(
    hands: list[tuple[np.ndarray, str, float]],
    state: FeatureState,
    mid_x: float | None,
) -> list[np.ndarray | None]:
    """Plan 4.4 step 3: returns [dominant, non-dominant] landmark arrays."""
    slots: list[np.ndarray | None] = [None, None]
    if not hands:
        return slots
    prev = state.prev_wrists
    have_prev = prev[0] is not None or prev[1] is not None

    def dist(lm: np.ndarray, p: tuple[float, float] | None) -> float:
        if p is None:
            return math.inf
        return math.hypot(lm[WRIST, 0] - p[0], lm[WRIST, 1] - p[1])

    if len(hands) == 2 and hands[0][1] != hands[1][1]:  # rule a
        for lm, side, _ in hands:
            slots[0 if side == "person_right" else 1] = lm
        return slots
    if len(hands) == 1 and hands[0][2] >= SIDE_SCORE_MIN:  # rule b
        lm, side, _ = hands[0]
        slots[0 if side == "person_right" else 1] = lm
        return slots
    if have_prev:  # rule c
        if len(hands) == 1:
            lm = hands[0][0]
            d0, d1 = dist(lm, prev[0]), dist(lm, prev[1])
            slots[0 if d0 <= d1 else 1] = lm
            return slots
        a, b = hands[0][0], hands[1][0]
        keep = dist(a, prev[0]) + dist(b, prev[1])
        swap = dist(b, prev[0]) + dist(a, prev[1])
        if keep < swap or (keep == swap and a[WRIST, 0] <= b[WRIST, 0]):
            return [a, b]
        return [b, a]
    # rule d: no previous frame
    if len(hands) == 1:
        lm = hands[0][0]
        if mid_x is None or lm[WRIST, 0] < mid_x:
            slots[0] = lm
        else:
            slots[1] = lm
        return slots
    a, b = hands[0][0], hands[1][0]
    return [a, b] if a[WRIST, 0] <= b[WRIST, 0] else [b, a]


def _hand_features(lm: np.ndarray, anchor: tuple[float, float, float]) -> np.ndarray:
    wrist = lm[WRIST]
    palm = float(np.linalg.norm(lm[MIDDLE_MCP] - wrist))  # 3D (plan 4.4 step 4)
    palm = max(palm, MIN_SCALE)
    shape = (lm[:, :2] - wrist[:2]) / palm
    mid_x, mid_y, width = anchor
    location = np.array([(wrist[0] - mid_x) / width, (wrist[1] - mid_y) / width])
    return np.concatenate([shape.reshape(-1), location, [1.0]])


def frame_features(
    frame: GridFrame,
    state: FeatureState,
    aspect: float,
    left_handed: bool,
) -> np.ndarray | None:
    """90 features for one grid frame (plan 4.4); None when there is no pose."""
    pose = frame.pose
    if pose is not None and left_handed:
        # Mirror the pose too, and swap its sides, so anchors stay consistent.
        pose = {
            "nose": [1.0 - pose["nose"][0], *pose["nose"][1:]],
            "l_shoulder": [1.0 - pose["r_shoulder"][0], *pose["r_shoulder"][1:]],
            "r_shoulder": [1.0 - pose["l_shoulder"][0], *pose["l_shoulder"][1:]],
        }
    anchor = shoulder_anchor(pose, aspect)
    hands = [_canonical_hand(h, aspect, left_handed) for h in frame.hands]
    slots = _assign_slots(hands, state, anchor[0] if anchor else None)
    state.prev_wrists = [
        (s[WRIST, 0], s[WRIST, 1]) if s is not None else None for s in slots
    ]
    if anchor is None:
        return None
    out = np.zeros(FEATURE_SIZE, dtype=np.float32)
    for i, lm in enumerate(slots):
        if lm is not None:
            start = i * FEATURES_PER_HAND
            out[start:start + FEATURES_PER_HAND] = _hand_features(lm, anchor)
    return out


def sequence_features(
    grid: list[GridFrame],
    aspect: float,
    left_handed: bool,
) -> tuple[np.ndarray, np.ndarray]:
    """Features for every grid frame and a mask of frames with a usable pose."""
    state = FeatureState()
    feats = np.zeros((len(grid), FEATURE_SIZE), dtype=np.float32)
    ok = np.zeros(len(grid), dtype=bool)
    for i, frame in enumerate(grid):
        f = frame_features(frame, state, aspect, left_handed)
        if f is not None:
            feats[i] = f
            ok[i] = True
    return feats, ok
