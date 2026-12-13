"""Unit tests for ml/src/stabiliser.py, the Python twin of the app's
recognition loop (plan 13.3). Run: ml/.venv/Scripts/python.exe -I -m
unittest discover -s ml/tests
"""

import sys
import unittest
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

import stabiliser as stab  # noqa: E402

LABELS = ["none", "hello", "yes"]
THRESHOLDS = {"hello": 0.8, "yes": 0.8}


def probs(label: str, p: float = 0.9) -> np.ndarray:
    out = np.full(len(LABELS), (1 - p) / (len(LABELS) - 1))
    out[LABELS.index(label)] = p
    return out


class StabiliserTest(unittest.TestCase):
    def run_ticks(self, labels, factor=1.0, p=0.9):
        st = stab.Stabiliser(LABELS, THRESHOLDS, factor=factor)
        return [e for k, l in enumerate(labels)
                if (e := st.on_tick(probs(l, p), k * 0.2)) is not None]

    def test_fires_after_three_ticks(self):
        events = self.run_ticks(["hello", "hello", "hello", "hello"])
        self.assertEqual([e[0] for e in events], ["hello"])

    def test_two_ticks_are_not_enough(self):
        self.assertEqual(self.run_ticks(["hello", "hello", "none", "hello"]), [])

    def test_same_sign_needs_a_pause(self):
        held = self.run_ticks(["hello"] * 12)
        self.assertEqual(len(held), 1)
        again = self.run_ticks(["hello"] * 3 + ["none"] * 3 + ["hello"] * 3)
        self.assertEqual(len(again), 2)

    def test_below_threshold_is_none(self):
        self.assertEqual(self.run_ticks(["hello"] * 5, p=0.75), [])

    def test_high_sensitivity_lowers_the_threshold(self):
        self.assertEqual(len(self.run_ticks(["hello"] * 5, factor=0.9, p=0.75)), 1)

    def test_no_hands_ticks_classify_nothing(self):
        n = 40
        feats = np.zeros((n, 2), dtype=np.float32)
        ok = np.ones(n, dtype=bool)
        has_hand = np.zeros(n, dtype=bool)
        has_hand[:12] = True
        ticks = stab.tick_windows(feats, ok, has_hand, 10.0, 16, stab.StabiliserSettings())
        classified = [i for i, _, nh in ticks if not nh]
        # Ticks sit on the 0.2 s grid after warm-up (frame 15); hands gone after
        # 1.1 s, so from 2.1 s nothing is classified.
        self.assertEqual(classified, [15, 16, 18, 20])

    def test_ticks_every_two_grid_frames_at_10_hz(self):
        n = 30
        ticks = stab.tick_windows(np.zeros((n, 2)), np.ones(n, bool), np.ones(n, bool),
                                  10.0, 16, stab.StabiliserSettings())
        self.assertEqual([i for i, _, _ in ticks], [15, 16, 18, 20, 22, 24, 26, 28])


if __name__ == "__main__":
    unittest.main()
