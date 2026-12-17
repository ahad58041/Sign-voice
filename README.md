# SignVoice

A real-time sign language to speech translator for Android, built with Flutter.

Point the phone's camera at a person signing. SignVoice recognises the sign,
shows the phrase on screen, speaks it aloud and confirms it with a short
vibration. Everything runs on the phone: there is no account, no server, and the
release build does not have internet permission.

<p align="center">
  <img src="report/screenshots/lab/home-light.jpg" width="19%" alt="Home screen in the light theme, with a Start translating button">
  <img src="report/screenshots/lab/library-light.jpg" width="19%" alt="Sign library listing the eight signs">
  <img src="report/screenshots/lab/sign-thank-you.jpg" width="19%" alt="Sign page for Thank you, with a 3D signer showing the movement">
  <img src="report/screenshots/lab/history-light.jpg" width="19%" alt="History screen with recognised phrases">
  <img src="report/screenshots/lab/home-dark.jpg" width="19%" alt="Home screen in the dark theme">
</p>

Screenshots are from a Samsung Galaxy A15 on 13 December 2026. The visual design
is still being worked on, so the current build may look different.

## Contents

- [About the project](#about-the-project)
- [Features](#features)
- [Supported signs](#supported-signs)
- [How it works](#how-it-works)
- [Accuracy and performance](#accuracy-and-performance)
- [Limitations](#limitations)
- [Getting started](#getting-started)
- [Project structure](#project-structure)
- [Data and privacy](#data-and-privacy)
- [Testing](#testing)
- [Training the model](#training-the-model)
- [Contributing](#contributing)
- [Documentation](#documentation)
- [Credits and licences](#credits-and-licences)

## About the project

SignVoice is the semester project for Mobile Application Development (CSC303),
BCS-5, Department of Computer Science, COMSATS University Islamabad, Wah Campus.

| Team member | Registration number |
|---|---|
| Abdul Mateen | FA24-BCS-064 |
| Abdul Ahad | FA24-BCS-115 |

It is made for Deaf and hard-of-hearing people first, and also for their
families, for service staff such as pharmacists, receptionists and shopkeepers,
and for anyone learning to sign.

## Features

- **Live translation.** Recognises signs from the front or back camera, then
  shows the phrase in large text, speaks it and vibrates.
- **Sign library.** Each sign has written steps and a 3D signer that can be
  slowed down, paused and turned to see the movement from any side.
- **Practice mode.** Pick a sign, wait for the countdown and perform it within
  10 seconds. The app says whether it recognised the sign.
- **History.** Recognised phrases are saved on the phone and can be replayed,
  deleted one by one or cleared. Saving can be turned off.
- **Settings.** Theme, speaking rate and pitch, signing hand (right or left),
  starting camera, sensitivity, vibration and tracking points.
- **Accessibility.** Light and dark themes, large text and screen reader labels,
  with automated checks for contrast, touch target size and labels.

## Supported signs

SignVoice recognises eight isolated signs from American Sign Language (ASL).

| Sign | Spoken as | Hands | Group |
|---|---|---|---|
| Hello | "Hello" | One | Greetings |
| Thank you | "Thank you" | One | Greetings |
| Please | "Please" | One | Greetings |
| Bye | "Bye" | One | Greetings |
| Yes | "Yes" | One | Needs and answers |
| No | "No" | One | Needs and answers |
| Water | "Water" | One | Needs and answers |
| Sick | "I feel sick" | Two | Needs and answers |

The model also has a ninth class, `none`, for rest and for movements that are not
one of these signs.

## How it works

```mermaid
flowchart LR
    A[Camera<br/>CameraX] --> B[Hand and pose landmarks<br/>MediaPipe, Kotlin]
    B --> C[Resample to 10 Hz<br/>90 features per frame<br/>Dart]
    C --> D[Sign classifier<br/>TensorFlow Lite]
    D --> E[Stabiliser<br/>agreement over time]
    E --> F[Text, speech,<br/>vibration, history]
```

1. **Landmarks.** Kotlin code owns the camera and runs MediaPipe's Hand Landmarker
   and Pose Landmarker on a background thread. Only landmark coordinates cross to
   Dart over a platform channel; camera images do not.
2. **Features.** Frames are placed on a fixed 10 Hz grid. Each frame becomes 90
   numbers, 45 per hand: the shape of the hand relative to the wrist, its position
   relative to the shoulders, and whether it is visible. Dividing by palm size and
   shoulder width makes the result independent of distance from the camera.
   Left-handed signing is mirrored first.
3. **Classification.** Every 0.2 seconds, a small 1D convolutional network looks
   at the last 16 frames (1.6 seconds) and scores the nine classes. The model file
   is 226 KB.
4. **Stabilising.** A phrase is reported only when one sign passes its confidence
   threshold three times in a row. The same sign is reported again only
   after a pause, so holding a pose does not repeat it.

The feature code exists twice, in Python for training and in Dart for the app.
Parity tests check that both give the same results.

### Technology

| Area | Used |
|---|---|
| App | Flutter 3.47, Dart 3.13, Material 3 |
| Native Android | Kotlin, CameraX 1.6.2, MediaPipe Tasks Vision 1.3.0 |
| On-device inference | TensorFlow Lite through `tflite_flutter` |
| Speech | `flutter_tts`, using the phone's own speech engine |
| Storage | SQLite through `sqflite`, and `shared_preferences` for settings |
| Training | Python 3.12, TensorFlow 2.22, Keras 3.16 |

The app uses `ChangeNotifier` and one `InheritedWidget` for state and services,
with no state management or routing package.

## Accuracy and performance

These results come from **four signers the evaluated model was not trained on**.
The event score replays each clip through the same recognition loop as the app and
counts it as correct only if the right sign appears and no wrong one does.

| Sign | Event accuracy |
|---|---|
| Please | 93% |
| Bye | 82% |
| No | 80% |
| Water | 74% |
| Sick | 64% |
| Thank you | 55% |
| Hello | 50% |
| Yes | 43% |
| **All 594 clips** | **68%** |

Most misses are signs that were not reported rather than reported wrongly. When
signers performed other ASL signs, the app falsely reported a known sign about 2.6
times per minute. The model in the app uses the same settings but was retrained on
all 21 signers, so it has no separate test score of its own.

Measured on the Galaxy A15 on 12 December 2026:

| Measure | Result |
|---|---|
| Processed camera frames | Median 12 per second; below the 10 Hz target in 15% of readings |
| Memory during live translation | 320 to 344 MB, with no upward trend over 5 minutes |
| Release APK, arm64 | 116.7 MB, of which about 56 MB is the signer clips |

Full reports: [model evaluation](ml/reports/eval-2026-12-06.md),
[event-level evaluation](ml/reports/event-eval-2026-12-12.md) and
[performance run](ml/reports/performance-2026-12-12.md).

## Limitations

- **Do not rely on it for medical, legal or emergency communication.** It knows
  eight signs and misses some of them.
- It recognises one sign at a time, not sentences or ASL grammar.
- It works one way, from sign to speech.
- It recognises ASL. Most Deaf people in Pakistan use Pakistan Sign Language
  (PSL), which would need its own training data.
- Hello, Thank you and Yes are the weakest signs.
- It needs reasonable light, with the hands and both shoulders in view.
- Android is the only supported platform. The web build is for previewing screens
  and has no camera or recognition. The iOS folder is unused.

## Getting started

### Requirements

- Flutter 3.47.0 (stable), which includes Dart 3.13.0
- Android SDK with platform 36 and build-tools 36.0.0
- JDK 21
- An Android phone with a camera, running Android 9 (API 28) or newer, with USB
  debugging on

Run `flutter doctor` to check the setup. The project is developed on Windows 11;
the helper scripts in `tools/` ending in `.ps1` need PowerShell.

### Run the app

```
git clone https://github.com/ahad58041/Sign-voice.git
cd Sign-voice/signvoice
flutter pub get
flutter devices
flutter run -d <device-id>
```

The trained model, MediaPipe models, fonts and signer clips are in the repository,
so nothing else has to be downloaded to run the app. The first Android build can
take around 10 minutes.

### Preview the screens in a browser

```
flutter run -d chrome --no-web-resources-cdn
```

### Build an APK

```
flutter build apk --debug
flutter build apk --release --split-per-abi
```

The APKs are written to `signvoice/build/app/outputs/flutter-apk/`. Install the
debug build without losing the app's data:

```
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

Release builds are signed with the key named in `signvoice/android/key.properties`,
which is not in the repository. Without that file they use the debug key. Android
will not install a build over one signed with a different key, and uninstalling the
app deletes its history and settings.

### Common problems

| Problem | What to do |
|---|---|
| `flutter pub get` reports an SDK version error | Upgrade Flutter; the project needs Dart 3.13 or newer |
| The camera does not open and no permission dialog appears | Android stops asking after repeated refusals. Allow the camera in the phone's app settings |
| No speech | Raise the media volume, then use Settings, Test the voice. Check that a text-to-speech engine is installed |
| Signs are not recognised | Improve the light and step back until both shoulders are visible. Check the signing hand in Settings, or set Sensitivity to Eager |
| The phone is not listed by `flutter devices` | Run `adb kill-server`, reconnect the cable and accept the prompt on the phone |

## Project structure

```
signvoice/               Flutter app
  lib/
    core/                Theme, shared widgets and services
    features/            One folder per feature:
      recognition/         landmarks, features, classifier, stabiliser
      translate/           live translation screen
      library/             sign list and sign pages
      practice/  history/  settings/  home/  onboarding/  shell/
      capture/             developer tool for measurements and recordings
  android/               Kotlin camera, MediaPipe and device channels
  assets/                Model, fonts and signer clips
  test/                  Unit, database and widget tests
  integration_test/      Tests that run on a phone
ml/                      Training and evaluation in Python
  src/                   Feature code, training and stabiliser
  tools/                 Dataset download, fixtures and evaluation
  models/  reports/      Trained models and results
tools/                   Project check, phone tests, signer renderer, report builder
report/                  Project report and screenshots
implementation.md        Plan and technical contracts
CLAUDE.md                Project rules and current state
```

Features are split into `domain` (plain Dart logic), `data` (database, files and
platform code) and `presentation` (screens and widgets) where they need it.

## Data and privacy

- Camera images are processed in memory for recognition and are not saved.
- The release build asks for one runtime permission, the camera. Vibration is
  granted at install. Internet permission is removed from the manifest.
- The debug and profile builds do have internet permission, because Flutter's
  development tools need it.

History and practice results are kept in a SQLite database, `signvoice.db`, in the
app's private storage:

| Table | Columns |
|---|---|
| `translations` | `id`, `sign_id`, `phrase`, `confidence`, `created_at` |
| `practice_attempts` | `id`, `sign_id`, `success`, `duration_ms`, `created_at` |

## Testing

From the `signvoice/` folder:

```
flutter analyze
flutter test
```

The full project check runs the analyzer, format check, Flutter tests, web build
and Python tests. It needs the Python environment described in the next section.
From the repository root:

```
powershell -ExecutionPolicy Bypass -File tools/check.ps1
```

Add `-SkipWeb` for a quicker run.

### Tests on a phone

These compare the model and recognition loop on a real phone with the Python
results. They need the dataset, because the fixtures are made from it.

```
ml/.venv/Scripts/python.exe -I ml/tools/make_device_fixtures.py
powershell -ExecutionPolicy Bypass -File tools/device-tests.ps1 -Serial <adb-serial>
```

> **Warning:** do not run `flutter test integration_test` directly on a phone with
> data you want to keep. It uninstalls the app when it finishes. The script above
> backs up the history and settings first and restores them afterwards.

## Training the model

This is only needed to change or re-evaluate the model. The commands below are for
Windows and use [uv](https://docs.astral.sh/uv/). Run them from the repository root.

1. Create the environment:

   ```
   uv venv ml/.venv --python 3.12
   uv pip install --python ml/.venv/Scripts/python.exe -r ml/requirements.txt
   ```

2. Get the data. Training uses the Google Isolated Sign Language Recognition
   dataset (`asl-signs` on Kaggle), which holds landmarks rather than video. Accept
   the competition rules on Kaggle, save your API key as `~/.kaggle/kaggle.json`,
   and download `train.csv` from the competition's data page into
   `ml/data/external/asl-signs/`.

   Then run these in PowerShell. The first download gets every clip of the eight
   signs; the second gets five clips of each of the other 242 signs, used as
   examples of `none`. Only the needed files are fetched, not the full 40 GB archive.

   ```powershell
   ml/.venv/Scripts/python.exe -I ml/tools/fetch_islr.py

   $known = 'hello','thankyou','please','yes','no','water','bye','sick'
   $others = (Import-Csv ml/data/external/asl-signs/train.csv |
     Select-Object -ExpandProperty sign | Sort-Object -Unique |
     Where-Object { $_ -notin $known }) -join ','
   ml/.venv/Scripts/python.exe -I ml/tools/fetch_islr.py --signs $others --per-sign 5
   ```

3. Train and evaluate. The first command trains and tests a development model. With
   `--ship`, it also retrains on every signer and exports the model for the app.

   ```
   ml/.venv/Scripts/python.exe -I ml/src/train_islr.py
   ml/.venv/Scripts/python.exe -I ml/src/train_islr.py --ship
   ml/.venv/Scripts/python.exe -I ml/tools/event_eval.py
   ```

4. Copy `signs.tflite`, `model_info.json` and `labels.txt` together from the new
   folder in `ml/models/` to `signvoice/assets/models/`, then run the project
   check. The app refuses to load a model whose files do not match.

The data is split by signer, so nobody appears in both training and test: 14
signers for training, 3 for validation and 4 for testing.

## Contributing

- `main` is the stable branch and `develop` is where work comes together. Do not
  commit to either directly.
- Start from `develop` with a branch named `feature/<topic>`, `fix/<topic>`,
  `docs/<topic>` or `chore/<topic>`.
- Run `tools/check.ps1` before merging. Check visible changes in a browser at phone
  size, then on a phone. Camera and recognition changes need a phone, including a
  release build after any Gradle or dependency change.
- The landmark and feature rules are written in section 4 of
  [implementation.md](implementation.md). Change the text there first, then the
  Python and Dart code together.
- Never commit signing keys, Kaggle keys or the downloaded dataset.

## Documentation

- [Project report (PDF)](report/SignVoice-Report.pdf)
- [Implementation plan](implementation.md)
- [Original project proposal (PDF)](SignVoice%20Project%20Proposal.pdf). The scope
  has changed since: the app uses Flutter and a smaller set of signs.

## Credits and licences

- [MediaPipe](https://github.com/google-ai-edge/mediapipe) by Google, for hand and
  pose landmarks.
- Google Isolated Sign Language Recognition dataset (Kaggle `asl-signs`), for
  training data and for the movements of the 3D signer. Its use is governed by the
  competition rules.
- [Plus Jakarta Sans](https://github.com/tokotype/PlusJakartaSans), under the
  [SIL Open Font License 1.1](signvoice/assets/fonts/OFL.txt).
- [three.js](https://threejs.org) and
  [three-vrm](https://github.com/pixiv/three-vrm) (MIT), used to render the signer
  clips.

The licences of the packages in the app are listed in Settings, under Open-source
licences. This repository does not have a licence of its own yet, so please ask the
team before reusing the code or the signer clips.
