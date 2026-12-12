# Performance run and release build check, 12 Dec 2026

## 5-minute live run (plan 15.2, Gate 4 rate)

Galaxy A15 (SM-A155F, Android 17), profile build with developer
diagnostics (`--dart-define=SIGNVOICE_CAPTURE=true`), live translate screen
open from 13:39:03 to 13:44:45, a team member in front of the camera part
of the time. The phone was charging (battery 30 to 32 percent), so no
battery drop is reported. Sampled every 30 s with adb.

| Measure | Result |
|---|---|
| Processed frames per second over the last second, read at 465 log lines (about 5 a second, 13:39:03 to 13:40:54) | median 12, mean 11.7, 10th percentile 9, minimum 4 |
| Readings below F = 10 | 69 of 465 (15 percent) |
| Memory (PSS) over 5 minutes | 320 to 344 MB, no upward trend |
| CPU (`top`, 8 cores = 800 percent) | 296 to 384 percent |
| Battery temperature | 26.5 to 28.0 C (rose 1.5 C) |
| Crash or error | none; the screen stayed on the live view |

The frame-rate log covers the first 111 seconds only: the app logged the
rate on each model tick, and after 13:40:54 nobody was in view, so there
were no ticks and no lines. Fixed the same day (the rate is now logged
once a second without ticks too); the next run covers all 5 minutes.

Against Gate 4 ("processed rate at least F for 5 minutes"): the median is
above F but the rate dips below 10 in 15 percent of readings, so the rate
criterion is not met strictly. The slow-rate warning of 13.5 covers those
dips. If the event results on the phone suffer from the dips, F can be
lowered to 8 with a retrain (plan 10.4), or MediaPipe's pose model can run
every second frame.

`dumpsys gfxinfo` reports no frames for Flutter's Impeller surface, so UI
jank needs a DevTools trace in profile mode (`flutter run --profile`),
still to do.

## Release build (plan 15.4)

`flutter build apk --release --split-per-abi` (R8 on, debug-signed until the
release keystore exists):

| Check | Result |
|---|---|
| Permissions in the arm64 release APK (`aapt dump permissions`) | CAMERA and VIBRATE only, plus the app-internal `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` that AndroidX adds; no INTERNET, so nothing can leave the phone |
| minSdk / targetSdk | 28 / 36 |
| arm64-v8a APK | 116.7 MB (target was under 60 MB; 56 MB are the signer clips, kept at 576 px by the user's choice, 11 Dec 2026) |
| armeabi-v7a / x86_64 APK | 107.0 MB / 124.1 MB |

The debug build carries a Google `datatransport` events database written
by MediaPipe's libraries; in the release build it can never be sent, as
there is no INTERNET permission. Still to do on the phone with the release
build: the full flow in airplane mode (first launch, onboarding, TTS).
