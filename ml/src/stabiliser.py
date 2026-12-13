"""Python twin of the app's recognition loop (plan 13.3), for event-level
evaluation on the laptop.

Mirrors signvoice/lib/features/recognition/domain/recognition_engine.dart
(ticks, warm-up, canClassify, the no-hands rule) and
prediction_stabiliser.dart (streak, gap, repeat rule) line by line. The
model is called once per tick on the newest WINDOW grid features, exactly
as the app does. Change both sides together; ml/tests/test_stabiliser.py
pins the behaviour.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import Callable

import numpy as np

EPS = 1e-9


@dataclass
class StabiliserSettings:
    tick_s: float = 0.2
    streak: int = 3
    gap_s: float = 0.5
    repeat_gap_s: float = 1.0
    no_hands_s: float = 1.0


@dataclass
class Stabiliser:
    """prediction_stabiliser.dart, plan 13.3."""

    labels: list[str]
    thresholds: dict[str, float]
    settings: StabiliserSettings = field(default_factory=StabiliserSettings)
    factor: float = 1.0  # Sensitivity: high 0.9, normal 1, low 1.1

    def __post_init__(self) -> None:
        self.reset()

    def reset(self) -> None:
        self.reset_streak()
        self.last_event: str | None = None
        self.last_event_s = float("-inf")

    def reset_streak(self) -> None:
        self.streak = 0
        self.previous = "none"
        self.none_since_last = True

    def on_tick(self, probs: np.ndarray, time_s: float) -> tuple[str, float] | None:
        top = int(np.argmax(probs))
        label = self.labels[top]
        candidate = "none"
        if label != "none":
            needed = min(self.thresholds[label] * self.factor, 0.99)
            if probs[top] >= needed:
                candidate = label
        self.streak = self.streak + 1 if candidate == self.previous else 1
        self.previous = candidate
        if candidate == "none":
            self.none_since_last = True
            return None
        s = self.settings
        since_last = time_s - self.last_event_s
        repeat_ok = candidate != self.last_event or (
            self.none_since_last and since_last >= s.repeat_gap_s - EPS)
        if self.streak >= s.streak and since_last >= s.gap_s - EPS and repeat_ok:
            self.last_event = candidate
            self.last_event_s = time_s
            self.none_since_last = False
            self.streak = 0
            return candidate, float(probs[top])
        return None


def tick_windows(
    feats: np.ndarray,
    ok: np.ndarray,
    has_hand: np.ndarray,
    fps: float,
    window: int,
    settings: StabiliserSettings,
) -> list[tuple[int, float, bool]]:
    """The ticks recognition_engine.dart would run, as (grid index, time,
    no_hands) in order. no_hands ticks reset the streak and classify nothing.
    """
    out = []
    next_tick = 0.0
    last_hand = 0.0
    for i in range(len(feats)):
        t = i / fps
        if has_hand[i]:
            last_hand = t
        no_hands = t - last_hand >= settings.no_hands_s - EPS
        if not ok[i] or i + 1 < window:
            if no_hands:
                out.append((i, t, True))  # resetStreak only
            continue
        if t < next_tick - EPS:
            if no_hands:
                out.append((i, t, True))
            continue
        next_tick = np.floor((t + EPS) / settings.tick_s) * settings.tick_s + settings.tick_s
        out.append((i, t, no_hands))
    return out


def run_events(
    feats: np.ndarray,
    ok: np.ndarray,
    has_hand: np.ndarray,
    predict: Callable[[np.ndarray], np.ndarray],
    stabiliser: Stabiliser,
    fps: float,
    window: int,
) -> list[tuple[str, float, float]]:
    """Events (label, confidence, time) for one grid sequence."""
    ticks = tick_windows(feats, ok, has_hand, fps, window, stabiliser.settings)
    idx = [i for i, _, nh in ticks if not nh]
    probs = predict(np.stack([feats[i - window + 1:i + 1] for i in idx])) if idx else []
    by_index = dict(zip(idx, probs))
    events = []
    for i, t, nh in ticks:
        if nh:
            stabiliser.reset_streak()
            continue
        e = stabiliser.on_tick(by_index[i], t)
        if e is not None:
            events.append((e[0], e[1], t))
    return events
