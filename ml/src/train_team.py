"""Fine-tune the ISLR model with the team's own clips (plan 12.0 and 12.1).

The ISLR-only model reaches about 0.68 event accuracy on new signers, and
some signs (Please for S02) fail live. The fix the plan names: add the
team's recordings from the capture screen (4 s clips, schema of
clip_record.dart) to the training data.

Steps:
1. Read every clip in ml/data/raw/<signer>/*.jsonl.
2. Trim each sign clip to the movement (plan 12.1, simplified: the span
   where the dominant wrist moves, between rest at both ends). "none"
   clips stay whole.
3. Hold out the last quarter of each signer's clips per sign (by recording
   time) as the team test set; it is never trained on in the development
   run.
4. Development run: ISLR train signers + team training clips (each team
   clip weighted by TEAM_COPIES augmented copies), early stopping on the
   ISLR validation signers plus the team validation clips. Score: event
   level on held-out team clips and on the ISLR test signers, against the
   current model.
5. With --ship: retrain on everything for the same number of epochs and
   export like train_islr.py, to ml/models/team-<date>/.

Usage, from the project root:
    ml/.venv/Scripts/python.exe -I ml/src/train_team.py [--ship]
"""

from __future__ import annotations

import datetime as dt
import json
import sys
from collections import Counter, defaultdict
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))

import contract  # noqa: E402
import islr  # noqa: E402
import stabiliser as stab  # noqa: E402
import train_islr as T  # noqa: E402

ML = Path(__file__).resolve().parents[1]
RAW = ML / "data" / "raw"
TEAM_COPIES = 12  # augmented copies per team clip (ISLR clips get 6)
HOLD_OUT = 0.25
MOVE_PER_S = 0.25  # wrist speed in shoulder widths per second that counts as moving
MARGIN_S = 0.2


# ------------------------------------------------------------------ clips

def read_team() -> list[dict]:
    clips = []
    for path in sorted(RAW.glob("S*/*.jsonl")):
        for n, line in enumerate(path.read_text(encoding="utf-8").splitlines()):
            if line.strip():
                c = json.loads(line)
                c["id"] = f"{path.stem}#{n}"
                clips.append(c)
    return clips


def _shoulder_width(frame: dict) -> float | None:
    p = frame.get("pose")
    if not p:
        return None
    (lx, ly, _), (rx, ry, _) = p["l_shoulder"], p["r_shoulder"]
    return float(np.hypot(lx - rx, ly - ry)) or None


def trim(frames: list[dict], left_handed: bool) -> list[dict]:
    """The moving part of a sign clip (plan 12.1, simplified).

    Speed of the fastest wrist, in shoulder widths per second; the sign runs
    from the first to the last frame above MOVE_PER_S, plus MARGIN_S. A clip
    without such frames is kept whole.
    """
    widths = [w for f in frames if (w := _shoulder_width(f))]
    scale = float(np.median(widths)) if widths else 0.25
    times = np.array([f["t_ms"] / 1000.0 for f in frames])
    moving = np.zeros(len(frames), dtype=bool)
    last: dict[int, tuple[float, float, float]] = {}
    for i, f in enumerate(frames):
        for k, h in enumerate(f["hands"]):
            x, y = h["lm"][0][0], h["lm"][0][1]
            key = 0 if h["side"] == "person_right" else 1
            if key in last:
                lt, lx, ly = last[key]
                dt_s = times[i] - lt
                if 0 < dt_s < 0.5 and np.hypot(x - lx, y - ly) / scale / dt_s > MOVE_PER_S:
                    moving[i] = True
            last[key] = (times[i], x, y)
    if not moving.any():
        return frames
    idx = np.flatnonzero(moving)
    start, end = times[idx[0]] - MARGIN_S, times[idx[-1]] + MARGIN_S
    kept = [f for f, t in zip(frames, times) if start <= t <= end]
    t0 = kept[0]["t_ms"]
    return [{**f, "t_ms": f["t_ms"] - t0} for f in kept]


def split_team(clips: list[dict]) -> tuple[list[dict], list[dict]]:
    groups = defaultdict(list)
    for c in clips:
        groups[(c["signer"], c["sign"])].append(c)
    train, test = [], []
    for key in sorted(groups):
        g = sorted(groups[key], key=lambda c: (c["recorded_at"], c["id"]))
        n_test = max(1, int(round(len(g) * HOLD_OUT))) if len(g) >= 4 else 0
        train += g[:len(g) - n_test]
        test += g[len(g) - n_test:]
    return train, test


def team_windows(clips, rng, copies):
    xs, ys = [], []
    for c in clips:
        lefty = c.get("dominant_hand") == "left"
        label = T.LABELS.index(c["sign"])
        frames = trim(c["frames"], lefty) if label else c["frames"]
        # augment and clip_windows read T.ASPECT: use the clip's own camera.
        old, T.ASPECT = T.ASPECT, c["image_w"] / c["image_h"]
        try:
            for _ in range(copies):
                f = T.augment(frames, rng)
                if not f:
                    continue
                for x, y in T.clip_windows(f, label, lefty, rng, 2, 1):
                    xs.append(x)
                    ys.append(y)
        finally:
            T.ASPECT = old
    return np.stack(xs).astype(np.float32), np.asarray(ys, dtype=np.int64)


# ------------------------------------------------------------ evaluation

def team_events(model_predict, clips, thresholds, factor=1.0):
    """Event accuracy on whole team clips (rest included), as the app runs."""
    per = defaultdict(list)
    false_events = 0
    for c in clips:
        lefty = c.get("dominant_hand") == "left"
        span = T.WINDOW / T.FPS
        seq, _, _ = T.padded(c["frames"], span, span)
        grid = contract.resample(seq, T.FPS)
        feats, ok = contract.sequence_features(grid, c["image_w"] / c["image_h"], lefty)
        has_hand = np.array([bool(g.hands) for g in grid])
        st = stab.Stabiliser(T.LABELS, thresholds, factor=factor)
        events = [e[0] for e in stab.run_events(feats, ok, has_hand, model_predict, st,
                                                T.FPS, T.WINDOW)]
        if c["sign"] == "none":
            false_events += len(events)
        else:
            per[c["sign"]].append(int(c["sign"] in events and all(e == c["sign"] for e in events)))
    acc = {k: float(np.mean(v)) for k, v in sorted(per.items())}
    return {"per_sign": acc, "clips": {k: len(v) for k, v in sorted(per.items())},
            "mean": float(np.mean(list(acc.values()))) if acc else None,
            "false_events_on_none_clips": false_events}


def tflite_predict(path: Path):
    import tensorflow as tf

    it = tf.lite.Interpreter(model_path=str(path))
    it.allocate_tensors()
    inp, out = it.get_input_details()[0]["index"], it.get_output_details()[0]["index"]

    def predict(windows):
        res = []
        for w in windows:
            it.set_tensor(inp, w[None].astype(np.float32))
            it.invoke()
            res.append(it.get_tensor(out)[0].copy())
        return np.stack(res)
    return predict


# ------------------------------------------------------------------- main

def main() -> int:
    import tensorflow as tf

    ship = "--ship" in sys.argv
    team = read_team()
    if not team:
        print(f"No team clips in {RAW}/S*/*.jsonl")
        return 1
    print("team clips:", Counter((c["signer"], c["sign"]) for c in team), flush=True)
    team_train, team_test = split_team(team)
    print(f"team train {len(team_train)}, team test {len(team_test)}", flush=True)

    clips, dominant, by_split, rng, (tx, ty, vx, vy) = T.prepare(T.COPIES)
    mx, my = team_windows(team_train, rng, TEAM_COPIES)
    print("team windows", mx.shape, Counter(my.tolist()), flush=True)
    train_x, train_y = np.concatenate([tx, mx]), np.concatenate([ty, my])

    model, epochs = T.fit(train_x, train_y, vx, vy, T.VARIANT, verbose=2)
    thresholds = T.thresholds_from(model.predict(vx, verbose=0), vy)
    print("thresholds", thresholds, flush=True)

    shipped_info = json.loads((ML.parent / "signvoice/assets/models/model_info.json")
                              .read_text(encoding="utf-8"))
    current = tflite_predict(ML.parent / "signvoice/assets/models/signs.tflite")
    new = lambda w: model.predict(w, verbose=0)  # noqa: E731
    report = {
        "team_test_current_model": team_events(current, team_test, shipped_info["thresholds"]),
        "team_test_new_model": team_events(new, team_test, thresholds),
    }
    # ISLR test signers, event level, so the gain is not paid for elsewhere.
    sys.path.insert(0, str(ML / "tools"))
    import event_eval as E  # noqa: E402

    seqs = E.sequences([r for r in by_split["test"]], clips, dominant)
    probs = E.predict_all(model, seqs)
    report["islr_test_new_model"] = E.score(seqs, probs, thresholds, 1.0)
    report["epochs"] = epochs
    report["thresholds"] = thresholds
    for k, v in report.items():
        print(k, json.dumps(v) if isinstance(v, dict) else v, flush=True)
    out = ML / "reports" / f"team-finetune-{dt.date.today().isoformat()}.json"
    out.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print("wrote", out, flush=True)

    if ship:
        everything = by_split["val"] + by_split["test"]
        ex, ey = T.build_set(everything, clips, dominant, rng, T.COPIES)
        hx, hy = team_windows(team_test, rng, TEAM_COPIES)
        all_x = np.concatenate([train_x, ex, hx])
        all_y = np.concatenate([train_y, ey, hy])
        tf.keras.utils.set_random_seed(T.SEED)
        counts = Counter(all_y.tolist())
        weights = {c: len(all_y) / (len(T.LABELS) * counts[c]) for c in counts}
        final = T.make_model(all_x, T.VARIANT)
        final.fit(all_x, T.one_hot(all_y), epochs=epochs, batch_size=128,
                  class_weight=weights, verbose=2)
        export(final, thresholds, report, shipped_info, len(team))
    return 0


def export(model, thresholds, report, base_info, team_clips) -> None:
    import tensorflow as tf

    stamp = dt.date.today().isoformat()
    out = ML / "models" / f"team-{stamp}"
    out.mkdir(parents=True, exist_ok=True)
    tflite = tf.lite.TFLiteConverter.from_keras_model(model).convert()
    (out / "signs.tflite").write_bytes(tflite)
    (out / "labels.txt").write_text("\n".join(T.LABELS) + "\n", encoding="utf-8")
    info = dict(base_info)
    info.update({
        "thresholds": thresholds,
        "epochs": report["epochs"],
        "trained_at": stamp,
        "data": "Google ISLR (Kaggle asl-signs) plus the team's capture-screen clips "
                "(ml/data/raw), signer split in ml/data/islr_splits.json",
        "team_clips": team_clips,
        "team_copies": TEAM_COPIES,
        "shipped": "all ISLR signers and all team clips (D14)",
        "test_scores_from": "development model (ISLR train signers and team clips "
                            "before the held-out quarter)",
        "test_mean_sign_accuracy": report["islr_test_new_model"]["mean"],
        "test_per_sign_accuracy": report["islr_test_new_model"]["per_sign"],
        "test_score_kind": "event level (stabiliser), ISLR test signers",
        "team_test_event_accuracy": report["team_test_new_model"]["mean"],
        "team_test_per_sign": report["team_test_new_model"]["per_sign"],
    })
    info.pop("test_none_recall", None)
    info.pop("tflite_max_abs_diff", None)
    (out / "model_info.json").write_text(json.dumps(info, indent=2) + "\n", encoding="utf-8")
    print("saved to", out, flush=True)


if __name__ == "__main__":
    sys.exit(main())
