"""Compare model variants on the validation signers only (plan 12.2 item 5).

The test signers are never touched here; train_islr.py scores the chosen
variant on them once.

Usage, from the project root:
    ml/.venv/Scripts/python.exe -I ml/src/tune_islr.py
"""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import train_islr as T  # noqa: E402

RUNS = [("base", 6), ("wide", 6), ("wide_nosmooth", 6), ("wide", 10)]


def main() -> int:
    results = []
    for variant, copies in RUNS:
        clips, dominant, by_split, _, (tx, ty, vx, vy) = T.prepare(copies)
        model, epochs = T.fit(tx, ty, vx, vy, variant, verbose=0)
        thresholds = T.thresholds_from(model.predict(vx, verbose=0), vy)
        score = T.val_score(model, by_split, clips, dominant, thresholds)
        results.append((variant, copies, epochs, score, thresholds))
        print(f"{variant:14s} copies {copies:2d} epochs {epochs:2d} "
              f"raw top1 {score['raw_top1']:.3f} "
              f"mean sign acc (thresholded) {score['mean_sign_acc']:.3f} "
              f"thresholds {thresholds}", flush=True)
    best = max(results, key=lambda r: r[3]["mean_sign_acc"])
    print(f"BEST {best[0]} copies {best[1]}", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
