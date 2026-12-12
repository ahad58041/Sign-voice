"""Train the SignVoice sign model on the Google ISLR dataset.

Plan 12, adapted to the public dataset (decision of 6 Dec 2026): the clips
come from 21 ISLR signers instead of our own sessions, so every split is by
signer. 4 signers are the test set (chosen by a fixed seed before any
training), 3 more pick the epoch count and the per-sign thresholds, the
rest train. "none" windows come from the empty lead-in and lead-out around
each sign, from windows holding at most 20 percent of a sign, and from
ISLR clips of other signs when they are downloaded (fetch_islr.py --others).

Usage, from the project root:
    ml/.venv/Scripts/python.exe -I ml/src/train_islr.py
"""

from __future__ import annotations

import datetime as dt
import json
import math
import pickle
import platform
import random
import subprocess
import sys
from collections import Counter, defaultdict
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))

import contract  # noqa: E402
import islr  # noqa: E402

SEED = 7
FPS = 10.0  # model rate F, fixed from the spike (p10 of 10 to 12 fps, plan 10.4)
WINDOW = 16  # T = round(1.6 s x F), plan 4.2 starting value
ASPECT = islr.ISLR_IMAGE_W / islr.ISLR_IMAGE_H
LABELS = ["none", "hello", "thank_you", "please", "yes", "no", "water", "bye", "sick"]
TEST_SIGNERS = 4
VAL_SIGNERS = 3
COPIES = 6  # augmented copies of each training clip
SIGN_COVER = 0.8  # plan 12.1 window labels
NONE_COVER = 0.2
TARGET_PRECISION = 0.95  # plan 12.3 threshold rule
MAX_EPOCHS = 60

ML = Path(__file__).resolve().parents[1]
CACHE = ML / "data" / "external" / "asl-signs-cache.pkl"
SPLITS = ML / "data" / "islr_splits.json"


# ---------------------------------------------------------------- loading

def load_clips() -> tuple[list[dict], dict[str, list[dict]]]:
    rows = islr.read_index()
    cache: dict[str, list[dict]] = {}
    if CACHE.exists():
        cache = pickle.loads(CACHE.read_bytes())
    missing = [r for r in rows if r["path"] not in cache]
    for i, r in enumerate(missing, start=1):
        cache[r["path"]] = islr.load_frames(islr.ROOT / r["path"])
        if i % 500 == 0:
            print(f"  parsed {i}/{len(missing)}", flush=True)
    if missing:
        CACHE.write_bytes(pickle.dumps(cache))
    return rows, cache


def choose_splits(rows: list[dict]) -> dict[str, list[str]]:
    """Signer split, fixed on first use and saved so it never changes."""
    if SPLITS.exists():
        return json.loads(SPLITS.read_text(encoding="utf-8"))
    signers = sorted({r["participant_id"] for r in rows}, key=int)
    rng = random.Random(SEED)
    rng.shuffle(signers)
    splits = {
        "test": sorted(signers[:TEST_SIGNERS], key=int),
        "val": sorted(signers[TEST_SIGNERS:TEST_SIGNERS + VAL_SIGNERS], key=int),
        "train": sorted(signers[TEST_SIGNERS + VAL_SIGNERS:], key=int),
        "chosen": "random.Random(7) shuffle of the 21 ISLR signers, 6 Dec 2026, "
                  "before any model was trained",
    }
    SPLITS.write_text(json.dumps(splits, indent=2) + "\n", encoding="utf-8")
    return splits


# ----------------------------------------------------------- augmentation

def augment(frames: list[dict], rng: np.random.Generator) -> list[dict]:
    """Plan 12.2 item 4, on raw landmarks so the same feature code runs.

    Time stretch is wider than the plan's 0.8 to 1.2 because the ISLR frame
    rate is assumed, not known.
    """
    angle = math.radians(rng.uniform(-10, 10))
    sx, sy = rng.uniform(0.9, 1.1, size=2)
    stretch = rng.uniform(0.7, 1.4)
    jitter = 0.003
    poses = [f["pose"] for f in frames if f["pose"] is not None]
    if poses:
        cx = np.mean([(p["l_shoulder"][0] + p["r_shoulder"][0]) / 2 for p in poses])
        cy = np.mean([(p["l_shoulder"][1] + p["r_shoulder"][1]) / 2 for p in poses])
    else:
        cx, cy = 0.5, 0.5
    cos, sin = math.cos(angle), math.sin(angle)

    def move(x: float, y: float) -> tuple[float, float]:
        # Rotate in aspect-corrected units so the rotation is not skewed.
        ux, uy = (x - cx) * ASPECT, y - cy
        rx, ry = ux * cos - uy * sin, ux * sin + uy * cos
        return cx + sx * rx / ASPECT, cy + sy * ry

    out = []
    for f in frames:
        if len(frames) > 4 and rng.random() < 0.1:
            continue  # drop a few frames
        hands = []
        for h in f["hands"]:
            lm = []
            for x, y, z in h["lm"]:
                nx, ny = move(x, y)
                lm.append([nx + rng.normal(0, jitter), ny + rng.normal(0, jitter), z])
            hands.append({**h, "lm": lm})
        pose = None
        if f["pose"] is not None:
            pose = {}
            for k, (x, y, v) in f["pose"].items():
                nx, ny = move(x, y)
                pose[k] = [nx + rng.normal(0, jitter), ny + rng.normal(0, jitter), v]
        out.append({"t_ms": int(f["t_ms"] * stretch), "hands": hands, "pose": pose})
    return out


# ------------------------------------------------------------------ windows

def padded(frames: list[dict], lead_s: float, tail_s: float) -> tuple[list[dict], float, float]:
    """Adds empty-hand frames around the trimmed sign, pose held (plan 12.1).

    Returns the frames and the sign's start and end time in seconds.
    """
    step = 1000.0 / islr.ISLR_FPS
    first_pose = next((f["pose"] for f in frames if f["pose"]), None)
    last_pose = next((f["pose"] for f in reversed(frames) if f["pose"]), None)
    lead = [{"t_ms": int(i * step), "hands": [], "pose": first_pose}
            for i in range(int(lead_s * 1000 / step))]
    offset = (lead[-1]["t_ms"] + step) if lead else 0
    sign = [{**f, "t_ms": int(f["t_ms"] + offset)} for f in frames]
    end = sign[-1]["t_ms"] if sign else offset
    tail = [{"t_ms": int(end + (i + 1) * step), "hands": [], "pose": last_pose}
            for i in range(int(tail_s * 1000 / step))]
    return lead + sign + tail, offset / 1000.0, end / 1000.0


def clip_windows(
    frames: list[dict],
    label: int,
    left_handed: bool,
    rng: np.random.Generator,
    max_sign: int,
    max_none: int,
) -> list[tuple[np.ndarray, int]]:
    """Labelled windows from one (augmented) clip, plan 12.1 overlap rule."""
    span = WINDOW / FPS
    seq, start_s, end_s = padded(frames, rng.uniform(0.3, span), rng.uniform(0.3, span))
    grid = contract.resample(seq, FPS)
    feats, ok = contract.sequence_features(grid, ASPECT, left_handed)
    times = np.arange(len(grid)) / FPS
    active = (times >= start_s - 1e-6) & (times <= end_s + 1e-6)
    n_active = max(int(active.sum()), 1)
    signs, nones = [], []
    for s in range(0, len(grid) - WINDOW + 1):
        if not ok[s + WINDOW - 1]:
            continue  # canClassify (plan 4.2)
        inside = int(active[s:s + WINDOW].sum())
        cover = inside / n_active
        if label != 0 and (cover >= SIGN_COVER or (
                n_active > WINDOW and inside / WINDOW >= SIGN_COVER)):
            signs.append(s)
        elif label == 0 or cover <= NONE_COVER:
            nones.append(s)
    out = []
    for s in rng.permutation(signs)[:max_sign]:
        out.append((feats[s:s + WINDOW], label))
    for s in rng.permutation(nones)[:max_none]:
        out.append((feats[s:s + WINDOW], 0))
    return out


def centred_window(frames: list[dict], left_handed: bool) -> np.ndarray | None:
    """One un-augmented window centred on the sign, for evaluation (12.4)."""
    span = WINDOW / FPS
    seq, start_s, end_s = padded(frames, span, span)
    grid = contract.resample(seq, FPS)
    feats, ok = contract.sequence_features(grid, ASPECT, left_handed)
    mid = int(round((start_s + end_s) / 2 * FPS))
    s = max(0, min(mid - WINDOW // 2, len(grid) - WINDOW))
    if not ok[s + WINDOW - 1]:
        return None
    return feats[s:s + WINDOW]


def build_set(rows, clips, dominant, rng, copies, augmented=True):
    xs, ys = [], []
    for r in rows:
        label = LABELS.index(islr.SIGN_IDS[r["sign"]]) if r["sign"] in islr.SIGN_IDS else 0
        lefty = dominant[r["participant_id"]] == "left"
        for _ in range(copies):
            frames = augment(clips[r["path"]], rng) if augmented else clips[r["path"]]
            if not frames:
                continue
            for x, y in clip_windows(frames, label, lefty, rng, 2, 1):
                xs.append(x)
                ys.append(y)
    return np.stack(xs).astype(np.float32), np.asarray(ys, dtype=np.int64)


# ------------------------------------------------------------------- model

# Model variants compared on the validation signers only (tune_islr.py).
VARIANTS = {
    "base": {"width": 64, "layers": 2, "dense": 64, "dropout": 0.3, "smoothing": 0.0},
    "wide": {"width": 128, "layers": 3, "dense": 128, "dropout": 0.4, "smoothing": 0.1},
    "wide_nosmooth": {"width": 128, "layers": 3, "dense": 128, "dropout": 0.4, "smoothing": 0.0},
}
VARIANT = "base"


def make_model(train_x: np.ndarray, variant: str = VARIANT):
    import tensorflow as tf

    cfg = VARIANTS[variant]
    norm = tf.keras.layers.Normalization(axis=-1)
    norm.adapt(train_x.reshape(-1, contract.FEATURE_SIZE))
    layers = [tf.keras.Input(shape=(WINDOW, contract.FEATURE_SIZE)), norm]
    for _ in range(cfg["layers"]):
        layers += [
            tf.keras.layers.Conv1D(cfg["width"], 5, padding="same", activation="relu"),
            tf.keras.layers.BatchNormalization(),
        ]
    layers += [
        tf.keras.layers.GlobalAveragePooling1D(),
        tf.keras.layers.Dense(cfg["dense"], activation="relu"),
        tf.keras.layers.Dropout(cfg["dropout"]),
        tf.keras.layers.Dense(len(LABELS), activation="softmax"),
    ]
    model = tf.keras.Sequential(layers)
    schedule = tf.keras.optimizers.schedules.ExponentialDecay(
        1e-3, decay_steps=200, decay_rate=0.99,
    )
    # One-hot labels so label smoothing is available (fit converts below).
    model.compile(
        optimizer=tf.keras.optimizers.Adam(schedule),
        loss=tf.keras.losses.CategoricalCrossentropy(label_smoothing=cfg["smoothing"]),
        metrics=["accuracy"],
    )
    return model


def one_hot(y: np.ndarray) -> np.ndarray:
    return np.eye(len(LABELS), dtype=np.float32)[y]


def fit(train_x, train_y, val_x, val_y, variant: str = VARIANT, verbose: int = 2):
    """Trains one model with early stopping on the validation signers."""
    import tensorflow as tf

    tf.keras.utils.set_random_seed(SEED)
    counts = Counter(train_y.tolist())
    weights = {c: len(train_y) / (len(LABELS) * counts[c]) for c in counts}
    model = make_model(train_x, variant)
    stop = tf.keras.callbacks.EarlyStopping(
        monitor="val_loss", patience=10, restore_best_weights=True,
    )
    history = model.fit(
        train_x, one_hot(train_y), validation_data=(val_x, one_hot(val_y)),
        epochs=MAX_EPOCHS, batch_size=128, class_weight=weights,
        callbacks=[stop], verbose=verbose,
    )
    return model, int(np.argmin(history.history["val_loss"]) + 1)


def thresholds_from(probs: np.ndarray, y: np.ndarray) -> dict[str, float]:
    """Plan 12.3: lowest t in 0.50..0.95 with window precision >= 95 %."""
    top = probs.argmax(1)
    conf = probs.max(1)
    out = {}
    for c, name in enumerate(LABELS):
        if c == 0:
            continue
        chosen = 0.95
        for t in np.arange(0.50, 0.951, 0.01):
            fired = (top == c) & (conf >= t)
            if fired.sum() and (y[fired] == c).mean() >= TARGET_PRECISION:
                chosen = float(round(t, 2))
                break
        out[name] = chosen
    return out


def decide(probs: np.ndarray, thresholds: dict[str, float]) -> np.ndarray:
    top = probs.argmax(1)
    conf = probs.max(1)
    out = top.copy()
    for i, (c, p) in enumerate(zip(top, conf)):
        if c != 0 and p < thresholds[LABELS[c]]:
            out[i] = 0
    return out


# -------------------------------------------------------------------- main

def prepare(copies: int = COPIES):
    """Clips, splits and windows; windows are cached per copy count."""
    rng = np.random.default_rng(SEED)
    rows, clips = load_clips()
    ours = [r for r in rows if r["sign"] in islr.SIGN_IDS]
    others = [r for r in rows if r["sign"] not in islr.SIGN_IDS]
    dominant = islr.dominant_hands(ours, clips)
    splits = choose_splits(ours)
    part = {pid: name for name in ("train", "val", "test") for pid in splits[name]}
    by_split = defaultdict(list)
    for r in ours + others:
        if r["participant_id"] in part and r["participant_id"] in dominant:
            by_split[part[r["participant_id"]]].append(r)
    print("clips per split:", {k: len(v) for k, v in by_split.items()},
          "other-sign clips:", len(others), flush=True)
    cache = ML / "data" / "external" / f"windows-c{copies}.npz"
    if cache.exists():
        d = np.load(cache)
        sets = (d["tx"], d["ty"], d["vx"], d["vy"])
    else:
        tx_, ty_ = build_set(by_split["train"], clips, dominant, rng, copies)
        vx_, vy_ = build_set(by_split["val"], clips, dominant, rng, 2)
        np.savez_compressed(cache, tx=tx_, ty=ty_, vx=vx_, vy=vy_)
        sets = (tx_, ty_, vx_, vy_)
    print("train windows", sets[0].shape, Counter(sets[1].tolist()), flush=True)
    return clips, dominant, by_split, rng, sets


def val_score(model, by_split, clips, dominant, thresholds) -> dict[str, float]:
    """Centred-window accuracy per sign on the validation signers."""
    xs, ys = [], []
    for r in by_split["val"]:
        if r["sign"] in islr.SIGN_IDS:
            w = centred_window(clips[r["path"]], dominant[r["participant_id"]] == "left")
            if w is not None:
                xs.append(w)
                ys.append(LABELS.index(islr.SIGN_IDS[r["sign"]]))
    x, y = np.stack(xs), np.asarray(ys)
    probs = model.predict(x, verbose=0)
    pred = decide(probs, thresholds)
    return {
        "raw_top1": float((probs.argmax(1) == y).mean()),
        "mean_sign_acc": float(np.mean([(pred[y == c] == c).mean() for c in set(y.tolist())])),
    }


def main() -> int:
    import tensorflow as tf

    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    ship = "--ship" in sys.argv
    variant = args[0] if args else VARIANT
    copies = int(args[1]) if len(args) > 1 else COPIES
    clips, dominant, by_split, rng, (train_x, train_y, val_x, val_y) = prepare(copies)
    model, epochs = fit(train_x, train_y, val_x, val_y, variant)

    val_probs = model.predict(val_x, verbose=0)
    thresholds = thresholds_from(val_probs, val_y)
    print("thresholds", thresholds, flush=True)
    print("validation", val_score(model, by_split, clips, dominant, thresholds), flush=True)

    # ---- test: one centred window per sign clip, plus none windows
    test_rows = [r for r in by_split["test"] if r["sign"] in islr.SIGN_IDS]
    tx, ty = [], []
    for r in test_rows:
        w = centred_window(clips[r["path"]], dominant[r["participant_id"]] == "left")
        if w is not None:
            tx.append(w)
            ty.append(LABELS.index(islr.SIGN_IDS[r["sign"]]))
    tx, ty = np.stack(tx), np.asarray(ty)
    pred = decide(model.predict(tx, verbose=0), thresholds)
    per_sign = {LABELS[c]: float((pred[ty == c] == c).mean()) for c in sorted(set(ty))}
    confusion = np.zeros((len(LABELS), len(LABELS)), dtype=int)
    for a, b in zip(ty, pred):
        confusion[a, b] += 1
    test_none_x, test_none_y = build_set(by_split["test"], clips, dominant, rng, 1, augmented=False)
    none_mask = test_none_y == 0
    none_pred = decide(model.predict(test_none_x[none_mask], verbose=0), thresholds)
    none_recall = float((none_pred == 0).mean())

    print("\nTEST (4 unseen signers)")
    for k, v in per_sign.items():
        print(f"  {k:10s} {v:.3f}")
    print(f"  mean per-sign accuracy {np.mean(list(per_sign.values())):.3f}")
    print(f"  none recall {none_recall:.3f} on {int(none_mask.sum())} windows")
    print("  confusion (rows true, cols predicted):", LABELS)
    for i, row in enumerate(confusion):
        print(f"  {LABELS[i]:10s}", row.tolist())

    if ship:
        # D14: the shipped model trains on every signer with the same
        # settings for the fixed epoch count; thresholds stay the ones
        # chosen on the validation signers.
        extra = by_split["val"] + by_split["test"]
        ex, ey = build_set(extra, clips, dominant, rng, copies)
        all_x = np.concatenate([train_x, ex])
        all_y = np.concatenate([train_y, ey])
        tf.keras.utils.set_random_seed(SEED)
        counts = Counter(all_y.tolist())
        weights = {c: len(all_y) / (len(LABELS) * counts[c]) for c in counts}
        model = make_model(all_x, variant)
        model.fit(all_x, one_hot(all_y), epochs=epochs, batch_size=128,
                  class_weight=weights, verbose=2)
        print(f"shipped model trained on all signers for {epochs} epochs", flush=True)

    # ---- export (plan 12.5)
    stamp = dt.date.today().isoformat()
    out = ML / "models" / f"islr-{stamp}"
    out.mkdir(parents=True, exist_ok=True)
    tflite = tf.lite.TFLiteConverter.from_keras_model(model).convert()
    (out / "signs.tflite").write_bytes(tflite)
    interpreter = tf.lite.Interpreter(model_content=tflite)
    interpreter.allocate_tensors()
    inp = interpreter.get_input_details()[0]
    outp = interpreter.get_output_details()[0]
    keras_out = model.predict(tx[:20], verbose=0)  # the exported model
    worst = 0.0
    for i in range(min(20, len(tx))):
        interpreter.set_tensor(inp["index"], tx[i:i + 1])
        interpreter.invoke()
        worst = max(worst, float(np.abs(interpreter.get_tensor(outp["index"]) - keras_out[i]).max()))
    print(f"tflite vs keras max difference {worst:.2e}", flush=True)
    (out / "labels.txt").write_text("\n".join(LABELS) + "\n", encoding="utf-8")
    try:
        commit = subprocess.run(["git", "rev-parse", "--short", "HEAD"],
                                capture_output=True, text=True).stdout.strip()
    except OSError:
        commit = "unknown"
    info = {
        "feature_version": contract.FEATURE_VERSION,
        "contract": contract.CONTRACT_VERSION,
        "fps": FPS, "window": WINDOW, "feature_size": contract.FEATURE_SIZE,
        "labels": LABELS, "thresholds": thresholds,
        "stabiliser": {"tick_s": 0.2, "streak": 3, "gap_s": 0.5,
                       "repeat_gap_s": 1.0, "no_hands_s": 1.0},
        "landmarker": {"hand_det": 0.7, "hand_presence": 0.7, "hand_track": 0.7,
                       "num_hands": 2, "pose": "lite", "delegate": "cpu",
                       "resolution": "medium"},
        "variant": variant, "copies": copies, "variant_config": VARIANTS[variant],
        "epochs": epochs, "seed": SEED, "python": platform.python_version(),
        "tensorflow": tf.__version__, "numpy": np.__version__,
        "trained_at": stamp, "git_commit": commit,
        "data": "Google ISLR (Kaggle asl-signs), signer split in ml/data/islr_splits.json",
        "shipped": "all signers (D14)" if ship else "development model",
        "test_scores_from": "development model (trained without the test signers)",
        "test_mean_sign_accuracy": float(np.mean(list(per_sign.values()))),
        "test_per_sign_accuracy": per_sign,
        "test_none_recall": none_recall,
        "tflite_max_abs_diff": worst,
    }
    (out / "model_info.json").write_text(json.dumps(info, indent=2) + "\n", encoding="utf-8")
    print(f"saved to {out}", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
