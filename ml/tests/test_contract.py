"""Tests for ml/src/contract.py (plan 4.2 and 4.4).

Run from the project root:
    ml/.venv/Scripts/python.exe -I -m unittest discover -s ml/tests -v
"""

from __future__ import annotations

import math
import sys
import unittest
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

import contract  # noqa: E402

POSE = {"nose": [0.5, 0.2, 1.0], "l_shoulder": [0.7, 0.4, 1.0],
        "r_shoulder": [0.3, 0.4, 1.0]}


def hand(side: str, wrist_x: float, wrist_y: float = 0.5, score: float = 1.0) -> dict:
    lm = [[wrist_x, wrist_y, 0.0] for _ in range(21)]
    lm[contract.MIDDLE_MCP] = [wrist_x, wrist_y - 0.1, 0.0]
    lm[8] = [wrist_x + 0.02, wrist_y - 0.15, 0.0]
    return {"side": side, "score": score, "lm": lm}


def frame(t_ms: int, hands: list[dict], pose: dict | None = POSE) -> dict:
    return {"t_ms": t_ms, "hands": hands, "pose": pose}


class ResampleTest(unittest.TestCase):
    def test_grid_step_and_sample_and_hold(self):
        frames = [frame(0, []), frame(70, [hand("person_right", 0.4)]), frame(250, [])]
        grid = contract.resample(frames, fps=10)
        self.assertEqual(len(grid), 3)  # t = 0, 100, 200 ms
        self.assertEqual(grid[0].hands, [])
        self.assertEqual(len(grid[1].hands), 1)  # frame at 70 ms held at 100 ms
        self.assertEqual(len(grid[2].hands), 1)  # still within the hold

    def test_hand_hold_runs_out_after_two_grid_frames(self):
        frames = [frame(0, [hand("person_right", 0.4)])] + [
            frame(t, []) for t in (100, 200, 300, 400)]
        grid = contract.resample(frames, fps=10)
        self.assertEqual([len(g.hands) for g in grid], [1, 1, 1, 0, 0])

    def test_pose_held_for_one_second_only(self):
        frames = [frame(0, [], POSE)] + [frame(t, [], None) for t in range(100, 1600, 100)]
        grid = contract.resample(frames, fps=10)
        self.assertIsNotNone(grid[10].pose)  # 1.0 s old
        self.assertIsNone(grid[11].pose)  # 1.1 s old


class FeatureTest(unittest.TestCase):
    def test_size_and_presence(self):
        g = contract.resample([frame(0, [hand("person_right", 0.4)])], fps=10)[0]
        f = contract.frame_features(g, contract.FeatureState(), 0.75, False)
        self.assertEqual(f.shape, (contract.FEATURE_SIZE,))
        self.assertEqual(f[44], 1.0)  # dominant slot present
        self.assertEqual(f[89], 0.0)  # other slot empty
        self.assertTrue(np.all(f[45:] == 0))

    def test_no_pose_gives_no_features(self):
        g = contract.resample([frame(0, [hand("person_right", 0.4)], None)], fps=10)[0]
        self.assertIsNone(contract.frame_features(g, contract.FeatureState(), 0.75, False))

    def test_shape_is_scale_invariant(self):
        a = contract.resample([frame(0, [hand("person_right", 0.4)])], fps=10)[0]
        big = hand("person_right", 0.4)
        big["lm"] = [[0.4 + (x - 0.4) * 2, 0.5 + (y - 0.5) * 2, z] for x, y, z in big["lm"]]
        b = contract.resample([frame(0, [big])], fps=10)[0]
        fa = contract.frame_features(a, contract.FeatureState(), 0.75, False)
        fb = contract.frame_features(b, contract.FeatureState(), 0.75, False)
        np.testing.assert_allclose(fa[:42], fb[:42], atol=1e-6)

    def test_location_relative_to_shoulders(self):
        g = contract.resample([frame(0, [hand("person_right", 0.5, 0.4)])], fps=10)[0]
        f = contract.frame_features(g, contract.FeatureState(), 0.75, False)
        # wrist at the shoulder midpoint: location (0, 0)
        np.testing.assert_allclose(f[42:44], [0.0, 0.0], atol=1e-6)

    def test_left_handed_mirror_puts_dominant_hand_in_first_slot(self):
        g = contract.resample([frame(0, [hand("person_left", 0.6)])], fps=10)[0]
        f = contract.frame_features(g, contract.FeatureState(), 0.75, True)
        self.assertEqual(f[44], 1.0)
        self.assertEqual(f[89], 0.0)

    def test_mirrored_left_hander_matches_right_hander(self):
        right = contract.resample([frame(0, [hand("person_right", 0.4)])], fps=10)[0]
        mirrored = hand("person_left", 0.6)
        mirrored["lm"] = [[1.0 - x, y, z] for x, y, z in hand("person_right", 0.4)["lm"]]
        left = contract.resample([frame(0, [mirrored])], fps=10)[0]
        fr = contract.frame_features(right, contract.FeatureState(), 0.75, False)
        fl = contract.frame_features(left, contract.FeatureState(), 0.75, True)
        np.testing.assert_allclose(fr, fl, atol=1e-6)

    def test_rule_b_unsure_single_hand_uses_previous_wrist(self):
        state = contract.FeatureState()
        first = contract.resample([frame(0, [hand("person_left", 0.7)])], fps=10)[0]
        contract.frame_features(first, state, 0.75, False)  # non-dominant slot
        unsure = contract.resample([frame(0, [hand("person_right", 0.69, score=0.5)])], fps=10)[0]
        f = contract.frame_features(unsure, state, 0.75, False)
        self.assertEqual(f[44], 0.0)
        self.assertEqual(f[89], 1.0)

    def test_rule_d_two_same_labels_smaller_x_is_dominant(self):
        g = contract.resample([frame(0, [hand("person_left", 0.7), hand("person_left", 0.3)])], fps=10)[0]
        f = contract.frame_features(g, contract.FeatureState(), 0.75, False)
        # dominant slot holds the hand at x = 0.3: its location is left of centre
        self.assertLess(f[42], 0.0)
        self.assertGreater(f[45 + 42], 0.0)

    def test_edge_on_palm_is_clamped(self):
        flat = hand("person_right", 0.4)
        flat["lm"] = [[0.4, 0.5, 0.0]] * 21
        g = contract.resample([frame(0, [flat])], fps=10)[0]
        f = contract.frame_features(g, contract.FeatureState(), 0.75, False)
        self.assertTrue(np.all(np.isfinite(f)))

    def test_can_classify_needs_pose(self):
        grid = contract.resample([frame(0, [], None)], fps=10)
        self.assertFalse(contract.can_classify(grid, 0.75))
        grid = contract.resample([frame(0, [], POSE)], fps=10)
        self.assertTrue(contract.can_classify(grid, 0.75))
        self.assertTrue(math.isfinite(grid[0].pose_age_s))


if __name__ == "__main__":
    unittest.main()
