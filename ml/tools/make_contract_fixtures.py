"""Write the contract parity fixture for the Dart tests (plan 13.6).

Real ISLR clips (one left-handed signer among them) plus hand-made edge
cases, each with the features Python computes for every grid frame. The
Dart test feeds the same frames through GridSampler and FeatureExtractor
and must match within 1e-4.

Usage, from the project root:
    ml/.venv/Scripts/python.exe -I ml/tools/make_contract_fixtures.py
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "ml" / "src"))

import contract  # noqa: E402
import islr  # noqa: E402

OUT = ROOT / "signvoice" / "test" / "fixtures" / "contract_parity.json"
FPS = 10.0
IMAGE_W, IMAGE_H = 480, 640


def rounded(frames: list[dict]) -> list[dict]:
    """Clip-file rounding (plan 4.3), so both sides read the same numbers."""
    out = []
    for f in frames:
        out.append({
            "t_ms": int(f["t_ms"]),
            "hands": [{
                "side": h["side"],
                "score": round(h["score"], 5),
                "lm": [[round(v, 5) for v in p] for p in h["lm"]],
            } for h in f["hands"]],
            "pose": None if f["pose"] is None else {
                k: [round(v, 5) for v in p] for k, p in f["pose"].items()},
        })
    return out


def hand(side: str, x: float, y: float, score: float = 0.97) -> dict:
    lm = [[x + 0.01 * (i % 5), y - 0.012 * (i // 4), -0.01 * i] for i in range(21)]
    return {"side": side, "score": score, "lm": lm}


POSE = {"nose": [0.5, 0.25, 0.99], "l_shoulder": [0.72, 0.45, 0.98],
        "r_shoulder": [0.28, 0.46, 0.97]}


def edge_cases() -> list[dict]:
    frames = []
    t = 0
    # uneven frame spacing, pose every second frame (as Kotlin sends it)
    for i, gap in enumerate([0, 73, 61, 95, 40, 120, 66, 81]):
        t += gap
        frames.append({"t_ms": t, "hands": [hand("person_right", 0.35, 0.6)],
                       "pose": POSE if i % 2 == 0 else None})
    # two hands with the same label (rule c then d)
    for gap in (70, 70):
        t += gap
        frames.append({"t_ms": t, "hands": [hand("person_left", 0.66, 0.55),
                                            hand("person_left", 0.32, 0.58)],
                       "pose": None})
    # one unsure hand (rule c by nearest previous wrist)
    t += 90
    frames.append({"t_ms": t, "hands": [hand("person_right", 0.64, 0.56, 0.5)],
                   "pose": POSE})
    # hands gone: hold for two grid frames, then empty
    for gap in (100, 100, 100, 100):
        t += gap
        frames.append({"t_ms": t, "hands": [], "pose": None})
    # no pose for over a second: no features
    for gap in (300, 300, 300, 300):
        t += gap
        frames.append({"t_ms": t, "hands": [hand("person_right", 0.4, 0.6)], "pose": None})
    # pose back, edge-on palm (clamped)
    flat = hand("person_right", 0.4, 0.6)
    flat["lm"] = [[0.4, 0.6, 0.0]] * 21
    t += 100
    frames.append({"t_ms": t, "hands": [flat], "pose": POSE})
    return frames


def case(name: str, frames: list[dict], left_handed: bool) -> dict:
    frames = rounded(frames)
    grid = contract.resample(frames, FPS)
    state = contract.FeatureState()
    feats = []
    for g in grid:
        f = contract.frame_features(g, state, IMAGE_W / IMAGE_H, left_handed)
        feats.append(None if f is None else [round(float(v), 6) for v in f])
    return {"name": name, "left_handed": left_handed, "image_w": IMAGE_W,
            "image_h": IMAGE_H, "frames": frames, "grid_features": feats}


def main() -> int:
    rows = islr.read_index()
    ours = [r for r in rows if r["sign"] in islr.SIGN_IDS]
    clips = {}
    picked = []
    for sign in ("hello", "thankyou", "sick", "bye"):
        r = next(r for r in ours if r["sign"] == sign)
        picked.append(r)
    lefty = next(r for r in ours if r["participant_id"] == "16069" and r["sign"] == "water")
    picked.append(lefty)
    for r in picked:
        clips[r["path"]] = islr.load_frames(islr.ROOT / r["path"])
    dominant = islr.dominant_hands(picked, clips)
    dominant["16069"] = "left"  # left-handed in the full dataset (train_islr log)
    cases = [case("edge_cases", edge_cases(), False),
             case("edge_cases_left", edge_cases(), True)]
    for r in picked:
        cases.append(case(f"islr_{r['sign']}_{r['participant_id']}",
                          clips[r["path"]], dominant[r["participant_id"]] == "left"))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps({"fps": FPS, "tolerance": 1e-4, "cases": cases},
                              separators=(",", ":")) + "\n", encoding="utf-8")
    print(f"{OUT}: {len(cases)} cases, {OUT.stat().st_size // 1024} KB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
