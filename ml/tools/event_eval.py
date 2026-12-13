"""Event-level evaluation on unseen signers (plan 12.4, Gate 4 risk check).

The window scores of ml/reports/eval-2026-12-06.md take one window per
clip. The app instead classifies every 0.2 s and reports a sign only after
the stabiliser agrees for several ticks (plan 13.3). This replays each
test-signer clip, padded with 1.6 s of rest before and after as in
training, through the same loop (ml/src/stabiliser.py, the twin of
recognition_engine.dart) and counts the events the app would show.

The model is the development model: same settings and seed as the shipped
one, trained without the validation and test signers (train_islr.py
without --ship). It is cached in ml/data/external/ (git-ignored).

Usage, from the project root:
    ml/.venv/Scripts/python.exe -I ml/tools/event_eval.py
"""

from __future__ import annotations

import json
import sys
from collections import Counter
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "ml" / "src"))

import contract  # noqa: E402
import islr  # noqa: E402
import stabiliser as stab  # noqa: E402
import train_islr as T  # noqa: E402

MODEL_CACHE = ROOT / "ml" / "data" / "external" / "dev-model.keras"
OUT = ROOT / "ml" / "reports" / "event-eval-2026-12-12.json"
SENSITIVITY = {"high": 0.9, "normal": 1.0, "low": 1.1}
TRACKED = 0.5  # share of the sign's frames with a hand, for the "tracked" subset


def dev_model(tx, ty, vx, vy):
    import tensorflow as tf

    if MODEL_CACHE.exists():
        return tf.keras.models.load_model(MODEL_CACHE)
    model, epochs = T.fit(tx, ty, vx, vy, T.VARIANT, verbose=0)
    print(f"development model: {epochs} epochs", flush=True)
    model.save(MODEL_CACHE)
    return model


def sequences(rows, clips, dominant):
    """Padded grid features per clip, as the app would see them."""
    span = T.WINDOW / T.FPS
    out = []
    for r in rows:
        frames = clips[r["path"]]
        if not frames:
            continue
        seq, _, _ = T.padded(frames, span, span)
        grid = contract.resample(seq, T.FPS)
        lefty = dominant[r["participant_id"]] == "left"
        feats, ok = contract.sequence_features(grid, T.ASPECT, lefty)
        has_hand = np.array([bool(g.hands) for g in grid])
        hand_share = float(np.mean([bool(f["hands"]) for f in frames]))
        label = islr.SIGN_IDS.get(r["sign"], "none")
        ticks = stab.tick_windows(feats, ok, has_hand, T.FPS, T.WINDOW,
                                  stab.StabiliserSettings())
        out.append({"label": label, "feats": feats, "ticks": ticks,
                    "hand_share": hand_share, "seconds": len(grid) / T.FPS})
    return out


def predict_all(model, seqs):
    windows, owners = [], []
    for k, s in enumerate(seqs):
        for i, _, nh in s["ticks"]:
            if not nh:
                windows.append(s["feats"][i - T.WINDOW + 1:i + 1])
                owners.append((k, i))
    probs = model.predict(np.stack(windows), batch_size=1024, verbose=0)
    per = [dict() for _ in seqs]
    for (k, i), p in zip(owners, probs):
        per[k][i] = p
    return per


def events_for(seq, probs, thresholds, factor):
    st = stab.Stabiliser(T.LABELS, thresholds, factor=factor)
    events = []
    for i, t, nh in seq["ticks"]:
        if nh:
            st.reset_streak()
            continue
        e = st.on_tick(probs[i], t)
        if e is not None:
            events.append(e[0])
    return events


def score(seqs, probs, thresholds, factor, subset=None):
    per_sign: dict[str, list[int]] = {}
    wrong = Counter()
    false_events, none_clips, none_seconds = 0, 0, 0.0
    for s, p in zip(seqs, probs):
        if subset is not None and not subset(s):
            continue
        ev = events_for(s, p, thresholds, factor)
        if s["label"] == "none":
            none_clips += 1
            none_seconds += s["seconds"]
            false_events += len(ev)
            continue
        ok = s["label"] in ev and all(e == s["label"] for e in ev)
        per_sign.setdefault(s["label"], []).append(int(ok))
        for e in ev:
            if e != s["label"]:
                wrong[f"{s['label']}->{e}"] += 1
    acc = {k: float(np.mean(v)) for k, v in sorted(per_sign.items())}
    return {
        "per_sign": acc,
        "clips": {k: len(v) for k, v in sorted(per_sign.items())},
        "mean": float(np.mean(list(acc.values()))) if acc else None,
        "wrong_sign_events": dict(wrong.most_common()),
        "other_sign_clips": none_clips,
        "false_events_on_other_signs": false_events,
        "false_events_per_minute_of_other_signs":
            (false_events / (none_seconds / 60.0)) if none_seconds else None,
    }


def main() -> int:
    clips, dominant, by_split, _, (tx, ty, vx, vy) = T.prepare(T.COPIES)
    model = dev_model(tx, ty, vx, vy)
    thresholds = T.thresholds_from(model.predict(vx, verbose=0), vy)
    shipped = json.loads((ROOT / "signvoice" / "assets" / "models" /
                          "model_info.json").read_text(encoding="utf-8"))["thresholds"]
    print("thresholds", thresholds, "same as shipped:", thresholds == shipped, flush=True)

    result = {"model": "development (train signers only, seed 7, base, 6 copies)",
              "thresholds": shipped, "tracked_rule": f"hand in >= {TRACKED:.0%} of the clip's frames"}
    for split in ("val", "test"):
        seqs = sequences(by_split[split], clips, dominant)
        probs = predict_all(model, seqs)
        signs = [s for s in seqs if s["label"] != "none"]
        tracked = sum(s["hand_share"] >= TRACKED for s in signs)
        result[split] = {"sign_clips": len(signs), "tracked_sign_clips": tracked}
        for name, factor in SENSITIVITY.items():
            result[split][name] = score(seqs, probs, shipped, factor)
            result[split][name + "_tracked"] = score(
                seqs, probs, shipped, factor, lambda s: s["hand_share"] >= TRACKED)
        n = result[split]["normal"]
        print(f"{split}: event accuracy {n['mean']:.3f}, tracked "
              f"{result[split]['normal_tracked']['mean']:.3f} "
              f"({tracked}/{len(signs)} clips), false events "
              f"{n['false_events_on_other_signs']} on {n['other_sign_clips']} other-sign clips",
              flush=True)
    OUT.write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    print("wrote", OUT)
    return 0


if __name__ == "__main__":
    sys.exit(main())
