# Event-level evaluation and on-phone tests, 12 Dec 2026

## Event level on unseen signers (`ml/tools/event_eval.py`)

The window scores of `eval-2026-12-06.md` take one window per clip. The app
instead classifies every 0.2 s and shows a sign only when the stabiliser
agrees (plan 13.3). Each clip of the 4 test signers was padded with 1.6 s
of rest before and after, as in training, and replayed through
`ml/src/stabiliser.py`, the Python twin of `recognition_engine.dart` (same
ticks and events as the Dart engine, `test/domain/engine_parity_test.dart`).

Model: the development model (train signers only). Retrained with the same
seed, it reproduced the shipped thresholds exactly. A clip counts as right
when the correct sign fires and no other sign does. Raw numbers are in
`event-eval-2026-12-12.json`.

| Sensitivity | Test (594 clips) | Test, hand tracked (437) | Validation (449) |
|---|---|---|---|
| High (x0.9) | 0.742 | 0.784 | 0.855 |
| Normal | **0.677** | 0.718 | 0.776 |
| Low (x1.1) | 0.480 | 0.537 | 0.588 |

Per sign, test, normal: bye 0.82, hello 0.50, no 0.80, please 0.93,
sick 0.64, thank you 0.55, water 0.74, yes 0.43.

False triggers on the test signers' clips of 242 other ASL signs, normal:
52 events on 253 clips, 2.6 per minute of signing. This is real signing of
other words, a harder case than Gate 4's idle hands, which no
dataset here measures. Wrong-sign events stay rare (11 at normal).

"Hand tracked" leaves out clips where MediaPipe Holistic found a hand in
under half the frames; the phone tracks with the Hand Landmarker, so live
tracking may sit between the two columns.

### What it means for Gate 4

Gate 4 asks for at least 9 of 10 per sign for each team member. A model
trained only on ISLR signers reaches about 0.68 to 0.74 for new signers, and
Yes, Hello and Thank you sit near one in two. The gate will very likely
fail without data from the team. The plan's fix (12.0): each member records
sessions of the 8 signs with the capture screen, and the model is
fine-tuned with those sessions, scored on a session held out (plan 12.3).
The quick check on the phone (each member signs every sign 10 times) tells
how far off it is for the two of you.

## On-phone tests (`integration_test/model_on_device_test.dart`)

Run on the Galaxy A15 with `tools/device-tests.ps1` (debug build):

| Check | Result |
|---|---|
| Model parity, 20 windows: TFLite via tflite_flutter vs Python | max difference 2.98e-7, top-1 equal in 20 of 20 |
| Replay, 80 test-signer clips through the full Dart pipeline: window accuracy | Dart 0.825, Python 0.825 (plan: within 3 points) |
| Replay: event list per clip, Dart engine vs Python twin | identical in 80 of 80 |
| `predict` time per window, debug build | median 7.4 ms, max 87 ms (first call) |

The replay accuracies use the shipped model, which has seen these signers
(D14); they check parity, not accuracy. The predict time in a debug build
includes slow debug-mode Dart around the call; a profile-mode predict time
is still to be measured (the 5-minute run in `performance-2026-12-12.md`
measured frame rate, memory, CPU and temperature, not predict time).
