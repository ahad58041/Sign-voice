"""Fixtures for the engine parity test (host) and the on-phone tests (13.6).

Writes:
  signvoice/test/fixtures/engine_parity.json   (committed, host test)
      ISLR clips padded with rest, one with a long hand gap, plus the
      shipped model's output for every tick in order and the events the
      Python twin of the engine (ml/src/stabiliser.py) reports. The Dart
      test feeds the frames to RecognitionEngine with a classifier that
      returns those outputs in order: same number of ticks, same events.
  ml/data/external/device-fixtures/model_parity.json   (phone, git-ignored)
      20 feature windows and the shipped TFLite model's output for each.
  ml/data/external/device-fixtures/replay.json         (phone, git-ignored)
      Test-signer sign clips (10 per sign) with the centred-window index,
      Python's TFLite output there and the events Python expects.

tools/push-fixtures.ps1 copies the device fixtures to the phone.

Usage, from the project root:
    ml/.venv/Scripts/python.exe -I ml/tools/make_device_fixtures.py
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "ml" / "src"))
sys.path.insert(0, str(ROOT / "ml" / "tools"))

import contract  # noqa: E402
import islr  # noqa: E402
import stabiliser as stab  # noqa: E402
import train_islr as T  # noqa: E402
from make_contract_fixtures import rounded  # noqa: E402

MODEL = ROOT / "signvoice" / "assets" / "models"
HOST_OUT = ROOT / "signvoice" / "test" / "fixtures" / "engine_parity.json"
DEVICE_OUT = ROOT / "ml" / "data" / "external" / "device-fixtures"
PER_SIGN = 10


class Tflite:
    def __init__(self, path: Path) -> None:
        import tensorflow as tf

        self.it = tf.lite.Interpreter(model_path=str(path))
        self.it.allocate_tensors()
        self.inp = self.it.get_input_details()[0]["index"]
        self.out = self.it.get_output_details()[0]["index"]

    def __call__(self, windows: np.ndarray) -> np.ndarray:
        res = []
        for w in windows:
            self.it.set_tensor(self.inp, w[None].astype(np.float32))
            self.it.invoke()
            res.append(self.it.get_tensor(self.out)[0].copy())
        return np.stack(res)


def padded_rounded(frames: list[dict]) -> tuple[list[dict], float, float]:
    span = T.WINDOW / T.FPS
    seq, start, end = T.padded(frames, span, span)
    return rounded(seq), start, end


def grid_of(frames: list[dict], lefty: bool):
    grid = contract.resample(frames, T.FPS)
    feats, ok = contract.sequence_features(grid, T.ASPECT, lefty)
    has_hand = np.array([bool(g.hands) for g in grid])
    return grid, feats, ok, has_hand


def run(frames, lefty, model, thresholds):
    """Ticks, per-tick outputs and events, as recognition_engine.dart."""
    _, feats, ok, has_hand = grid_of(frames, lefty)
    settings = stab.StabiliserSettings()
    ticks = stab.tick_windows(feats, ok, has_hand, T.FPS, T.WINDOW, settings)
    idx = [i for i, _, nh in ticks if not nh]
    probs = model(np.stack([feats[i - T.WINDOW + 1:i + 1] for i in idx])) if idx else []
    st = stab.Stabiliser(T.LABELS, thresholds, settings)
    by = dict(zip(idx, probs))
    events = []
    for i, t, nh in ticks:
        if nh:
            st.reset_streak()
            continue
        e = st.on_tick(by[i], t)
        if e is not None:
            events.append([e[0], round(t, 6)])
    return feats, ok, [p.tolist() for p in probs], events


def with_gap(frames: list[dict], at_s: float, gap_s: float) -> list[dict]:
    """Removes the hands for gap_s seconds from at_s (rule 5, no hands)."""
    out = []
    for f in frames:
        t = f["t_ms"] / 1000.0
        out.append({**f, "hands": []} if at_s <= t < at_s + gap_s else f)
    return out


def main() -> int:
    info = json.loads((MODEL / "model_info.json").read_text(encoding="utf-8"))
    thresholds = info["thresholds"]
    model = Tflite(MODEL / "signs.tflite")
    clips, dominant, by_split, _, _ = T.prepare(T.COPIES)
    test = [r for r in by_split["test"] if r["sign"] in islr.SIGN_IDS and clips[r["path"]]]
    rng = np.random.default_rng(T.SEED)

    # ---- host: engine parity
    cases = []
    picks = [next(r for r in test if islr.SIGN_IDS[r["sign"]] == s)
             for s in ("hello", "please", "no")]
    for n, r in enumerate(picks):
        lefty = dominant[r["participant_id"]] == "left"
        frames, start, end = padded_rounded(clips[r["path"]])
        if n == 2:
            frames = with_gap(frames, start + 0.1, 1.3)
        _, _, probs, events = run(frames, lefty, model, thresholds)
        cases.append({"name": f"{islr.SIGN_IDS[r['sign']]}_{r['participant_id']}"
                              + ("_gap" if n == 2 else ""),
                      "left_handed": lefty, "image_w": islr.ISLR_IMAGE_W,
                      "image_h": islr.ISLR_IMAGE_H, "frames": frames,
                      "tick_outputs": [[round(v, 7) for v in p] for p in probs],
                      "events": events})
    # Two clips back to back: the repeat and gap rules across signs.
    r1, r2 = picks[0], next(r for r in test if r["sign"] == picks[0]["sign"]
                            and r["path"] != picks[0]["path"]
                            and dominant[r["participant_id"]]
                            == dominant[picks[0]["participant_id"]])
    a, _, _ = padded_rounded(clips[r1["path"]])
    b, _, _ = padded_rounded(clips[r2["path"]])
    shift = a[-1]["t_ms"] + 33
    joined = a + [{**f, "t_ms": f["t_ms"] + shift} for f in b]
    lefty = dominant[r1["participant_id"]] == "left"
    _, _, probs, events = run(joined, lefty, model, thresholds)
    cases.append({"name": "hello_twice", "left_handed": lefty,
                  "image_w": islr.ISLR_IMAGE_W, "image_h": islr.ISLR_IMAGE_H,
                  "frames": joined, "tick_outputs": [[round(v, 7) for v in p] for p in probs],
                  "events": events})
    HOST_OUT.write_text(json.dumps({"model_info": "signvoice/assets/models/model_info.json",
                                    "cases": cases}, separators=(",", ":")) + "\n",
                        encoding="utf-8")
    print(f"{HOST_OUT}: {len(cases)} cases, {HOST_OUT.stat().st_size // 1024} KB")

    # ---- phone: replay clips (10 per sign) and model parity windows
    DEVICE_OUT.mkdir(parents=True, exist_ok=True)
    replay, windows = [], []
    for sign in T.LABELS[1:]:
        rows = [r for r in test if islr.SIGN_IDS[r["sign"]] == sign]
        for r in rng.permutation(len(rows))[:PER_SIGN]:
            r = rows[r]
            lefty = dominant[r["participant_id"]] == "left"
            frames, start, end = padded_rounded(clips[r["path"]])
            feats, ok, _, events = run(frames, lefty, model, thresholds)
            mid = int(round((start + end) / 2 * T.FPS))
            s = max(0, min(mid - T.WINDOW // 2, len(feats) - T.WINDOW))
            centre = None
            if ok[s + T.WINDOW - 1]:
                w = feats[s:s + T.WINDOW]
                centre = model(w[None])[0].tolist()
                windows.append((sign, w))
            replay.append({"name": f"{sign}_{r['participant_id']}_{Path(r['path']).stem}",
                           "label": sign, "left_handed": lefty,
                           "image_w": islr.ISLR_IMAGE_W, "image_h": islr.ISLR_IMAGE_H,
                           "frames": frames, "centre_end": s + T.WINDOW - 1,
                           "centre_output": centre, "events": events})
    (DEVICE_OUT / "replay.json").write_text(
        json.dumps({"thresholds": thresholds, "clips": replay}, separators=(",", ":")) + "\n",
        encoding="utf-8")
    pick = [windows[i] for i in rng.permutation(len(windows))[:20]]
    parity = [{"label": s, "window": [[round(float(v), 7) for v in row] for row in w],
               "output": model(w[None])[0].tolist()} for s, w in pick]
    (DEVICE_OUT / "model_parity.json").write_text(
        json.dumps({"tolerance": 1e-3, "cases": parity}, separators=(",", ":")) + "\n",
        encoding="utf-8")
    for f in sorted(DEVICE_OUT.iterdir()):
        print(f"{f}: {f.stat().st_size // 1024} KB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
