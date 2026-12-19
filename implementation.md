# SignVoice: Implementation Plan (v3.7)

Team: Abdul Mateen (FA24-BCS-064), Abdul Ahad (FA24-BCS-115)
Course: Mobile Application Development (CSC303), BCS-5, COMSATS University Islamabad, Wah Campus

Status: CONFIRMED by the user on 6 Dec 2026; development has started (step 2). Written 5 Dec 2026. v3 is the result of a senior-level review of
v2.1 against the real repository (Flutter 3.47, AGP 9.1, Gradle 9.3,
Kotlin 2.4, Windows 11 laptop). Appendix A lists every v2.1 flaw and the
section that fixes it; Appendix B keeps the v1 review as history. v3.1 adds
the project agent skills (16.5) and the improvements they brought
(Appendix C). v3.2 (same day) adds the UI review and refresh of the existing
app (9.7, done and installed on the test phone), brings Phase 0 up to the
real state of the laptop and phone, and fixes the flaws listed in
Appendix D. v3.3 is a second full critical pass over this plan and
CLAUDE.md; its findings and fixes are Appendix E. v3.4 is a third pass,
checked against the real code and the `camera` plugin's API; its findings
and fixes are Appendix F, and it records two user decisions (D14 changed,
TFLite stays first). v3.5 is a fourth pass over the whole text after the
v3.4 edits; its findings and fixes are Appendix G. No camera, ML or storage feature has been built yet;
development starts only after the user confirms this version. Each phase
ends at a gate that the team reviews before moving on. v3.6 (6 Dec 2026)
records the spike results (10.4) and the switch to the public ISLR dataset
(D17, 12.0). v3.7 (12 Dec 2026) adds the visual redesign (14.13, D18)
and its review log (Appendix H). The plan has no
dates on purpose (user decision): the team works until it is done, and the
cut order of 2.2 applies only if the user calls for it.

How to use this file: section 4 holds the technical contracts (coordinates,
frame rate, file formats, features). Every phase refers to them. If a
contract changes, change it here first, bump the version number in it, and
then change the Python and Dart code together.

---

## 1. Project description

- A mobile app that watches a person signing through the phone camera and
  turns each recognised sign into large on-screen text, spoken audio and a
  vibration.
- Users: Deaf and hard-of-hearing people (primary), their families, service
  staff (pharmacists, receptionists, shopkeepers, teachers) and sign language
  learners.
- Pipeline: camera frames, then hand landmarks (21 points per hand, up to two
  hands) and three body anchor points (nose, left and right shoulder)
  extracted on the device by MediaPipe, then a feature vector per frame (4.4),
  then a small sequence classifier over a sliding time window, then a
  stabiliser (13.3), then text on screen, speech and vibration.
- Fully offline. No server, no account, no login, no image or video ever
  leaves the phone. The release build has no INTERNET permission (checked in
  15.4).
- Sign language: **American Sign Language (ASL)** (decision D1, final). The
  app says "ASL" on the onboarding screen and in the library. The pipeline
  does not depend on the language, so signs can be swapped later.
- Test device: Samsung Galaxy A15 (SM-A155F), Android 17 (API 37), wired USB
  debugging. Chipset and RAM are recorded at Gate 0, because every
  performance number in this plan depends on them. The app targets SDK 36
  and runs normally on API 37: Android applies a new version's behaviour
  changes only to apps that target it, so the target-36 rules (edge-to-edge,
  predictive back, 9.3) are the ones that matter. Raising the target to 37
  is a separate, deliberate step, not part of this project.
- Stack: Flutter (Dart) for all UI, state, storage, TTS, feature extraction
  and the classifier; a small Kotlin platform channel for MediaPipe,
  vibration and two system intents (decision D5).

## 2. Scope

### 2.1 Vocabulary

The course teacher allows any signs used in everyday life, so the team picks
the vocabulary. The proposal mentioned 50 signs; this plan targets 8 core
everyday signs with a stretch to 15, because accuracy matters more than
count for a live demo. The report states this choice in one paragraph.

- Core: 8 signs plus the "none" class. Must reach the accuracy targets.
- Stretch: add signs in batches of 2 to 3, up to 15, only while the
  held-out accuracy stays at or above target. Each batch needs its own
  recording sessions (11.4).

### 2.2 Feature priority (MoSCoW)

| Priority | Feature |
|---|---|
| Must | Onboarding with camera permission, live translation, TTS, vibration, sign library with category chips, history, settings, real dashboard data, offline, portrait lock, release APK |
| Should | Practice mode (the proposal promises it for learners), dark theme, idle auto-pause |
| Could | Urdu display text and Urdu speech when an Urdu voice is installed offline, stretch vocabulary up to 15 signs, library search (only past 12 signs) |
| Won't (this semester) | Login or accounts (2.3), continuous sentence translation, speech-to-text reply for the Deaf user, text-to-sign avatar, cloud sync, notifications, iOS build |

Cut order if time runs short: Could items first, then dark theme, then idle
auto-pause, then practice mode (the dashboard then keeps its "Sign of the
day" card, 14.10). Never cut: the accuracy measurement, the acceptance
test, or the release build check.

### 2.3 No accounts, no login

SignVoice has no login screen, no sign-up and no user accounts. Reasons, for
the report:

1. The app works fully offline. A login needs a server and the INTERNET
   permission, which would break the offline and privacy promise.
2. There is nothing to sync. History and settings belong to the one phone.
3. A Deaf user who needs to communicate at a pharmacy counter should not be
   stopped by a sign-in form. First launch goes straight to onboarding.
4. The proposal lists Firebase authentication only as optional future work.

Consequences for the code (done in 9.7): the dashboard's "AM" avatar, the
"Welcome back, Abdul" greeting and the notifications bell implied a
logged-in user and have been removed. An optional display name can be
typed in Settings; it is stored only in `shared_preferences` and only changes
the greeting.

### 2.4 Limitations stated up front (also in the report)

- One-way communication: sign to speech only. The hearing person's spoken
  reply is not converted to text (Won't). The report says so and names it as
  future work.
- Isolated signs only: one sign at a time with a short pause between signs,
  not continuous sentences.
- ASL, not Pakistan Sign Language (PSL). Most Deaf users in Pakistan sign
  PSL. ASL was chosen because clear reference videos exist for every sign.
  The report states this and explains that the same pipeline can be retrained
  on PSL signs with new recordings.
- Trained on two signers (the team). Accuracy for other people is reported
  separately (cross-signer check, 12.3) and will be lower.
- Signs were learned from videos by hearing students; they may differ from
  how native signers perform them.

## 3. Sign set

Every sign is learned from one ASL reference video (for example an online
ASL dictionary or a well-known ASL teaching channel), and both team members
practise it together until they perform it the same way. Each sign gets a
one-page spec in `ml/signs/<id>.md`: reference video link, handshape,
location, movement, one or two hands, start pose, end pose, typical duration.

Candidate list (finalised at Gate 2):

| # | id | Sign | Category | Hands | Location | Movement | Main risk |
|---|----|------|----------|-------|----------|----------|-----------|
| 1 | hello | Hello | Greetings | 1 | forehead | salute outward | **same handshape and similar outward movement as Thank you, differs mainly by location** |
| 2 | thank_you | Thank you | Greetings | 1 | chin | flat hand outward and down | see Hello; also close to Water (same location) |
| 3 | please | Please | Greetings | 1 | chest | flat hand circles | **same location and motion as Sorry, differs only by handshape** |
| 4 | sorry | Sorry | Greetings | 1 | chest | fist circles | see Please |
| 5 | yes | Yes | Needs and answers | 1 | neutral space | fist nods at the wrist | |
| 6 | no | No | Needs and answers | 1 | neutral space | index and middle close on thumb | needs fine finger detail |
| 7 | help | Help | Needs and answers | **2** | neutral space | thumbs-up fist on flat palm, both lift | needs two-hand features |
| 8 | water | Water | Needs and answers | 1 | chin | W handshape taps (dynamic) | close to Thank you |

Rules for the final list:
- Every pair of signs must differ in at least two of: handshape, location,
  movement, number of hands. Two pairs differ in one only: Please and Sorry
  (handshape) and Hello and Thank you (location; both are a flat hand moving
  outward). Keep each pair only if the first confusion check (11.6) shows
  less than 10 percent confusion between them; otherwise replace one sign.
- Swap candidates (everyday ASL signs), with where they are made: Stop
  (edge of one hand onto the other palm), Bathroom (neutral space, T
  handshape shakes), Doctor (fingertips tap the other wrist), Again (bent
  hand onto the other palm), Wait (both hands in neutral space, fingers
  wiggle, hands apart), Friend (index fingers hook together). Avoid the
  face and chin cluster that already holds Hello, Thank you and Water: Eat
  and Drink (mouth), Home (mouth to cheek). Never Good while Thank you is
  in the set: in ASL, Good starts as the same flat hand moving out from the
  chin and is nearly the same sign. (v3.4 listed Good, Eat, Drink and Home
  without this warning.)
- At least one two-handed sign stays in the set, so the two-hand path is
  really tested. Help rests the dominant fist on the other palm, and
  MediaPipe often loses one of two touching hands. The spike tests Help
  (10.3 step 2); if one hand keeps dropping out, Help is swapped for Wait,
  whose hands never touch.
- All signs are treated as sequences. There is no separate static model.
- The two categories above feed the library chips (14.5). Each category
  must keep at least 3 signs (a unit test checks this).
- The ids are already in code (`features/library/domain/sign_catalogue.dart`).
  A swap changes the catalogue, its tests and `labels.txt` together.

## 4. Technical contracts

These are the rules that the Kotlin channel, the Dart app and the Python
training code must all follow. Python and Dart implement 4.2 and 4.4 line
by line, and the parity tests (13.6) prove they agree.

### 4.1 Coordinates and handedness (contract version 1)

- **Canonical frame**: upright (sensor rotation already applied) and **not
  mirrored**, as an observer standing at the camera would see the signer. For
  both the back camera and the raw front-camera stream this is what the
  sensor delivers after rotation. The mirrored front preview is a display
  effect only; the landmark overlay is mirrored when it is drawn on a
  mirrored preview, and never before.
- Rotation: Kotlin passes the camera's sensor orientation to MediaPipe with
  `ImageProcessingOptions.setRotationDegrees`, so returned landmarks are in
  upright coordinates. `image_w` and `image_h` are the upright size (portrait:
  width smaller than height).
- MediaPipe returns x and y normalised to [0, 1] by image width and height
  separately. Nothing else is applied in Kotlin.
- **Handedness**: MediaPipe documents its handedness label as if the input
  were a mirrored selfie image, so v3.5 expected it to be swapped on the
  unmirrored canonical frame. The spike showed otherwise (10.4, 6 Dec 2026):
  on the upright unmirrored frame the label already names the signer's real
  hand on both cameras. Kotlin maps `Right` to `"person_right"` and `Left`
  to `"person_left"`, with no swap. The ISLR data (12.0) follows the same
  convention.
- The app is locked to portrait (14.1), so the canonical frame is always
  portrait.
- Image sides: in the canonical frame the signer faces the camera, so the
  signer's right hand normally appears on the **left** half of the image
  (smaller x). Any rule that uses image position (4.4 step 3d) is written
  with this in mind. Pose names follow MediaPipe and mean the person's own
  side: `l_shoulder` is pose landmark 11, the signer's left shoulder, which
  appears on the right half of the image.
- Landmarker settings are part of the contract: hand detection, presence
  and tracking confidence 0.7 (min 0.5 only if the spike shows dropouts),
  `numHands` 2, pose lite model, plus the camera resolution preset and the
  MediaPipe delegate (CPU or GPU), both fixed at Gate 1 (10.3). Two
  delegates or two resolutions give slightly different landmarks, the same
  train/serve skew as two confidences. Capture and live use the same
  values, so training data and live input come from the same detector.
  They are written into every clip (4.3) and into `model_info.json` (4.5),
  and the live screen sends the values from `model_info.json` to Kotlin at
  `start`, so the app can only run the detector the model was trained on.

### 4.2 Frame rate and windows (contract version 1)

- **Model rate F**: fixed at Gate 1 from the measured processing rate of the
  test phone. Default F = 15 Hz; if the phone cannot sustain 15, use 12 or
  10. F is written to `model_info.json` and used by capture, training and
  inference.
- **Window**: T frames, starting value round(1.6 s x F) (24 at 15 Hz). T is
  fixed at Gate 2 from data (12.1): the 90th percentile of the measured
  active-segment durations of sessions 1 to 3, rounded to whole frames and
  kept between 1.2 s and 2.4 s, so most windows can hold a whole sign.
- F and T are **read from `model_info.json`** at load time and passed into
  the Dart contract code; they are not Dart constants. A file that disagrees
  with the model's input shape is a runtime error on the live screen
  (4.5), not an assert.
- **Input rate**: the landmark source does not throttle to exactly F.
  Sampling a grid at the same rate as a jittery input repeats one frame and
  skips the next. The source aims for about 1.5 x F (or every frame, if the
  phone keeps up), with at most one frame in flight, and the grid picks F
  per second from that.
- **Resampling** (same code in Python and Dart): build frames on a fixed time
  grid with step 1/F seconds. Each grid frame takes the most recent processed
  frame at or before that time (sample and hold). No interpolation, so the
  method is causal and identical offline and live.
- **Missing hand**: if a hand slot was filled within the last 2 grid frames,
  hold its last values; otherwise the slot is empty (zeros, presence 0).
- **Missing pose**: hold the last pose for up to 1 s. With no pose for more
  than 1 s the recogniser does not classify and the live screen shows "Step
  back so your shoulders are visible". Pose runs on every second processed
  frame (10.2); a frame without a fresh pose carries `"pose": null`, and
  only this contract code holds the old value. Kotlin never repeats a pose,
  otherwise the age of a held pose would be unknown.
- The stabiliser (13.3) works in seconds, never in frame counts, so it does
  not change if F changes.
- **When a window may be classified** (one function, `canClassify`, in
  both languages): the window holds T grid frames since the last reset,
  and the newest frame has a pose (fresh or held, no gap over 1 s).
  Training and evaluation use only windows that pass the same check, so
  the model never learns from windows the app would never show it (for
  example a "none" clip with nobody in view has no shoulders).
- **Resets**: the window is emptied on session start, camera switch, wake
  from idle and resume after a pause (13.3), so one window never mixes two
  cameras or two frame rates.
- **Ticks run on frame time, not on a timer**: a classification tick
  happens on the first grid frame at or after the next multiple of
  `tick_s` (4.5) on the session clock (4.6). A wall-clock `Timer` would
  place ticks differently on every run, so the Dart event list could never
  equal the Python simulation, and replay could not run faster than real
  time (13.6).

### 4.3 Clip file format (schema 1)

One JSONL file per recording session, one clip per line, gzip-compressed on
the laptop (`.jsonl.gz`). Path on the phone:
`<external files dir>/clips/<signer>_<session>.jsonl`.

```
{"schema": 1, "contract": 1, "sign": "thank_you", "signer": "S01",
 "session": "s04", "camera": "front", "image_w": 480, "image_h": 640,
 "target_fps": 15, "device": "<model>", "app_version": "0.2.0+3",
 "dominant_hand": "right",
 "landmarker": {"hand_det": 0.7, "hand_presence": 0.7, "hand_track": 0.7,
                "num_hands": 2, "pose": "lite", "delegate": "cpu",
                "resolution": "medium"},
 "recorded_at": "2026-12-20T15:04:05",
 "frames": [{"t_ms": 0,
             "hands": [{"side": "person_right", "score": 0.97,
                        "lm": [[x, y, z], ... 21 points]}],
             "pose": {"nose": [x, y, v], "l_shoulder": [x, y, v],
                      "r_shoulder": [x, y, v]}}, ...]}
```

- `t_ms` is the frame's timestamp (4.6) relative to the first frame of the
  clip, so resampling (4.2) is by real time, not by frame index.
- `v` is the pose landmark visibility. `pose` is `null` on frames without a
  fresh pose (4.2).
- Numbers are written with 5 decimals (about 0.003 px at 640 px), which
  keeps the files small; Python and the Dart replay read the same rounded
  values.
- Writing: a clip is appended as one complete line only after it is
  recorded. The capture screen keeps the byte offset before the last line,
  so "discard last clip" truncates the file to that offset. Loaders check
  every line and report a broken one (for example a half-written last line
  after a crash) instead of stopping.
- `dominant_hand` (`right` or `left`) is the signer's dominant hand chosen on
  the capture screen; 4.4 step 2 reads it. Live input takes it from the
  `dominant_hand` setting (14.9).
- Continuous test recordings (11.5) use the same frame format with
  `"sign": "_continuous"` and an extra `"script"` field listing the signs in
  the order they were performed.
- Raw landmarks only, never features, so feature code can change without
  recollecting. Never images or video.
- Each session also gets one row in `ml/data/sessions.csv`: signer, session,
  split, date, room, light, background, distance, sitting or standing,
  camera, held or propped, sleeves, notes. `split` is `dev`, `test`,
  `lefthand`, `continuous_dev` or `continuous_test` and is filled in
  **before** the session is recorded (12.3), so the test sessions are
  provably chosen before any model has seen data.
- Session ids: `s01` to `s08` for sign sessions, `s01b` to `s03b` for
  make-up sessions after a sign swap (11.1), `l01` for the left-hand
  session, `c01` to `c03` for continuous recordings, and `x01` upward for
  the spike's sample clips, which are never trained on (their detector
  settings may differ from the final contract).

### 4.4 Feature vector (feature version 1)

Per grid frame, in this order:

1. **Aspect ratio**: multiply every x by `image_w / image_h` so x and y are
   in the same units before any distance is computed.
2. **Dominant hand canonicalisation**: if the signer is left-handed (a
   setting, stored per clip at capture), mirror x (`x = aspect - x`) and swap
   `person_left` and `person_right`. After this step the dominant hand is
   always "right". Left-handed users are handled only by this step; there is
   no mirroring augmentation (see 12.2).
3. **Slot assignment** (dominant slot, non-dominant slot), in this order:
   a. two hands with different sides: by side;
   b. one hand with side score at least 0.8: by side;
   c. otherwise (one unsure hand, or two hands with the **same** side
      label): from the previous grid frame. One hand goes to the slot whose
      previous wrist is nearest; two hands take the one of the two possible
      assignments with the smaller summed wrist distance (ties: dominant
      slot to the smaller x);
   d. no previous frame: one hand by which side of the shoulder midpoint
      the wrist is (after step 2, a wrist with smaller x than the midpoint
      is the dominant slot, see 4.1 image sides); two hands by x order, the
      smaller x is dominant.
   This removes the slot flipping caused by MediaPipe's handedness noise.
   A slot held under 4.2 counts as "previous" for rule c.
4. **Hand shape**, per hand: the 21 (x, y) points minus the wrist, divided by
   the palm size. 42 values. Palm size is the **3D** distance from the
   wrist to the middle-finger MCP, using z multiplied by `image_w /
   image_h` like x (MediaPipe gives z on roughly the same scale as x). A 2D
   palm size shrinks when the hand turns edge-on and would blow up the
   shape values exactly during signs that rotate the palm (Hello, Thank
   you). z is used only for this scale, not as a feature.
5. **Hand location**, per hand: wrist minus shoulder midpoint, divided by
   shoulder width. 2 values. This carries where the hand is (forehead, chin,
   chest) and how it travels.
6. **Presence flag**, per hand: 1 value.

Guards (same in Python and Dart): palm size and shoulder width are clamped
to at least 0.02 (normalised units) before dividing, so a hand seen edge-on
or a side-on body never produces infinities. A frame whose shoulder width is
below the clamp counts as "no pose" for 4.2.

45 values per hand, 90 per frame. Empty slot: 45 zeros. The wrist's own
two shape values are always 0 (the wrist minus itself); they stay so the
layout is simple, which means the `Normalization` layer must floor the
standard deviation (Keras does, with epsilon). The export check (12.5)
asserts that the model gives no NaN or infinite output on the fixtures. `z` is left out at
first; it may be added later only if held-out accuracy improves, and that
change bumps the feature version.

The nose is recorded in every clip but not used by feature version 1. It
is kept for one planned comparison (12.2): wrist minus nose, divided by
shoulder width, as 2 extra values per hand (feature version 2, 94 values),
which may separate the face signs (Hello at the forehead, Thank you and
Water at the chin) better than the shoulder anchor. Version 2 replaces
version 1 only if it wins on the out-of-fold results.

Standardisation (mean and standard deviation per feature) is **not** done in
Dart. It is a `Normalization` layer inside the model, fitted on the training
data, so Dart passes the raw 90 values.

### 4.5 Model files

All three are generated by `ml/src/export.py` and copied to
`signvoice/assets/models/`:

- `signs.tflite`: input `[1, T, 90]` float32, output `[1, C]` softmax.
- `labels.txt`: one id per line in output order; line 1 is `none`.
- `model_info.json`:
  ```
  {"feature_version": 1, "contract": 1, "fps": 15, "window": 24,
   "feature_size": 90, "labels": ["none", "hello", ...],
   "thresholds": {"hello": 0.80, ...},
   "stabiliser": {"tick_s": 0.2, "streak": 3, "gap_s": 0.5,
                  "repeat_gap_s": 1.0, "no_hands_s": 1.0},
   "landmarker": {"hand_det": 0.7, "hand_presence": 0.7, "hand_track": 0.7,
                  "num_hands": 2, "pose": "lite", "delegate": "cpu",
                  "resolution": "medium"},
   "epochs": 40, "seed": 7, "python": "3.12.x", "tensorflow": "2.x.y",
   "numpy": "2.x.y", "trained_at": "2027-01-05",
   "git_commit": "<hash>", "test_accuracy_dev_model": 0.93,
   "cross_signer_accuracy": 0.78}
  ```

`model_info.json` is the single home of every tuned number: thresholds and
the stabiliser timings (13.3) are read from it by both the Dart app and
`stabiliser_sim.py`, so the two can never use different values.

`SignClassifier` checks at load time that the output size equals the label
count, that the model's input shape equals `[1, window, feature_size]`,
that `feature_version` and `contract` equal the Dart constants, and that
`labels` matches `labels.txt` and the sign catalogue. Any mismatch is a
clear error on the live screen, not a silent wrong answer. These are
runtime checks, not asserts, because they depend on files (CLAUDE.md
section 6).

### 4.6 Recognition event

`RecognitionEvent { signId, confidence, firedAt, processingMs }`, published
on one stream per recognition session. The live screen, TTS, vibration and
history all listen to it. `processingMs` is the time from the arrival
of the newest frame in the winning window to the event, on the session
clock below (shown in Settings > About, 14.10).

Clocks (rewritten in v3.4): the Flutter `camera` plugin's `CameraImage` has
**no frame timestamp** (its fields are format, size, planes, aperture,
exposure time and sensitivity), so with Option A there is no camera time to
use. Each recognition or capture session therefore starts one monotonic
`Stopwatch` in Dart, and every frame is stamped with it when it arrives.
That one stamp is the frame time everywhere: it is sent to Kotlin and
passed to `detectForVideo` (in milliseconds, strictly increasing), it is
`t_ms` in clips, and `processingMs` is the same stopwatch at the event
minus the stamp of the newest frame in the winning window. One clock, no
conversion. With Option B, Kotlin uses the CameraX `ImageProxy` timestamp
instead and sends it with the landmarks; the rule "one clock per session"
stays. `firedAt` is wall-clock `DateTime` and is used only for history.

## 5. Repository and folder layout (target)

```
mobile project/
  CLAUDE.md
  implementation.md                 <- this file
  SignVoice Project Proposal.pdf/.docx
  tools/
    check.ps1                       analyze, format check, flutter test, pytest
    push-fixtures.ps1               adb push of replay and parity fixtures (13.6)
  ml/                               Python training code (laptop only)
    requirements.txt                pinned versions
    signs/<id>.md                   one spec per sign
    data/raw/<signer>_<session>.jsonl.gz   committed (11.7)
    data/sessions.csv               conditions of every session
    data/segments_overrides.csv     manual fixes to automatic segmentation
    src/contract.py                 resampling and slots (4.2, 4.4)
    src/features.py                 feature extraction (4.4)
    src/segment.py                  sign onset and offset per clip (12.1)
    src/train.py, evaluate.py, export.py, stabiliser_sim.py
    tests/                          pytest for features and segmentation
    fixtures/                       parity fixtures shared with Dart tests
    reports/                        data note, eval notes, acceptance log
  assignments/assignment-NN/        one folder per remaining course assignment
  report/                           final report source and A4 PDF (15.5)
  signvoice/
    android/app/src/main/
      AndroidManifest.xml           portrait, VIBRATE, TTS queries, removals
      assets/models/                hand_landmarker.task, pose_landmarker_lite.task
      kotlin/com/signvoice/signvoice/
        MainActivity.kt             registers the channels
        LandmarkerChannel.kt        MediaPipe hand + pose on a background queue
        DeviceChannel.kt            vibrate, keep screen on, open TTS settings, media volume
    assets/
      models/signs.tflite, labels.txt, model_info.json
      signs/<id>.webp               how-to-sign animations recorded by the team
      branding/icon.png             launcher icon source (not bundled), drawn
                                    by tools/branding/make_icon.py
      branding/icon_foreground.png  adaptive icon foreground (not bundled)
      fonts/                        Plus Jakarta Sans TTFs and OFL.txt (licence page)
    lib/
      main.dart                     bootstrap (14.1)
      app.dart                      MaterialApp, routes, AppScope
      core/
        constants/, theme/          (existing)
        app_scope.dart              InheritedWidget giving access to services
        services/settings_store.dart
        services/app_database.dart
        services/tts_service.dart
        services/device_channel.dart
        widgets/                    shared widgets (empty, error, loading)
      features/
        onboarding/
        recognition/                shared by translate, practice and capture
          domain/landmark_frame.dart         one frame of hands and pose (plain Dart)
          domain/contract.dart               resampling and slots (4.2, 4.4)
          domain/frame_features.dart         feature extraction (4.4)
          domain/model_info.dart             parsed model_info.json and its checks (4.5)
          domain/sign_classifier.dart        interface only
          domain/prediction_stabiliser.dart  state machine (13.3)
          domain/recognition_event.dart
          data/landmark_source.dart          interface (13.1)
          data/platform_landmark_source.dart Kotlin channel and camera preview
          data/replay_landmark_source.dart   replays JSONL clips
          data/tflite_sign_classifier.dart   TFLite implementation (native plugin)
          presentation/recognition_session.dart  controller: wires source,
                                             features, model, stabiliser
          presentation/landmark_overlay.dart
        translate/
          presentation/live_translation_screen.dart
        capture/                    debug-only data capture screen
        library/domain/sign_catalogue.dart   the 8 signs (exists, 9.7)
        library/  history/  settings/  practice/
        home/  shell/               (existing)
    test/                           host tests (no native code)
    integration_test/               on-device tests (TFLite, MediaPipe)
```

Layer rule check (CLAUDE.md section 6, fixed in v3.4): v3.3 put the TFLite
implementation and `RecognitionSession` in `domain/`, but TFLite is a native
plugin and the session depends on `LandmarkSource`, whose interface returns
a `Widget` preview. Both now sit outside `domain/`, so everything in
`recognition/domain/` stays plain Dart and runs in laptop tests.
`LandmarkSource.start` takes the project's own `CameraFacing` enum (front,
back), not the `camera` package's `CameraLensDirection`, so the interface
does not import the camera plugin.

Already removed in 9.7: `placeholder_screen.dart`, the old dashboard
widgets and `home_content.dart`, and the whole `assets/images/` folder
(stock photos and `CREDITS.md`). `CREDITS.md` comes back under
`assets/signs/` when the team records the sign animations (14.6).

## 6. Decisions

| id | Decision | Status |
|----|----------|--------|
| D0 | Vocabulary size and choice | Done: 8 core everyday signs, stretch 15 |
| D1 | Sign language | Done: ASL (limitation noted in 2.4) |
| D2 | Android applicationId | Done: keep `com.signvoice.signvoice`. Never change it later: that moves the app's data folder and loses unpulled clips. TODO comments removed 6 Dec 2026 (9.3) |
| D3 | Test phone | Done: Samsung Galaxy A15 (SM-A155F), Android 17, API 37; chipset (expected MediaTek Helio G99) and RAM recorded at Gate 0 with `getprop` |
| D4 | Spoken and displayed language | English first; Urdu as a Could item |
| D5 | How landmarks reach Flutter | Done (spike, 6 Dec 2026): Option B. Kotlin owns CameraX, the preview is a Flutter texture, only landmarks cross the channel (10.4) |
| D6 | Packages (section 7) | Done (user, 6 Dec 2026): the whole section 7 list approved as a set; each package is still added only in the step that needs it, with its version pinned |
| D7 | Who builds what | Done: one developer builds the whole app; the teammate is the second signer for recordings and tests (section 18) |
| D8 | How the finished app is shared | Done: release APK file given to the teammate when the project is complete (16.3) |
| D9 | (number retired in v3; not reused, so older notes stay unambiguous) | |
| D10 | Permission handling | Done: add `permission_handler` (7) |
| D11 | No login or accounts | Done (2.3) |
| D12 | Model rate F | Done (spike, 6 Dec 2026): F = 10 Hz, T = 16, from the measured p10 of 10 to 12 fps (10.4) |
| D17 | Training data | Done (user, 6 Dec 2026): train on the public Google ISLR dataset (Kaggle `asl-signs`, 21 signers, about 380 clips per sign) instead of recording 180 clips per sign ourselves. Sorry and Help are not in it and were swapped for Bye and Sick. The team records only what the dataset lacks, and only if live testing shows the need (12.0) |
| D13 | Visual direction | Done (9.7): palette taken from the launcher icon (deep teal, mint, cream), no stock photos, a drawn hand-landmark illustration instead, honest placeholder content only. Replaced by D18 |
| D18 | Visual direction v2 | Approved by the user on 12 Dec 2026 from local previews: pastel bento (near-black hero, rose, sky, lilac and peach tints, no yellow or gold, no green theme), a dark theme with a System, Light, Dark setting, Plus Jakarta Sans instead of Figtree; the animated 3D hand stays on Home; no feature removed (14.13) |
| D19 | Visual direction v3 | Chosen by Abdul Mateen on 13 Dec 2026 from local mock-ups, with Abdul Ahad's freedom over the colours: folders, cream and forest green with yellow, six bright folder colours, drawn hands, one bold font, a new logo and a moving splash (14.14). Replaces D18; lifts the ban on green, teal, yellow and gold |
| D14 | Which model ships | Done (changed in v3.4 by the user): choose everything on the development sessions, evaluate that model once on the untouched test sessions, then retrain with the same settings on **all** sessions and ship that model. The test numbers are reported as the estimate for the method; the acceptance test (15.1) and the continuous recordings (never trained on) give the numbers of the shipped app. The replay test (13.6) compares Python and Dart on the same model, so it stays valid. v3.3 shipped the development-only model, which threw away a third of the data of a two-signer model for no gain in honesty |
| D15 | App version shown in About | Done: `AppInfo.version` constant, kept equal to `pubspec.yaml` by a unit test (`test/domain/app_info_test.dart`); no `package_info_plus` |
| D16 | Classifier runtime | Done (user, v3.4): `tflite_flutter` first, because the proposal promises a TFLite classifier; pure Dart inference stays the fallback (7). Checked 5 Dec 2026: its last release (0.12.1) is about 13 months old, so the spike must prove it builds with AGP 9.1 and is 16 KB aligned |

## 7. Packages and native dependencies

Each one is confirmed with the user before it is added (CLAUDE.md rule).
Versions are pinned in `pubspec.yaml` when added; `pubspec.lock` is
committed.

The "Added in" column uses the steps of section 8, not phase numbers:
phases overlap (screen work of Phase 5 starts in step 3), and v3.3's phase
column scheduled `permission_handler` after the onboarding screen that
needs it.

| Package | What it does in SignVoice | Added in |
|---|---|---|
| `camera` | Live preview and the frame stream (Android backend is CameraX) | Step 2 (spike) |
| `tflite_flutter` | Runs `signs.tflite` (D16). Added in the spike so its build with AGP 9 is proven early | Step 2 (spike) |
| `path_provider` | External files folder for captured clips | Step 2 (spike sample clips) |
| `permission_handler` | Camera permission status including "permanently denied" and "restricted", and opening app settings (D10). Needed by onboarding (14.3) and the live screen (13.4) | Step 3 |
| `shared_preferences` | Settings and the "onboarding done" flag | Step 3 |
| `flutter_tts` | Speaks the recognised phrase with the phone's built-in voice | Step 3 |
| `sqflite` | On-phone database for history and practice attempts | Step 4 |
| `sqflite_common_ffi` (dev) | History repository tests on the laptop | Step 4 |
| `integration_test` (Flutter SDK, dev) | On-device tests that need TFLite and MediaPipe | Step 5 |
| `flutter_launcher_icons` | Generates the launcher icon; dev_dependency (already added, 9.2) | Step 1 (done) |
| Android `com.google.mediapipe:tasks-vision` (Gradle, not pub) | Hand and pose landmarks. Pin one exact version that ships 16 KB-aligned native libraries | Step 2 (spike) |

Not needed, on purpose:
- No state management package: `ChangeNotifier`, `ListenableBuilder` and one
  `AppScope` InheritedWidget (14.2).
- No routing package: `Navigator.push` with `MaterialPageRoute`.
- No `video_player`: sign animations are animated WebP, which `Image.asset`
  plays.
- No `wakelock_plus` or `vibration`: `DeviceChannel.kt` sets
  `FLAG_KEEP_SCREEN_ON` and calls the system vibrator; both are a few lines.
- No `flutter_native_splash`: the Android 12+ splash is three style
  attributes (15.2).
- No `drift`: needs code generation; two small tables do not justify it.

Native library alignment: every `.so` in the release APK must be 16 KB
aligned (9.3). Plugins that ship prebuilt libraries (`tflite_flutter` bundles
its own TFLite runtime) are the usual offenders, so the spike checks the
release APK with `zipalign -c -P 16` (10.3 step 5); a misaligned library
counts as "does not build" below.

Fallback if `tflite_flutter` does not build with AGP 9.1 / Kotlin 2.4, is
not 16 KB aligned, or is unmaintained when checked: export the trained weights to JSON and run the
small model in pure Dart (a 1D convolution network of about 50k parameters
runs in a few milliseconds), keeping the same `SignClassifier` interface and
parity tests. Second fallback: run the TFLite model in Kotlin with LiteRT on
the existing channel. The report then explains the choice.

## 8. Order of work

No dates. The phases run in this order, and each one ends at its gate. Steps
on the same line can be done in any order.

| Step | Recognition work | App work | Gate |
|------|------------------|----------|------|
| 1 | Environment (9.6) | Phase 0 cleanup, CLAUDE.md, sign specs, learn the 8 signs | 0 |
| 2 | Phase 1 spike: Option A, then B if needed; release build; sample clips and `adb pull` check; decide F (10) | | 1 |
| 3 | Phase 2: capture screen, recording sessions, continuous recordings, early confusion check, T from segment durations (11, 12.1) | Phase 5 part 1: bootstrap, AppScope, onboarding, settings store, live screen UI on replay source and fake classifier, TTS service (14.1 to 14.4, 14.7) | 2 |
| 4 | Phase 3: segmentation, grouped CV, test evaluation, final retrain on all sessions, export, parity fixtures (12) | Phase 5 part 2: history and database, sign animations in the library (the library itself exists, 9.7), practice mode, dashboard real data (14.6 to 14.12) | 3 |
| 5 | Phase 4: Dart pipeline, on-device tests, stabiliser tuning, latency measurement (13) | Integration with the real recogniser, release build check, splash | 4, 5 |
| 6 | Phase 6: acceptance test, retrain if needed, performance run | Polish, dark theme, accessibility, widget tests, report | 6 |
| 7 | Release APK, demo rehearsal, share the APK (16.3) | | |

Testing order for all app work: browser at phone size first, then the
phone (16.4).

Progress (6 Dec 2026): with the ISLR data (D17) replacing the team's
recording sessions, steps 3 and 4 merged. Done on the laptop: the Dart
pipeline with Python parity (13.2, 13.6 host tests), the TFLite classifier
and model checks, `RecognitionSession` with permission, lifecycle and error
states (13.1, 13.4, 13.5), the live screen (14.4), TTS (14.7),
`DeviceChannel` (vibrate, keep screen on, TTS settings, media volume),
settings (14.9), onboarding (14.3), history on sqflite (14.8, 14.11) and the
dashboard's real recent translations (14.10). Not done: practice mode
(14.12), sign animations (14.6, needs team recordings), the on-device
tests and Gate 4 measurements (13.6, 13.7), which wait for the phone.

Recording sessions are easier with two people (one signs, one watches the
capture screen's warnings), but the capture loop (11.1) lets one person
record alone. Plan the teammate's sessions before step 3.

If other course assignments come up, map their requirements onto the
current step instead of starting separate work.

## 9. Phase 0: Housekeeping and environment

### 9.1 Workspace (current state, checked 5 Dec 2026)

- Already gone from disk: `assignments/`, `tools/screenshots/`,
  `Assignment 02-BCS-5-MAD.pdf`, `app-project-briefs.html`.
- `assignments/` was never tracked by git, so the Assignment 2 report,
  `build-report.js` and the PDF cannot be restored from the repo. If needed,
  take them from the CU portal submission or a team member's machine.
- The deletion of `tools/screenshots/` and `app-project-briefs.html` was
  committed on 6 Dec 2026. `shoot.js` can be read back with
  `git show b2ea5d4:tools/screenshots/shoot.js` (the first commit) if the
  report tooling (15.5) wants to reuse it.
- Everything up to v3.4 (icon, UI refresh, tests, skills, plan) was
  committed in 29 small commits and pushed to the private GitHub
  repository (`origin`) on 6 Dec 2026 (16.2).

### 9.2 Launcher icon (done 5 Dec 2026, committed 6 Dec 2026)

The earlier state (WhatsApp JPEG source inside the bundled `assets/images/`,
`#hexcode` placeholders, a second icon name, the package under
`dependencies`) has been fixed:

- `flutter_launcher_icons` is under `dev_dependencies`.
- Sources are `assets/branding/icon.png` and `icon_foreground.png` (1024 px).
- `flutter_launcher_icons.yaml`: `android: true` (one icon name,
  `ic_launcher`), `min_sdk_android: 24`, adaptive background `#032A2A` (the
  icon's own ink colour, now also `AppColors.ink`), web colours `#032A2A`.
  The `windows` and `macos` sections are gone.
- `web/manifest.json`: name and short name "SignVoice", colours `#032A2A`.
- Generated files (`mipmap-*`, `drawable-*`, `mipmap-anydpi-v26`,
  `values/colors.xml`, iOS and web icons) are never edited by hand; re-run
  `dart run flutter_launcher_icons` instead.

Still to check on the phone: the foreground PNG has an opaque
background rather than a transparent one. It works because the background
colour matches, but on launchers with a small mask the corners of the
artwork could clip. Look at the icon on the phone's home screen (round and
squircle masks); if it clips, export the foreground with transparency and
the mark inside the central 66 percent, and regenerate.

Replaced on 12 Dec 2026 (14.13, Q2 follow-up): the user asked for a new
logo. `tools/branding/make_icon.py` draws it (a raised hand whose fingers
are level bars, two sound arcs beside it; lilac #C3B1F5 and sky #9CC4F2
on ink #0E0E10) and writes both sources. The foreground is now
transparent and measured inside the safe zone (farthest pixel 297 px from
the centre, the 66 dp circle is 313 px), so the clipping note above is
closed. Adaptive background and web colours are `#0E0E10`. The in-app
`BrandMark` paints the same shapes.

### 9.3 Android project settings

- `minSdk`: Flutter 3.47 already defaults to 24 (`flutter.minSdkVersion`),
  which MediaPipe Tasks needs. Write `minSdk = 24` explicitly in
  `android/app/build.gradle.kts` so a future Flutter default cannot silently
  change it.
- `applicationId`: keep `com.signvoice.signvoice` (D2). Delete the template
  TODO comments. (Both this and the explicit `minSdk = 24` above were done
  on 6 Dec 2026.)
- Portrait lock: done in 9.7 (`android:screenOrientation="portrait"` on the
  activity and `SystemChrome.setPreferredOrientations` in `main.dart`). Note: from Android 16 with target SDK 36 the system
  ignores orientation locks on large screens (600 dp and wider); phones are
  not affected.
- Target SDK 36 means edge-to-edge is enforced: no content may sit under
  the status or navigation bar. Tab screens get this from their `AppBar`
  and the shell's `NavigationBar`; pushed screens without a bottom bar wrap
  their body in `SafeArea(top: false)`; the live screen draws the preview
  behind the system bars with its overlays inside `SafeArea`.
- Target SDK 36 also turns on predictive back. Never override
  `onBackPressed` in Kotlin; handle back in Flutter with `PopScope` (the tab
  shell already does: back on a non-home tab returns to Home). The live
  screen uses `PopScope` to stop the camera before the route pops.
- Release builds keep 16 KB page alignment (the default with AGP 9 and NDK
  28) even though this phone uses 4 KB pages: Google Play requires it and
  newer phones use 16 KB. Check native libraries with
  `zipalign -c -P 16 -v 4 app-release.apk` in 15.4.

### 9.4 Repository hygiene

- The root `.gitignore` only lists `node_modules/`. Add: `ml/.venv/`, `**/__pycache__/`, `*.jks`,
  `*.keystore`, `signvoice/android/key.properties`, `report/node_modules/`,
  and `ml/data/raw/incoming/` (the uncompressed pulls; only the
  `.jsonl.gz` files are committed).
- Create `tools/check.ps1` (16.1).
- The small commits this section asked for are done (9.1).

### 9.5 Update CLAUDE.md (stale facts)

Done on 5 Dec 2026 (sections 1 to 11 match this plan). Keep it current at
the end of every session. The original list, for reference:

- Remove the Assignment 2 report and screenshot tool instructions, the
  workspace layout entries that no longer exist, and the "launcher icon not
  done" debt item.
- Record: ASL, the 8-sign scope, no login, the folder layout of section 5,
  the package list as it is approved, the test phone model, the decisions in
  section 6, and that `implementation.md` is the roadmap.
- Screenshots for future reports come from the real phone with
  `adb exec-out screencap -p > shot.png`, since the camera does not work in
  the web build.

### 9.6 Environment

State on 5 Dec 2026 (done unless marked):

- `flutter doctor`: no issues. There is no Android Studio; the Android SDK
  sits in `%LOCALAPPDATA%\Android\Sdk` with platform 36, build-tools
  36.0.0, platform-tools, cmdline-tools and NDK `28.2.13676358`, licences
  accepted. Flutter uses JDK 21 (`flutter config --jdk-dir`); the Gradle
  files compile to Java 17 bytecode, which JDK 21 handles. The `java` on
  PATH is 1.8, so run `sdkmanager` with `JAVA_HOME` pointing at JDK 21.
- Phone: USB debugging on, `adb devices` lists it (serial in CLAUDE.md).
  Still to record: chipset and RAM (`adb shell getprop ro.soc.model`,
  `adb shell cat /proc/meminfo`).
- Install builds with `adb install -r <apk>`, which keeps the app's data.
  `flutter install` may uninstall first, which would delete recorded clips
  once Phase 2 starts (11.2).
- To do: Python venv. The laptop has 3.13, 3.14 and 3.15, and `uv`.
  TensorFlow does not support the newest Pythons quickly, so create the venv
  with a version that the current TensorFlow release lists as supported
  (3.12 is the safe choice): `uv venv ml/.venv --python 3.12`. Pin every
  package in `ml/requirements.txt`. Training runs on CPU; the models are
  small. Disk space on C: is tight (12 GB free on 5 Dec 2026, 96 percent
  used): TensorFlow with its dependencies takes 1 to 2 GB and the first
  release build with MediaPipe adds Gradle caches, so check `df -h /c`
  first and keep only one venv.
- To do: `scrcpy` (open source, works over USB, offline) for mirroring the
  phone during the demo and for screen recordings (15.6), and `ffmpeg` for
  converting sign animations to WebP (14.6). Ask before installing either.
- Permission notes (Android 11 and newer, so also this phone): the camera
  prompt offers "Only this time", and Android also auto-revokes permissions
  of apps unused for months, so the app must expect the permission to be
  gone after any restart and check it each time the live screen opens
  (13.4). No
  storage permission is needed because clips go to the app's own external
  files folder. That `adb pull` can still read
  `/sdcard/Android/data/<package>/` on Android 17 is assumed, not proven:
  the spike checks it (10.3 step 7). Fallback: store clips in the app's
  internal files folder and copy them with
  `adb exec-out run-as com.signvoice.signvoice cat files/clips/<file> > <file>`
  (works for debug builds, which the capture screen always is).

Gate 0: `flutter doctor` is green for Android (done); the current app runs
on the phone (done, 9.7); phone model recorded (done; chipset and RAM still
open); phone screen size and density for the browser preview recorded
(16.4, open); `build.gradle.kts` cleaned (9.3, done 6 Dec 2026);
`.gitignore` extended (9.4, done 6 Dec 2026); icon work fixed and committed
(done, mask check on the phone open); D6 approved (done 6 Dec 2026); CLAUDE.md current
(done); `tools/check.ps1` passes (done 6 Dec 2026: 22 tests and the web
build).

### 9.7 UI review and refresh of the existing app (done 5 Dec 2026)

Before any feature work, the Assignment 2 dashboard was reviewed on the
phone (screenshots were in `report/screenshots/ui-before/`, removed
13 Dec 2026; recover with `git show 254cc11:<path>`). It looked like a
template and claimed things the app cannot do.

Findings:

1. False content: "50 signs", "126 phrases spoken", "0.8 s response",
   "under two seconds", "8 of 12 practised", "Fingerspelling 26", three
   invented recent translations, and placeholder tabs promising "50
   supported signs". The scope is 8 signs and nothing is translated yet.
2. Account traces that contradict 2.3: "Welcome back, Abdul", the "AM"
   avatar, a notifications bell.
3. Four unrelated stock photos (different light, colour and style). They
   read as clip art and added about 1 MB to the APK.
4. Typography: every body and label style inherited Material 3's default
   letter spacing (+0.25 to +0.5), so Figtree looked loose and cheap; an
   all-caps date eyebrow; headings of competing weights; stat labels that
   wrapped to two lines and made tiles uneven.
5. Structure: quick actions repeated the navigation bar; every block was the
   same white card; "Coming soon" SnackBars on most taps.
6. Brand: the app's cyan (`#0E7490`) did not match the new icon's deep teal
   and mint.

Changes made (no new packages, no feature code):

- Palette from the icon (`AppColors`): ink `#032A2A`, primary `#0F766E`,
  mint, cream. All text styles set `letterSpacing` explicitly (negative on
  headings, 0 on body). Chip, list tile, snack bar and button themes added
  so screens need no local styling.
- Home: an ink header that continues the app bar, with the eyebrow (Task
  2.5), heading (Task 2.3) and paragraph (Task 2.4); a drawn viewfinder
  showing MediaPipe's 21 hand landmarks and a sample phrase; "Start
  translating" (explains it arrives in the next build until 14.4 exists);
  three true facts (8 ASL signs, works offline, no account). Below: sign of
  the day, all signs as chips with "See all" (switches tab, 14.2), a recent
  translations empty state, a privacy note. Help icon in the app bar
  (14.10).
- Library tab: real catalogue (`features/library/domain/sign_catalogue.dart`,
  plain Dart, 14.5) with category chips and counts; a detail page with
  steps, handshape, location, movement and the rest-pose tip.
- History tab: honest empty state. Settings tab: recognition facts, help
  page (light, distance, background, pace, phone placement), privacy,
  about (version, team) and the licence page with the Figtree OFL licence.
- Portrait lock, back on a non-home tab returns to Home (`PopScope`),
  stricter lints from CLAUDE.md section 6 adopted, package imports
  everywhere, the stock photos and placeholder screen deleted.
- Tests: 9 catalogue unit tests, 8 widget tests (navigation, filtering,
  detail page, no invented numbers), and accessibility guideline tests
  (tap targets, labels, contrast) on all four tabs. `flutter analyze`
  clean, all tests pass (22 on 5 Dec 2026, including the D15 version test
  in `test/domain/app_info_test.dart`). (v3.3: `textMuted` darkened from `#66787A` to
  `#5E7072`, because the old value gave only 4.3:1 on the background colour
  for 13 sp text; the widget-test contrast check had not caught it.) After screenshots were in
  `report/screenshots/ui-after/` (removed 13 Dec 2026, still in commit 254cc11).

Still open from the review: dark theme (Should), Android 12+ splash with the
ink background (15.2), the sign animations that replace the monogram tiles
(14.6), and a large-text check at text scale 2.0 on the phone (15.1).

## 10. Phase 1: Technical spike (go / no-go)

The hardest unknowns come first: MediaPipe from Flutter, the coordinate
contract, the real frame rate, and whether every native package builds
together on this very new Gradle toolchain.

Try Option A first. Move to Option B as soon as A clearly cannot meet the go
criteria, rather than tuning A indefinitely.

### 10.1 Targeted reading

Read only the sources that answer this project's questions, and note each
finding with its link in a short "10.4 Spike findings" subsection added to
this plan (CLAUDE.md keeps only the resulting rules and numbers):
- MediaPipe hand landmarker and pose landmarker guides for Android and the
  official Android samples: running modes, `detectForVideo` and its
  monotonic timestamps, `ImageProcessingOptions` rotation, handedness
  convention, CPU and GPU delegates, model files.
- `camera` plugin README: `startImageStream`, `ImageFormatGroup.nv21`,
  sensor orientation, `enableAudio`, lifecycle handling.
- Flutter docs: platform channels including background task queues
  (`BinaryMessenger.makeBackgroundTaskQueue`), app lifecycle.
- `tflite_flutter` README, its issue tracker (AGP 8 and 9 problems, last
  release date) and examples.
- `flutter_tts`, `sqflite`, `permission_handler` READMEs (Android setup
  sections).

### 10.2 Options for landmarks (decision D5)

| Option | How | Pros | Cons |
|---|---|---|---|
| **A (try first)** | Flutter `camera` shows the preview and streams NV21 frames; Dart sends frames over a MethodChannel to Kotlin (one in flight, about 1.5 x F per second); MediaPipe returns landmarks | Camera, preview and UI stay in Flutter; one small Kotlin file | Each frame is copied native to Dart and back (about 0.5 MB per frame at 640 x 480); NV21 to RGB conversion in Kotlin; rotation handled by hand |
| B (fallback) | Kotlin owns CameraX and MediaPipe; preview reaches Flutter as a `Texture`; landmarks stream over an EventChannel | Fastest, no frame copies | More Kotlin, native lifecycle code |
| C | A pub.dev plugin for hand landmarks | Least code | Usually hands only, no pose; check maintenance and last release; most are experimental |

Option A implementation rules (these decide whether A passes):
- `CameraController(front, ResolutionPreset.medium, enableAudio: false,
  imageFormatGroup: ImageFormatGroup.nv21)`. `enableAudio: false` is
  required: the default asks for the microphone, which the app never uses.
  Measure `low` against `medium`: at 1.5 m the hands are small, so `low`
  (320 x 240) may lose finger detail.
- Back-pressure: at most one frame in flight. While Kotlin is busy, Dart
  drops new frames. Without this a queue builds up and latency grows without
  limit. Beyond that, drop frames only down to about 1.5 x F per second,
  not to F (4.2, input rate).
- The channel uses a background task queue, so MediaPipe never runs on the
  Android main thread. One single-thread executor owns both landmarkers.
- Reuse buffers in Kotlin (one `IntArray` and one `Bitmap`); no allocation
  per frame. Pose runs on every second frame; hands on every frame.
- Timestamps: `CameraImage` carries none, so Dart stamps each frame on
  arrival with the session `Stopwatch` (4.6) and sends the stamp with the
  bytes; Kotlin passes it to `detectForVideo` (strictly increasing, in ms)
  and returns it with the landmarks.
- Kotlin returns hands with `person_right` / `person_left` (4.1) and the
  three pose points, never the full 33-point pose.
- Channel contract (skill: `flutter-platform-integration`): the method
  names, argument maps and result shape are written in one doc comment at
  the top of both `platform_landmark_source.dart` and `LandmarkerChannel.kt`;
  `start` sends the contract version (4.1) and Kotlin refuses a mismatch;
  both sides validate every value; Kotlin errors come back as error codes
  that Dart maps to typed exceptions (`CameraUnavailable`,
  `LandmarkerInitFailed`, `ContractMismatch`) instead of raw
  `PlatformException`s. Pigeon was considered and rejected (code
  generation).
- Generations (skill: `dart-concurrency`): every camera start or switch gets
  a new generation number; each frame and result carries it, and Dart drops
  results from an old generation, so a slow reply after a camera switch can
  never reach the new window.

### 10.3 Spike tasks

1. Option A end to end: preview, frames, hand landmarker (2 hands), pose
   landmarker lite, landmarks drawn over the preview.
2. Rotation and mirroring: overlay lines up on both cameras. Verify the
   handedness rule of 4.1 and write the result into 4.1. Sign Help (two
   touching hands) 20 times and count the frames in which one hand is lost;
   write it into 10.4 (section 3 rule).
3. Add `tflite_flutter` and a dummy model with the right input shape; run one
   inference per window on the phone. This proves the whole native set
   (camera, MediaPipe, TFLite) builds together with AGP 9.1, Kotlin 2.4 and
   Gradle 9.3. If `tflite_flutter` fails, switch to the fallback in 7 now.
4. Measure on the phone and write down: processed fps (median and 10th
   percentile over 5 minutes), per-frame time in Kotlin, CPU against GPU
   delegate, phone temperature after 5 minutes (by hand, and
   `adb shell dumpsys thermalservice`). Also measure `low` against `medium`
   resolution, and the processed rate of the same code in a **debug** build,
   because the capture screen runs in debug (11.1). Fix the delegate and
   the resolution here (4.1).
5. Build a release APK (`flutter build apk --release`) and run it, to catch R8
   stripping MediaPipe classes now. Add keep rules to
   `android/app/proguard-rules.pro` if it crashes. Check 16 KB alignment of
   every native library with `zipalign -c -P 16 -v 4` (section 7). If
   MediaPipe cannot open its `.task` files from the APK (an error saying the
   asset "is probably compressed"), add
   `androidResources { noCompress += "task" }` to `build.gradle.kts`.
6. Check the merged release manifest (`build/app/intermediates/merged_manifest`):
   only CAMERA (plus VIBRATE later), no RECORD_AUDIO, no INTERNET. Remove any
   permission a library adds that the app does not use, with
   `tools:node="remove"`.
7. Record 5 to 10 sample clips in the 4.3 format with a minimal debug
   button. They become the first replay fixtures, so the live screen can be
   built before Phase 2. Pull them with `adb pull` from
   `/sdcard/Android/data/com.signvoice.signvoice/files/clips` to prove the
   copy path works on Android 17; if it is refused, switch to the `run-as`
   fallback (9.6) now, before any real session is recorded.
8. Decide F (4.2): the largest of 15, 12, 10 that the phone sustains at the
   10th percentile with two hands and pose.

Go criteria: processed rate at least F (10th percentile) for 5 minutes with
two hands and pose; overlay aligned on both cameras; handedness rule
verified; release build with camera, MediaPipe and TFLite runs; sample
clips copied to the laptop. If Option A
fails, try B. If B also fails, drop pose and use hand-only features (weaker
on location; the report says so).

### 10.4 Spike findings

Started 6 Dec 2026 on branch `feature/s2-landmark-spike`. Phone results are
filled in as each step is run on the Galaxy A15.

Setup facts (from the package sources and Maven, 6 Dec 2026):
- Versions: `camera` 0.12.2 with `camera_android_camerax` 0.7.6+4,
  `tflite_flutter` 0.12.1, `path_provider` 2.1.6, MediaPipe
  `tasks-vision` 1.3.0 (released 3 Dec 2026; the 0.10.x line is
  superseded). Models: `hand_landmarker.task` (float16, 7.8 MB) and
  `pose_landmarker_lite.task` (float16, 5.8 MB) from
  `storage.googleapis.com/mediapipe-models/.../latest/`.
- With `ImageFormatGroup.nv21`, the CameraX backend converts each
  YUV_420_888 frame to one NV21 plane in Kotlin and copies it to Dart
  (`ImageProxyUtils.getNv21Buffer`), row stride equal to the width. Option
  A therefore costs two copies per frame (native to Dart, Dart to the
  landmarker channel), as 10.2 expected.
- Rotation sent to MediaPipe: the camera's `sensorOrientation`, since the
  app is locked to portrait (device rotation 0) for both cameras.
- Handedness: Kotlin swaps MediaPipe's label (`Left` becomes
  `person_right`). Still to verify on the phone (step 2). The overlay draws
  the signer's right hand in mint and the left in cream to make the check
  quick.
- Dummy model for step 3: `ml/tools/make_spike_model.py`, Conv1D body with
  random weights, 49,993 parameters, 203 KB, input `[1, 24, 90]`, output
  `[1, 9]`.

Spike tool: Settings > Developer > Landmark spike (debug builds, or any
build with `--dart-define=SIGNVOICE_CAPTURE=true`). It switches camera,
resolution and delegate, shows processed fps (now, median, 10th
percentile), Kotlin time, round trip, dropped frames and frames with 0, 1
or 2 hands, saves the figures to `measurements/` in the app's external
files folder, runs the TFLite probe, and records 4 s sample clips into
`clips/<signer>_x01.jsonl` (4.3 format).

Results:

| Step | Result |
|---|---|
| 1 Option A end to end | Works, too slow: 6 fps median (debug), 6 / p10 4 (profile); the `camera` plugin delivered only 10 to 14 frames a second to Dart and convert plus hands cost about 80 ms. Replaced by Option B (D5) |
| 2 Rotation, mirroring, handedness; Help hand loss | MediaPipe returns coordinates in the unrotated image even with a rotation option, so Kotlin now draws each frame upright into a reused bitmap first. On the upright unmirrored frame MediaPipe's handedness label **already** names the signer's real hand (checked with the right hand raised, both cameras): no swap (4.1 corrected). Help, phone propped: 578 of 601 frames had two hands, so Help was kept (later swapped for dataset reasons, 12.0) |
| 3 TFLite builds and runs | Builds with AGP 9.1 after forcing `tflite_flutter`'s Kotlin target to JVM 11; dummy model inference 4.37 ms median on the main isolate |
| 4 fps, Kotlin time, CPU/GPU, low/medium, debug vs release, heat | Option B, profile build, medium (640 x 480), CPU, pose every second frame on its own thread, camera asked for 30 fps (Camera2 AE target range): with hands in view median 14 fps, p10 12 (78 s); later runs 12 / 10 to 11. Stages: upright conversion 5 ms, hands 60 ms, pose 60 ms (parallel). GPU delegate slower on the Mali GPU (4 fps). Without the 30 fps request the sensor ran at about 15 fps indoors and processing halved it to 8. Measurements in `ml/reports/spike/` |
| 5 Release build, R8, 16 KB alignment | `flutter build apk --release` works with MediaPipe after R8; `zipalign -c -P 16 -v 4` passes; both `.task` files are stored uncompressed |
| 6 Merged manifest permissions | MediaPipe's `datatransport` telemetry added INTERNET and ACCESS_NETWORK_STATE, and the TFLite GPU library (no targetSdkVersion) implied READ_PHONE_STATE and storage permissions. All five removed with `tools:node="remove"`; the release APK now asks for CAMERA only |
| 7 Sample clips and `adb pull` | Clips write in the 4.3 format at about 14 frames a second with pose on every second frame; `adb pull` from the external files folder works on Android 17. The test clips were deleted (signs not selected) |

Gate 1 decisions from these results: Option B (D5), CPU delegate, medium
resolution, minSdk 28 (MediaPipe 1.3.0 requires it), and F = 10 Hz with
T = 16 (D12). The `camera` package is removed; CameraX 1.6.2 is a Gradle
dependency of the app module instead (section 7).
| 8 F decided | open |

Gate 1: D5 and D12 decided; delegate and resolution fixed (4.1); capture
build mode decided (11.1); spike measurements in 10.4 and the key numbers
(F, fps, chipset) in CLAUDE.md; spike code kept
as the base of `platform_landmark_source.dart` and `LandmarkerChannel.kt`;
sample clips saved.

## 11. Phase 2: Capture tool and data collection

### 11.1 Capture screen (debug only)

- Lives in `lib/features/capture/`, reachable only when `kDebugMode` is true
  (a hidden entry on the Settings screen), so it is compiled out of release.
- Build mode: a debug build's Dart side is slower than release. The capture
  screen runs in debug only if the spike measured that debug still sustains
  at least 1.5 x F (10.3 step 4). Otherwise the entry is enabled in a
  profile build with `--dart-define=SIGNVOICE_CAPTURE=true` (shown when
  `kDebugMode` or that flag is true), and clips are copied with `adb pull`,
  because `run-as` (9.6) needs a debuggable build.
- Uses the same `PlatformLandmarkSource` as the live screen, so training and
  inference see the same landmarks.
- Flow: choose signer (S01 Mateen, S02 Ahad), session id, dominant hand
  (written to the clip, 4.3), camera; tap start. The screen then runs a
  loop: it names the next sign in large text, counts down 3-2-1, records one
  clip of 4 s (rest pose, sign, rest pose), saves it and moves on by itself.
  A pause button stops the loop, "discard last clip" removes a mistake
  (4.3), and a per-sign counter shows progress. The order is shuffled in
  blocks (every sign once, in random order, then again), so clips of one
  sign are spread over the session instead of recorded 15 in a row.
- Why 4 s and not 3 s (v3.4): rest, the raise to the sign's location, the
  sign, the return and rest again take about 2.5 to 3 s for the circling
  and repeated signs (Please, Sorry, Yes, No) plus the signer's reaction
  time after the countdown, so a 3 s clip would often cut the end.
- Why the loop: tapping record for each of about 150 clips per session
  needs a second person at the phone and roughly doubles the session
  time; with the loop one person can record alone (section 18 fallback).
- Rest pose (also taught in onboarding): hands relaxed and low, at the
  bottom edge of the frame or below it.
- Shows a warning when the rate drops below F or the shoulders are not
  visible, so bad clips are noticed while recording.
- Continuous mode (for 11.5): one recording of about 2 minutes with a stop
  button, saved as one `"_continuous"` clip line. The screen shows the
  script one sign at a time in large text, moving on when the operator taps
  or, for a signer alone, every 5 to 8 s at random.
- Make-up mode (after a sign swap, 11.6): records only the new sign (15
  clips) plus 10 "none" clips, so sessions 1 to 3 can be repeated for the
  new sign under their recorded conditions (`s01b` to `s03b`).

### 11.2 Getting clips off the phone

- After **every** session: `adb pull /sdcard/Android/data/com.signvoice.signvoice/files/clips ml/data/raw/incoming/`,
  then gzip into `ml/data/raw/` and add the row to `sessions.csv`.
- Never uninstall the app, change the applicationId or switch to the release
  signing key while unpulled clips are on the phone: all three delete the
  app's external files folder.

### 11.3 How much data

- A "sample" is one clip (one performance), not one frame.
- Signers: the two team members. Variety has to come from conditions: each
  session differs from the others in at least two of: room, time of day
  (daylight, tube light, dim), background, distance (0.5 to 1.5 m), sitting
  or standing, clothing (sleeves), front or back camera, phone held or
  propped on a table.
- Per signer: at least 6 sessions, 8 if time allows. Per sign per session: at
  least 15 clips. So at least 90 clips per sign per signer, 180 in total.
- "none" clips: at least 30 per session, always with the shoulders in view
  (4.2 `canClassify`): hands resting, moving between signs, scratching the
  face, adjusting hair, talking with the hands, a hand partly out of frame,
  half-made signs that stop early. (v3.4 also listed "no person in view";
  such windows have no shoulders, the app never classifies them, and they
  are left out of training. It also said the rest edges of sign clips add
  many "none" windows, which 12.1 shows is not true with 4 s clips.)
- At least one session per signer in the same kind of room and light as the
  final demo.
- One session with the left-handed setting (the right-handed team member
  signs mirrored), used only to test the canonicalisation of 4.4, not for
  training.
- Time cost: a session holds about 8 x 15 sign clips plus 30 "none" clips,
  about 150 clips at roughly 8 s each (countdown, 4 s clip, save), so about
  20 minutes of recording plus breaks: plan 30 minutes per session; 12 to 16
  sign sessions in total, plus the left-hand session and 6 continuous
  recordings.
- Test sessions are fixed before recording starts (12.3): sessions 5 and 6
  of each signer are `test` in `sessions.csv`, and their conditions are
  planned to differ from each other and from sessions 1 to 4. Sessions 7
  and 8, if recorded, are `dev`.

### 11.4 Stretch batches

Each stretch batch of 2 to 3 signs needs the same per-session counts in at
least 4 new sessions per signer, and the "none" class must stay at least as
large as the largest sign. One of the 4 new sessions per signer is marked
`test` before it is recorded, because the original test sessions do not
contain the new signs. New sessions also repeat the existing signs (at
least 5 clips each), so old and new signs are seen under the same
conditions.

### 11.5 Continuous test recordings

Per signer, 3 recordings of about 2 minutes each, made after the sign list
is final (after 11.6), so the script holds only final signs: the signer
performs a written script of about 20 signs in random order with natural
movement, pauses and fidgeting between them (continuous mode, 11.1). The
script is saved in the clip line (`"script"`). These are never used for
training. Recording `c01` of each signer is `continuous_dev`: the
stabiliser timings (13.3) are tuned on it. `c02` and `c03` are
`continuous_test` and only measure the event targets (12.4). v3.4 tuned and
measured on the same recordings, which reports a tuned result as if it
came from new data. They measure what the app
really does: events found, wrong events and false triggers per minute
(12.4, 13.6).

### 11.6 Early confusion check

After sessions 1 to 3 per signer (all `dev`, never test), run a quick
grouped cross-validation (12) on them and look at the confusion matrix. If
Please and Sorry, Hello and Thank you, or Thank you and Water are confused
above 10 percent, swap one sign now (3), before recording sessions 4 to 6.
A swapped-in sign has no clips in sessions 1 to 3, which would leave it
one development session per signer (session 4, since 5 and 6 are test);
the make-up mode (11.1) records it for sessions 1 to 3 first.
The same sessions give the active-segment durations that fix the window
length T (4.2, 12.1).

### 11.7 Storing the data

Gzipped JSONL of landmarks is small (estimated 15 to 35 MB for the whole
dataset with 4 s clips and 5 decimals; about 50 KB of JSON per clip before
gzip), so `ml/data/raw/` is committed to git and versioned. Keep a second
copy on a USB drive after every session. The repository, data included, is
pushed to the team's private GitHub repository, which is the normal remote
and a third copy. The "work locally" rule (CLAUDE.md section 10) is about
Claude only: no claude.ai Artifacts, Claude Docs or other Anthropic-hosted
copies of project work; GitHub is allowed. If it grows past 50 MB,
keep it out of git and keep the two local copies (laptop and USB drive).

Gate 2: final sign list fixed; window length T fixed from the segment
durations (4.2); at least 6 sessions per signer and the
continuous recordings (3 per signer) pulled and committed; `sessions.csv` complete;
`ml/reports/data-note.md` lists clip counts per sign, signer and session.

## 12. Phase 3: Training and evaluation (laptop)

### 12.0 Public dataset (v3.6, D17)

Decided 6 Dec 2026 by the user: the model trains on the Google Isolated
Sign Language Recognition dataset (Kaggle competition `asl-signs`, 2023):
94,477 clips of 250 ASL signs by 21 Deaf signers, recorded on phones and
already reduced to MediaPipe Holistic landmarks (no video). Licence: use is
governed by the competition rules the team accepted on kaggle.com; the
underlying PopSign videos are CC BY 4.0. The data stays in
`ml/data/external/` (git-ignored) and is fetched with `ml/tools/fetch_islr.py`,
which reads only the needed files out of the 40 GB zip with HTTP range
requests (Kaggle's per-file API allows only a few files a minute).

- **Sign set**: Hello, Thank you, Please, Yes, No, Water, **Bye**, **Sick**
  plus "none". Sorry and Help are not in the dataset; the other public sets
  that have them (ASL Citizen, WLASL) give about 30 clips per sign or less
  and ASL Citizen only comes as one 42.8 GB archive. Bye pairs with Hello;
  Sick fits the pharmacy and reception users. Drink and Hungry were not
  chosen because they sit at the mouth next to Water and Thank you.
- **Checked against our contract (6 Dec 2026, 461 clips)**: same 21 hand and
  33 pose points; upright and unmirrored like 4.1 (pose point 11 has the
  larger x; `right_hand` is the person's right hand, so no label swap);
  frames have no timestamps, taken as 30 fps (`ISLR_FPS`); image size not
  given, estimated from finger bone lengths at an aspect of 0.80, so the
  clips are taken as 3:4 portrait (480 x 640), the shape of the app's camera
  image; no handedness score and no pose visibility (both set to 1.0). 8 of
  the 21 signers sign mainly with the left hand; each signer's dominant hand
  is the hand seen in more frames, and 4.4 step 2 mirrors them.
- **Clips are trimmed to the sign** (median 18 frames, about 0.6 s). Training
  windows place the sign inside empty-hand lead-in and lead-out frames with
  the pose held, and label windows by the overlap rule below. Segmentation
  (12.1 first part) is not needed for ISLR clips.
- **Splits by signer**, fixed by seed 7 before any training and saved in
  `ml/data/islr_splits.json`: 4 test signers (the report's numbers), 3
  validation signers (epoch count and per-sign thresholds, 12.3 rule), 14
  training signers. This replaces the session splits of 12.3 for the
  dataset model.
- **"none"**: windows holding at most 20 percent of a sign, empty windows,
  and clips of other ISLR signs (5 per sign for the 242 signs we do not use).
  Resting and fidgeting hands are in no public dataset (Jester and HaGRID
  were checked: low-resolution close-up video without shoulders, and single
  photos without body points). If the live app fires on such movements, the
  team records about 40 "none" clips in the capture screen.
- **Time stretch** is widened to 0.7 to 1.4 because the ISLR frame rate is
  assumed, not known.
- Code: `ml/src/contract.py` (4.2, 4.4), `ml/src/islr.py` (conversion),
  `ml/src/train_islr.py` (training, test, export to `ml/models/islr-<date>/`).

### 12.1 Segmentation and window labels

Each clip is rest, sign, rest. The sign's onset and offset are found
automatically in `segment.py`: dominant wrist speed in body units
(4.4 step 5), smoothed over 3 frames; the active segment runs from the first
to the last frame above a speed threshold, padded by 2 frames. Speed is computed only between two frames in which the
dominant hand is present, and the first and last frames in which it is
present count as active, because in the rest pose the hands are often below
the frame and appear already moving. A plot per
sign is checked by eye; wrong segments are fixed in
`segments_overrides.csv`. Pytest covers the segmenter.

What the segment contains (stated in v3.4): wrist speed is highest while
the hand travels from the rest pose to the sign's location and back, so
the active segment is "leave rest, sign, return to rest", not the sign
alone. That is intended: the path to the forehead or the chin is part of
what tells Hello from Thank you. It also means segments are longer than
the sign itself (about 1.5 to 2.5 s), which is why T is fixed from the
measured segment durations (4.2) instead of assumed: with T shorter than
most segments, almost every sign window would fall under the "longer than
the window" rule below, and windows that hold only the shared raise from
rest would be labelled as the sign.

Windows (length T, stride 1 frame) get labels by overlap:
- sign label if the window contains at least 80 percent of the active
  segment (or, for the rare segment longer than T, the segment covers at
  least 80 percent of the window **and** the window contains the segment's
  middle frame);
- "none" if it contains at most 20 percent of it, and every window of a
  "none" clip;
- between 20 and 80 percent: not used for training (ambiguous);
- windows that fail `canClassify` (4.2): never used.

With 4 s clips and T near 2 s, few windows of a sign clip are "none", so
the "none" class comes mainly from the "none" clips (11.3), not from the
rest edges of sign clips.

This rule decides when the model fires (as the hand returns to rest), so
the latency target of Gate 4 depends on it. The share of segments longer
than T is written in the eval report.

### 12.2 Model and training

1. One model for all signs. Input `T x 90`, output C classes (8 signs plus
   none) with softmax.
2. Architecture: `Normalization` layer (4.4), then 2 to 3 `Conv1D` layers,
   global average pooling, dense, dropout, softmax. A dense network on the
   flattened window is the baseline. No LSTM or GRU at first: depending on
   conversion they can need Select TF ops, which `tflite_flutter` does not
   include by default.
3. Class weights for the large "none" class; fixed random seeds. Early
   stopping never looks at the session being scored: inside each CV fold,
   one of the fold's own training sessions per signer is held back for
   early stopping, and the out-of-fold score comes from the untouched
   session. The development and shipped models have no session left, so
   they train for a fixed number of epochs: the median of the fold models'
   early-stopping epochs, saved as `epochs` in `model_info.json`. (v3.4
   stopped early on the scored fold, which inflates every out-of-fold
   number, and asked the development model for an early-stopping epoch it
   had no data to find.)
4. Augmentation on the **raw landmarks before feature extraction** (so the
   same feature code runs): rotation of all points (hands and pose together)
   by plus or minus 10 degrees around the shoulder midpoint, unequal x and
   y scaling of 0.9 to 1.1 (a camera seen slightly from the side or from
   below), Gaussian jitter, time stretch 0.8 to 1.2 on `t_ms` before
   resampling, and dropping a few frames. No left/right mirroring: left-handed
   signers are handled by canonicalisation (4.4 step 2), and mirroring both
   ways would be redundant and can blur direction-dependent signs. Uniform
   scaling (in v3.4) is left out: every feature is divided by palm size or
   shoulder width, so it cancels exactly and only costs training time.
5. Planned comparisons, each decided on the out-of-fold results only and
   written in the eval report: Conv1D against the dense baseline; class
   weights against focal loss (gamma 2, CLAUDE.md section 6); feature
   version 1 against version 2 with the nose anchor (4.4).

### 12.3 Evaluation (split by session, never at random)

A random split puts near-identical windows of one clip in both train and
test and gives a falsely high score.

- **Test set**: 2 whole sessions per signer (sessions 5 and 6, marked
  `test` in `sessions.csv` before they are recorded, 11.3), with conditions
  planned to differ from each other. v3.3 picked them from the table
  afterwards, which lets knowledge of the data influence the choice, and
  the early confusion check could have trained on them. They are used
  once, at the end, on the development model.
- The `lefthand` session is never trained on; it is evaluated on its own
  to check the canonicalisation of 4.4 step 2.
- **Development set**: all other sessions. Grouped cross-validation by
  session (each fold holds out one session per signer). Model choice,
  hyperparameters and the per-class thresholds are decided **only** on the
  out-of-fold predictions. Each sign's threshold is the lowest value from
  0.50 to 0.95 at which that sign's out-of-fold window precision reaches 95
  percent (at most 1 in 20 windows that pass it is another sign or
  "none"); a sign that never reaches 95 percent gets 0.95 and is named in
  the eval report. (v3.4 gave no rule, which invites picking thresholds by
  eye.) The thresholds come from the fold models but are
  used with the development and the shipped model; the test sessions check
  that they transfer to the development model, and the continuous
  recordings (never trained on) check them on the shipped model (12.4). (v2.1 chose thresholds on "validation data" that
  did not exist, which would have leaked the test set.)
- **Cross-signer** check: train on one signer's development sessions with
  the chosen settings, test on the other signer's test sessions, both ways,
  once, together with the test evaluation. Reported, not a gate.
- **Subgroups** (skill: `ml-engineer`): test accuracy per condition from
  `sessions.csv` (light, distance, camera, held or propped), so the report
  can say where the model is weak instead of quoting one average.
- **Uncertainty**: with small test sets, report each accuracy with a 95
  percent Wilson interval (for example 9 of 10 is 60 to 98 percent), here and
  in the acceptance test (15.1).
- **The test set is used once.** If the first test result misses a target
  and the team then changes the model, the features or the sign list, the
  first result is still reported, and the changed model is measured on new
  test sessions (one per signer, marked `test` before recording), never on
  the old ones again.

### 12.4 Targets

On the test sessions (window level, windows centred in the active segment
for signs, all "none" windows):
- mean per-sign accuracy at least 90 percent (one window per sign clip,
  centred in its active segment; the mean of the per-sign rates, so a weak
  sign is not hidden by strong ones);
- no sign pair above 10 percent confusion (row-normalised);
- "none" recall at least 95 percent.

On the `continuous_test` recordings (event level, after `stabiliser_sim.py`, a
Python copy of 13.3 that the Dart tests check against), for the
development model and again for the shipped model; both must pass:
- at least 85 percent of scripted signs found, in the right order (edit
  distance);
- at most 1 false trigger per 2 minutes.

If a pair fails, change the sign list, not only the threshold.

### 12.5 Export

1. Train the development model on all development sessions with the
   chosen settings and evaluate it once on the test sessions. These are the
   report's test numbers ("how well the method generalises to new
   sessions"). Then retrain with exactly the same settings, epoch count and
   thresholds on **all** sessions (development and test, never `lefthand`
   or the continuous recordings) and ship that model (D14, changed in
   v3.4). Both models train for the fixed `epochs` of 12.2 item 3. Nothing
   is tuned after the test evaluation.
2. Export through `model.export()` to a SavedModel and convert with the
   TFLite converter, float32. No quantisation: a model of about 50k weights
   is about 200 KB in float32, so quantising saves nothing that matters and
   adds a parity risk. (v3.3 kept quantisation "if test accuracy does not
   drop", which is a decision made on the test set.)
3. Check the `.tflite` in Python with the TFLite / LiteRT interpreter: its
   outputs equal the Keras outputs within 1e-5.
4. Write `labels.txt` and `model_info.json` (4.5).
5. Parity fixtures in `ml/fixtures/`, made with the shipped model: 20 raw
   windows (as clip frames), their Python feature arrays, their model
   outputs, and the stabiliser events for one continuous recording.
6. Write `ml/reports/eval-<date>.md`: data counts, CV results, the planned
   comparisons (12.2), test and cross-signer accuracy with intervals
   (development model), subgroup table, confusion matrix image,
   thresholds, event-level results for both models, share of segments
   longer than T.
7. Reproducibility: `model_info.json` also records the Python, TensorFlow
   and NumPy versions, the random seed and the landmarker settings (4.1), and `ml/requirements.txt` is
   committed with the model. Only load model files produced by this
   project's own scripts.

Gate 3: test-set and event-level targets met; model files, fixtures and
report saved and committed.

## 13. Phase 4: On-device recognition

### 13.1 Interfaces

- `LandmarkSource`: `Future<void> start(CameraFacing)`, `stop()`,
  `Stream<LandmarkFrame> frames`, `Widget buildPreview()`. Implementations:
  `PlatformLandmarkSource` (camera plus Kotlin) and `ReplayLandmarkSource`
  (plays JSONL clips in real time; its preview is a plain dark box with the
  overlay). The live screen only knows the interface, so it can be
  widget-tested.
- `SignClassifier`: `Future<void> load()`, `List<double> predict(Float32List
  window)`, `close()`. Implementations: `TfliteSignClassifier` and
  `FakeSignClassifier` (scripted outputs, for building screens before the
  model exists and for widget tests).
- `RecognitionSession`: owns a source, the contract code, features, a
  classifier and a stabiliser; exposes `Stream<RecognitionEvent>` and a
  `ValueListenable<RecognitionStatus>` (loading, running, noHands,
  noShoulders, idle, paused, error). Created when the live or practice
  screen opens, disposed when it closes. It lives in
  `recognition/presentation/` (section 5) because it is a screen
  controller that owns native resources; the logic it calls (contract,
  features, stabiliser) is in `domain/` and is tested on its own.

### 13.2 Code

- `contract.dart` and `frame_features.dart`: 4.2 and 4.4 ported line by line
  from Python.
- `TfliteSignClassifier`: loads the model files and runs the checks in 4.5.
- Run inference on the main isolate first and measure in profile mode. Move
  it off the main isolate only if it costs more than about 5 ms per call.
  Then use one long-lived worker (`IsolateInterpreter`, or a worker isolate
  with a `SendPort` handshake), never `Isolate.run` per call: spawning an
  isolate five times a second costs more than the inference. Pass the window
  as `TransferableTypedData` (skill: `dart-concurrency`).
- Classification runs every `tick_s` (0.2 s, from `model_info.json`) on the
  last T grid frames, only when `canClassify` (4.2) passes. Ticks follow
  frame time (4.2), so the same frames always give the same ticks.

### 13.3 Prediction stabiliser (state machine, times in seconds)

Per classification tick:
1. `top` = arg max; `candidate` = `top` if its probability is at least
   `min(threshold[top] x sensitivity, 0.99)` (0.9 high, 1.0 normal, 1.1
   low), else `none`. The cap matters: a threshold of 0.92 on "low" would
   otherwise need 1.01, and that sign could never fire.
2. If `candidate` equals the previous candidate, `streak += 1`, else
   `streak = 1`.
3. Fire `candidate` when all hold:
   - it is not `none` and `streak` reaches 3 (three agreeing ticks, which
     span 0.4 s at one tick every 200 ms);
   - at least 0.5 s since the last event (any sign);
   - if it is the same sign as the last event: `none` has been the candidate
     at least once since then **and** at least 1.0 s has passed. Holding a
     sign still never repeats it.
   A different sign does not need a `none` in between.
4. After firing, `streak = 0`, so the next event needs 3 fresh agreeing
   ticks.
5. No hand in any slot for 1 s: status `noHands`, streak reset.
6. Idle auto-pause (Should item), in two stages. No hand for 2 minutes:
   status `idle`, the source drops to about 3 processed frames per second
   and returns to full rate by itself as soon as a hand appears. No hand
   for 10 minutes: status `paused`, the camera stream stops and the screen
   shows "Tap to resume". (v3.3 stopped the camera after 60 s, which forces
   a Deaf user who is watching the other person's reply to walk back and
   tap the propped phone in the middle of a conversation.) Waking from idle
   or resuming empties the window (4.2 resets). While `paused`, the
   keep-screen-on flag is released, so the screen may turn off.

Starting values are tuned on the phone and on the `continuous_dev`
recordings (11.5), never on `continuous_test`; the
final values go into the `stabiliser` block of `model_info.json` (4.5),
which both Dart and `stabiliser_sim.py` read. The idle timings are app
behaviour, not model behaviour, so they are named Dart constants.

### 13.4 Camera lifecycle

- The live screen is a full-screen pushed route opened from the Home
  "Start translating" button, **not a tab**: `AppShell` uses an
  `IndexedStack`, which keeps every tab alive, so a camera tab would keep the
  camera and model running on the Settings tab.
- The live screen has no forward navigation. Mute, camera switch and overlay
  toggles live in a bottom sheet on the same route, so the camera is never
  left running under another page.
- Start the session when the route opens, dispose it when the route closes
  (camera, Kotlin landmarkers via a `close` call, interpreter).
- `AppLifecycleState.inactive` or `paused`: stop the stream and release the
  camera. Exception: while the app's own permission prompt is showing, the
  app also goes `inactive`; the session ignores that transition (a flag set
  around the permission request), otherwise it would release and reopen the
  camera in a loop. `resumed`: restart only if the live route is still on top and the
  session was running before (not paused by the user or by idle auto-pause),
  and check the permission again first (skill: `flutter-media`).
- Camera open, close and switch are serialised: a new open waits for the
  previous close to finish. If an initialisation from an old generation
  completes after the user switched camera or left the route, that
  controller is disposed immediately and never shown.
- Permission outcomes are kept apart: denied, permanently denied, restricted,
  no camera on the device, and initialisation failed. Each has its own
  message and action (13.5).
- Keep the screen on only while the route is open and not paused
  (`DeviceChannel`, 13.3).
- Default camera from settings (front by default: the Deaf user props the
  phone up and signs to it), mirrored preview for the front camera, switch
  button for the back camera (someone else holds the phone and reads the
  text).
- Who sees what (stated in v3.4): with the front camera the screen faces
  the signer, so the hearing person gets the phrase **by speech**; the text
  confirms to the signer what was said. With the back camera the screen
  faces the person holding the phone, who reads the text. A vibration is
  felt only by whoever holds the phone, which is rarely the Deaf signer.
  So the signer's main confirmation is visual: each new phrase briefly
  highlights the phrase bar (one short colour change, under 300 ms, no
  motion; CLAUDE.md section 7).

### 13.5 Error states on the live screen

Each one has a message and an action: camera permission missing (open
onboarding permission step), camera in use by another app (retry), MediaPipe
failed to start (retry, then show the error text), model files invalid
(message naming the mismatch from 4.5), TTS language missing (open TTS
settings, 14.4), phone too hot (if the processed rate stays below F for
10 s, show "Phone is warm, results may be slower").

### 13.6 Tests

Host (`flutter test`, pure Dart, no native code):
- Feature parity: the fixtures give the same features as Python, tolerance
  1e-4.
- Contract tests: resampling, hand hold, slot rules a to d, left-handed
  mirror, `canClassify`, window resets, tick placement on frame time.
- Stabiliser unit tests: each rule of 13.3, plus the event list for the
  continuous fixture equals the Python simulation.
- Label, catalogue and `model_info.json` agreement.

On the phone (`flutter test integration_test`, needs TFLite):
- Model parity: the 20 fixture windows give the same outputs as Python
  (tolerance 1e-3) and the same top-1 label.
- Replay: the test sessions' clips through the full Dart pipeline with the
  shipped model give window accuracy within 3 points of Python running the
  same model on the same clips (a parity check, so it is valid although
  the shipped model has seen these sessions, D14); the
  `continuous_test` recordings give the event results of 12.4 for the
  shipped model.
- Replay runs in fast mode: `ReplayLandmarkSource` emits frames as fast as
  the pipeline takes them, which is valid because every time in the
  pipeline comes from the frames' own timestamps (4.2 ticks). Real-time
  replay of the test sessions would take hours.

`flutter test` on the Windows laptop has no TFLite native library, which is
why model tests run on the phone.

Getting replay data onto the phone (gap in v3.3): an integration test can
only read Flutter assets or files on the device, and declaring the test
sessions as assets in `pubspec.yaml` would ship them inside the release
APK. Instead, a small script in `tools/` (`push-fixtures.ps1`) copies
`ml/fixtures/` and the needed `.jsonl` files with `adb push` into the
app's external files folder under `test_fixtures/`; the integration tests
find them with `path_provider` and fail with a clear "run
tools/push-fixtures.ps1 first" message if they are missing. The model
parity fixtures travel the same way.

### 13.7 Latency measurement

Record the phone screen with `scrcpy --record` (or
`adb shell screenrecord`) while a team member signs 40 times with the
overlay on. In the recording, step frame by frame: the sign ends when the
dominant hand reaches the rest pose; the result is the frame where the text
appears. Log every trial in `ml/reports/latency.md`.

Gate 4 (on the phone, measured, written down):
- latency from the end of a sign to text on screen: median at most 1.0 s,
  90th percentile at most 1.5 s;
- each core sign recognised in at least 9 of 10 tries by each team member,
  in a room not used for training;
- false triggers: at most 1 in 2 minutes of idle and natural hand movement;
- processed rate at least F for 5 minutes, no crash, phone not too hot to
  hold;
- all host and on-device tests pass.

## 14. Phase 5: App screens and features

Screen work can start as soon as Phase 1 passes, using
`ReplayLandmarkSource` with the spike's sample clips and
`FakeSignClassifier`, so screens do not wait for the model.

Reuse the existing design system (AppColors, AppSpacing, AppRadius,
AppTextStyles, Figtree). Every new screen has loading, empty and error
states.

Design pass for every new screen (skills: `ui-ux-pro-max`,
`frontend-design`, `flutter-accessibility`):
1. Look up the Flutter guidelines for the screen with UI/UX Pro Max
   (`search.py "<topic>" --stack flutter`), for example camera overlays,
   large text and lists.
2. Sketch the layout against the design system (CLAUDE.md section 7), which
   is the brief. On the live screen the one memorable element is the phrase
   bar; everything around it stays quiet.
3. Build with widget previews (`flutter-add-widget-preview`) fed by
   `FakeSignClassifier` and replay data, so each state (loading, empty,
   error, each `RecognitionStatus`) can be checked without the camera.
4. Critique against the `frontend-design` checklist (no template tells such
   as all-caps eyebrow labels, identical cards everywhere, decorative
   motion) and fix before moving on.
5. During development on the phone, use the Dart MCP server for hot reload,
   runtime errors and the widget inspector.

### 14.1 Bootstrap

`main.dart`: `WidgetsFlutterBinding.ensureInitialized()`, portrait lock,
load `SettingsStore` (shared_preferences), create `TtsService` (initialised
lazily on first use), then `runApp`. The native splash (15.2) covers this
short wait. The heavy parts (MediaPipe, TFLite) load only when the live or
practice screen opens, behind a loading state.

The database is **not** opened before `runApp` (changed in v3.4). It
arrives in step 4, after the bootstrap is written in step 3, and an open
or migration failure before `runApp` would crash the app on the splash
screen with no message. `AppDatabase` opens on first use inside
`HistoryRepository`; if opening fails, History, the dashboard's recent
translations and practice progress show their error state with the
reason, and the rest of the app, including live translation, keeps
working (a phrase that cannot be saved is still shown and spoken).

### 14.2 State and navigation

- `AppScope` (an `InheritedWidget` in `core/app_scope.dart`) holds
  `SettingsStore`, `HistoryRepository`, `PracticeRepository`, `TtsService`
  and `DeviceChannel`. `SignCatalogue` is compile-time constant data and is
  imported directly, not put in `AppScope`. Widgets call `AppScope.of(context)`.
  No package, no prop drilling through every constructor.
- Each store is a `ChangeNotifier`; widgets rebuild with `ListenableBuilder`.
- Navigation: `Navigator.push(MaterialPageRoute(...))`. First launch shows
  onboarding instead of `AppShell` when the onboarding flag is not set.
- `AppShell` passes tab-switch callbacks to `HomeScreen` (done in 9.7 for
  "See all"; add one for History when the recent translations card gets a
  "See all"), so the dashboard switches tabs instead of pushing a second
  copy of the screen.

### 14.3 Onboarding (first launch only)

Three short pages: what SignVoice does (and that it is one-way, sign to
speech); that it uses ASL and the 8 signs; how to hold or prop the phone and
the rest pose (lighting, 0.5 to 1.5 m, shoulders visible), with the choice
"Which hand do you sign with?" (right or left, saved as `dominant_hand`;
without it a left-handed signer gets poor results and never learns why).
Then the camera permission step:
- granted: go to the dashboard;
- denied: explain why the camera is needed, "Try again";
- permanently denied (`permission_handler` status): "Open settings";
- "Not now" on any of these: go to the dashboard. The library, history and
  settings work without the camera, and the live screen asks again (13.5).
The onboarding flag is set when the user leaves the permission step,
whatever the answer, so onboarding never traps the user. No account or
sign-in step (2.3).

### 14.4 Live translation screen

Preview; landmark overlay (toggle); large phrase bar (at least 36 sp,
contrast at least 7:1, readable from 1.5 m by whoever faces the screen,
13.4 "who sees what"; a short highlight on each new phrase;
`Semantics(liveRegion: true)` so screen readers announce it); confidence
indicator; "Live" indicator (the camera is processing; nothing is recorded,
so it is not called a recording indicator); hand and shoulder hints from
`RecognitionStatus`; speaker button to replay the last phrase; camera
switch; mute toggle (it changes the `auto_speak` setting itself, so there
is one source of truth); a "Volume is off" hint when the media volume is 0
(`DeviceChannel` reads it), because then the hearing person hears nothing;
error states of 13.5.

On each event: show the text with the highlight, speak the catalogue's
`spokenText` if auto-speak is on, vibrate 80 ms if vibration is on
(`DeviceChannel`, not `HapticFeedback`, which depends on the system
touch-feedback setting and can be silent; useful when the phone is held),
add a row to history if `save_history` is on.

### 14.5 Sign catalogue and library

- One Dart catalogue `SignCatalogue`: `id`, `displayText`, `spokenText`
  (for example Help displays "Help" and says "I need help"), optional Urdu
  text, category, description, how-to steps, animation path. The ids must
  match `labels.txt` minus `none` (unit test).
- Exists since 9.7 as plain data; this phase adds `animationPath`. It stays
  a constant that screens import directly (14.2); v3.3 said here that it
  would be wired into `AppScope`, contradicting 14.2.
- Library tab: a list (not a grid: rows hold the name, category and hands
  readably at large text) with category chips (All, Greetings, Needs and
  answers). The chips cover the proposal's category filter cheaply. Search
  is added only past 12 signs (Could).
- Detail page: animation, steps, practice button ("Try it", see 14.14).

### 14.6 Sign animations

The team records each sign on a plain background, trims it to 2 s, and
converts it with ffmpeg to an animated WebP (about 360 px wide, 12 fps,
under 300 KB). No images or clips copied from dictionaries or the web
(copyright). Add the files to `CREDITS.md` as "recorded by the team".

### 14.7 TTS service

`core/services/tts_service.dart`, one instance: language `en-US`, voice,
rate and pitch from settings; `stop()` before every new phrase so a new sign
interrupts the old one (no long queue). On start it checks the language with
`isLanguageAvailable` and, on Android, `isLanguageInstalled`; if missing, a
clear message and a button that opens Android TTS settings
(`DeviceChannel.openTtsSettings`).

Android manifest requirement (target SDK 30+): add
`<queries><intent><action android:name="android.intent.action.TTS_SERVICE"/></intent></queries>`,
otherwise the TTS engine may not be found on Android 11 and newer.

### 14.8 History

Table and repository in 14.11. Newest first, grouped by day (Today,
Yesterday, date), replay audio, swipe to delete with an undo SnackBar, clear
all with a confirm dialog, empty state, error state (14.1). Practice
attempts do not go into history. With `save_history` off, the tab says that
history is off and links to the setting instead of the usual empty state.

### 14.9 Settings

Stored in `shared_preferences` with these keys and defaults:

| Key | Default | Notes |
|---|---|---|
| `onboarding_done` | false | |
| `display_name` | empty | optional, local only, greeting only (2.3) |
| `tts_voice` | system default | from `getVoices`, English voices only |
| `tts_rate` | 0.5 | |
| `tts_pitch` | 1.0 | |
| `auto_speak` | true | |
| `vibration` | true | |
| `save_history` | true | what a Deaf user said is private; this lets them keep no record at all (v3.4) |
| `default_camera` | front | |
| `dominant_hand` | right | feeds 4.4 step 2 |
| `show_overlay` | true | on by default so a fresh install shows the tracking lines (user, 13 Dec 2026) |
| `sensitivity` | normal | low, normal, high (13.3) |
| `language` | en | only if Urdu is added |
| `theme_mode` | system | system, light, dark; done in 14.13 (Settings > Appearance and the Home toggle) |
| `last_processing_ms` | none | rolling mean shown in Settings > About (14.10) |

Also: About (version from `AppInfo.version`, which a unit test keeps equal
to `pubspec.yaml` (D15), training date and the test accuracy of the method
from `model_info.json`, worded as "about N percent on new recording
sessions in testing" because the shipped model is retrained on all data
(D14), credits, privacy note: "No account. Nothing leaves this
phone."), Help (how to sign clearly: light, distance, background, rest
pose), and the debug-only capture entry.

### 14.10 Dashboard: every placeholder mapped

9.7 already removed every invented value. The table now says what replaced
each element and what this phase still has to wire up.

| Current element | Replace with |
|---|---|
| AppBar title and subtitle | Keep |
| Notifications bell | Done (9.7): Help icon button that opens the Help page |
| "AM" avatar | Done (9.7): removed |
| "Welcome back, Abdul" | Done (9.7): fixed heading "Turn signs into speech". If a display name is set, the eyebrow becomes "Welcome, <name>" |
| Hero "Start translating" | Push the live translation screen (9.7: shows a SnackBar until then) |
| Stat "50 Signs supported" | Done (9.7): "8 ASL signs" from `SignCatalogue.length` in the header facts |
| Stat "126 Phrases spoken" | Removed in 9.7. This phase may add one real stat to the header facts: "N translated" from the history row count, only once N is above 0 |
| Stat "0.8 s Avg. response" | Removed in 9.7. "Avg. processing" (`last_processing_ms`, 4.6) goes in Settings > About, not on the dashboard. True response time from the end of a sign cannot be measured inside the app (13.7) |
| Quick actions (Translate, Sign library, History, Voice) | Removed in 9.7: they repeated the navigation bar. Voice settings are reached from the Settings tab |
| "Keep learning: Greetings, 8 of 12" | 9.7: "Sign of the day" card. With practice mode: practice progress: signs practised successfully at least once, out of the catalogue size; opens the next unpractised sign. If practice mode is cut: "Sign of the day" from the catalogue, opening its detail page |
| Category cards (Fingerspelling 26, Everyday 24) | Done (9.7): replaced by "Signs you can use" chips and "See all"; category counts live on the library chips |
| Recent translations (3 invented sentences) | 9.7: empty state. This phase: last 3 history rows, category from the catalogue, relative time computed; replay speaks it; empty state "No translations yet" |
| `_showComingSoon` SnackBars | Done (9.7): removed |
| Library tab placeholder "50 supported signs" | Done (9.7): the real library |

### 14.11 Storage

`AppDatabase`, sqflite, version 1:

```
CREATE TABLE translations(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  sign_id TEXT NOT NULL,
  phrase TEXT NOT NULL,          -- display text at the time, kept if the catalogue changes
  confidence REAL NOT NULL,
  created_at INTEGER NOT NULL    -- epoch milliseconds
);
CREATE INDEX idx_translations_created ON translations(created_at);

CREATE TABLE practice_attempts(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  sign_id TEXT NOT NULL,
  success INTEGER NOT NULL,      -- 0 or 1
  duration_ms INTEGER NOT NULL,
  created_at INTEGER NOT NULL
);
```

Schema changes after the first install on a team phone go through
`onUpgrade` with a version bump; the version 1 statements are never edited
(skill: `flutter-persistence`):
- every supported starting version has an ordered path (1 to 2 to 3);
- the upgrade runs inside sqflite's own migration transaction, so a failure
  rolls back to the previous version;
- a copy of the version 1 database produced by the real first build is kept
  in `test/fixtures/` and the upgrade test opens that file, not a re-created
  approximation;
- a migration failure is reported, never answered by deleting the database
  (history is user data).

### 14.12 Practice mode (Should)

Pick a sign (or "next unpractised"), watch the animation, then sign it in
front of the camera (a `RecognitionSession` on the practice route). After a
3-2-1 countdown, the screen shows "Recognised" when that sign fires within
10 s; otherwise "Not
yet, try again" with a tip from the sign spec. Other signs firing are shown
as "That looked like <sign>". Each attempt is a row in `practice_attempts`.

Gate 5: every screen works on the phone with real data; no placeholder text
or numbers remain (the widget test that checks for invented numbers passes,
and a search of string literals in `lib/` for "milestone", "placeholder",
"coming soon", "Abdul" and numbers not derived from data finds nothing; a
plain search for "50" would match unrelated code); `tools/check.ps1` passes.

### 14.13 Visual redesign: pastel bento, dark theme, Plus Jakarta Sans (v3.7, D18)

Asked by the user on 12 Dec 2026, after comparing palettes in the local
previews `design/palette-options*.html` and `design/home-pastel-bento.html`
(the approved look; deleted after the redesign shipped, 12 Dec 2026, at
the user's request, never pushed). This is a design change only. No feature, screen,
setting or test is removed, and the animated 3D hand on Home stays exactly
as it moves today.

**Hard rules for this step**

1. Nothing is removed: every screen, button, setting, empty/loading/error
   state, tooltip and semantics label that exists today still exists after
   the change. Texts that tests or TalkBack rely on stay word for word:
   "Start translating" (once on Home), "Hear a sample: Hello" (tooltip),
   "${SignCatalogue.length} ASL signs", "No translations yet", "See all"
   (first one opens the Library), "How to sign clearly", "Sign of the day",
   the hand's label "Illustration: the camera tracks 21 points on the
   hand.", the brand mark's "SignVoice logo" label (read on the licence
   page). Two deliberate copy changes only: the sign-of-the-day link reads
   "Learn it" (was "See how to sign it"), and "Sign of the day" becomes the
   start of the tile's button label instead of a separate section heading
   (TalkBack reads "Sign of the day, Thank you, ..., Learn it, button").
2. The Home hand (`HandLandmarksIllustration`) keeps its shapes, timing,
   3D turn, solid bands, viewfinder corners, reduced-motion still pose,
   `ExcludeSemantics` and `RepaintBoundary`. The only change to its file
   is that its colours come in as a parameter (step 4). Its only visible
   change is colour: mint bands become lilac with white joints (no green,
   user), and in the dark theme violet with ink joints on a bone panel.
3. Assignment 2 is graded and over; its rules no longer bind the design
   (user, 12 Dec 2026: "go for better looking"). The `// Task 2.x` marker
   comments are removed where the code they described changes, so no
   comment claims something the code no longer does; CLAUDE.md section 3
   is updated to match.
4. Raw hex values only in `app_colors.dart` (CLAUDE.md section 5). Feature
   widgets read roles from `Theme.of(context).colorScheme`, the text theme,
   or the new `AppPalette` theme extension, so both themes work.
5. Every text colour meets 4.5:1 (3:1 for 18 sp bold and larger) in both
   themes, checked by tests, not by eye only.
6. No new package. Fonts are files, not packages; `ThemeExtension`,
   `ThemeMode` and `IntrinsicHeight` are part of Flutter.
7. The live camera screen, practice camera and capture screen stay dark in
   both themes (they sit on video); only their colours move to the new
   tokens. They have no app bar, so each wraps its scaffold in
   `AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle
   .light)`; otherwise the dark status bar icons set by the light Home
   app bar would stay over the black camera view.

**Design tokens (the source of truth is `app_colors.dart`)**

| Role | Light | Dark |
|---|---|---|
| background (scaffold) | #FAF9F6 | #121214 |
| surface (cards, nav bar) | #FFFFFF | #1C1C1F |
| outlineVariant (card borders, dividers) | #ECEAE5 | #2C2C31 |
| outline (switch, segmented button and input borders; 3:1 needed) | #80808A | #7A7A84 |
| textPrimary | #0E0E10 | #F4F4F5 |
| textSecondary (body) | #45454D | #D4D4D8 |
| textMuted (captions) | #5E5E66 | #A1A1AA |
| primary (buttons, switches, links) / onPrimary | #0E0E10 / #FFFFFF | #F4F4F5 / #121214 |
| hero tile / on hero / on hero muted | #0E0E10 / #FFFFFF / #B9B9C0 | #F5F3EE / #0E0E10 / #55555C |
| hero panel (behind the hand) | #1C1C1F | #E9E6DF |
| hero action (start button) / on action | #FFFFFF / #0E0E10 | #0E0E10 / #FFFFFF |
| sample pill on the hand panel / text / speaker icon | #FFFFFF / #0E0E10 / #5B3FA8 | #0E0E10 / #FFFFFF / #C3B1F5 |
| snack bar (`inverseSurface` / `onInverseSurface`) | #1C1C1F / #F4F4F5 | #F4F4F5 / #121214 |
| error | #B42318 | #F87171 |

Measured with the WCAG formula on 12 Dec 2026, lowest first: muted text on
a light tint 4.9 to 5.1, sign accent text on its tint 5.8 to 8.7, captions
6.1 (light, on background) and 6.6 (dark, on surface; 7.3 on background),
hero subtitle 9.9 and 6.7, everything else above 9; outlines 3.7 to 4.4
against surface and background.

`ColorScheme` is built with the plain constructor in both themes, every
role set explicitly (no `fromSeed`, which would invent the roles not in
this table): primary/onPrimary as above; primaryContainer/
onPrimaryContainer = lilac/its text; secondary/onSecondary = sky accent/
white (light) or sky accent/ink (dark); secondaryContainer/
onSecondaryContainer = sky/its text; tertiary roles = rose; error,
onError, errorContainer (rose tint), onErrorContainer; surface, onSurface,
onSurfaceVariant = textSecondary; surfaceContainerLowest to Highest =
light #FFFFFF, #FAF9F6, #F4F3EF, #EEEDE8, #E8E6E1 and dark #121214,
#18181B, #1C1C1F, #232327, #2A2A2F (dialogs, sheets, switch tracks);
outline, outlineVariant; inverseSurface/onInverseSurface as the snack bar
row; inversePrimary = lilac (light theme) or lilac accent (dark theme),
used by the "Undo" action; shadow and scrim black; surfaceTint
transparent.

Sign tints (container / text on it / accent text on it):

| Tint | Light | Dark |
|---|---|---|
| rose | #FFDCE6 / #3D0F1E / #9B2C4E | #34171F / #FFE4EC / #F2A7BF |
| sky | #CDE3FF / #0E2440 / #1D4E89 | #132338 / #E0EDFF / #9CC4F2 |
| lilac | #E7DDFF / #2A1A5E / #5B3FA8 | #221B38 / #EEE8FF / #C3B1F5 |
| peach | #FFD9C7 / #3D1708 / #8A3B1C | #321E16 / #FFE6DA / #F2AE8F |

No yellow or gold anywhere (user, 12 Dec 2026). Camera chrome (both
themes): ink #0E0E10, inkRaised #1C1C1F, onDark #FFFFFF, onDarkMuted
#B9B9C0, accent on dark #9CC4F2 (replaces mint and mintSoft), phrase bar
highlight #2A1A5E (replaces the teal `primaryDark` flash; white phrase
14.9:1, muted text 7.7:1, so the 7:1 rule of the phrase bar holds), live
red #DC2626 (unchanged). Material roles: `primaryContainer` = lilac,
`secondaryContainer` = sky (segmented buttons, selected chips), navigation
indicator = primary with an `onPrimary` icon (the black pill of the
preview; white pill in dark).

Each sign keeps one tint everywhere it appears (Home tiles, recent
translations, History), from an explicit map in
`lib/core/theme/sign_tints.dart`: hello rose, thank_you sky, please lilac,
yes peach, no rose, water sky, bye lilac, sick peach; an unknown id falls
back to a tint picked from its characters, so a history row from an older
model still gets a stable colour (sum of the id's UTF-16 code units modulo
4, not `String.hashCode`, which may differ between the phone and the web
build). A history row whose id is not in the catalogue shows the
sign-language icon instead of a monogram; that icon sits on the same tint.
The sign name is always printed next to the colour, so colour is never the
only clue (15.2).

**Typography**

Plus Jakarta Sans (SIL Open Font License 1.1, Tokotype), static TTFs for
weights 400, 500, 600 and 700, bundled in `assets/fonts/` and declared in
`pubspec.yaml`; never loaded from the network. It replaces Figtree (the
Figtree files and their entry are removed; `OFL.txt` is replaced by the
Plus Jakarta Sans licence and the licence page entry is renamed). Scale
(size / line height, weight, tracking; every style sets `letterSpacing`
and `height` explicitly):

| Role | Use | Style |
|---|---|---|
| displaySmall | Home greeting | 32/40, 700, -1.1 |
| headlineMedium | big screen titles (onboarding) | 28/36, 700, -0.8 |
| headlineSmall = `AppTextStyles.heading` | hero heading | 24/32, 700, -0.6 |
| titleLarge | app bar titles | 20/28, 700, -0.4 |
| titleMedium | section headings, tile values | 18/24, 700, -0.3 |
| titleSmall | list titles | 16/24, 600, -0.1 |
| bodyLarge = `AppTextStyles.paragraph` (400) | paragraphs | 16/24, 400, 0 |
| bodyMedium | secondary text | 14/20, 500, 0 |
| bodySmall | captions | 13/20, 500, 0 |
| labelLarge | links, eyebrows | 15/20, 600, 0 (button themes use the same size at 700) |
| labelMedium / labelSmall | badges, nav labels | 13/16 600 / 12/16 600, 0 |

The live phrase bar keeps its own style (at least 36 sp, contrast at least
7:1, CLAUDE.md section 7).

**Spacing and shape**: 4/8 grid, screen edge 20, gap between bento tiles
12, gap between sections 32 (`AppSpacing.section` changes from 28 to 32;
its only other user, the sign page, gets the same 4 px more air).
Radii nest: hero 28 (`AppRadius.header`), tiles and cards 24
(`AppRadius.xl`), sign tiles and the hand panel 20 (new `AppRadius.tile`),
cards in lists 18 (`AppRadius.lg`, unchanged so other screens do not
shift), buttons 14 (unchanged) or fully round for the start button and
pills.

**The new Home (top to bottom)**

1. App bar on the scaffold colour (no dark band): brand mark tile, the name
   "SignVoice", then two icon buttons: theme toggle (tooltip "Switch to
   dark mode" or "Switch to light mode", chosen from the brightness on
   screen now; pressing it stores the opposite of what is on screen as an
   explicit Light or Dark, so a user on System leaves System on purpose and
   can return to it in Settings) and the existing help button ("How to sign
   clearly").
2. Greeting block: today's date ("Friday, 12 December", `labelLarge`,
   muted, formatted by a small local helper because `intl` is not a
   dependency) and "Good morning" (05:00 to 11:59), "Good afternoon"
   (12:00 to 16:59) or "Good evening" (otherwise) in `displaySmall`, with
   ", <name>" only when a display name is already stored (`displayName`,
   plan 2.3). No name field is added to Settings: that would be a new
   feature, not a design change. Pure functions `greetingFor(DateTime,
   String)` and `longDate(DateTime)` in
   `features/home/domain/greeting.dart`, unit tested at 04:59, 05:00,
   11:59, 12:00, 16:59, 17:00, with and without a name.
3. Hero tile (`HomeHeader`, radius 28, hero colours): eyebrow
   "ASL to speech"; heading "Turn signs into speech"
   (`AppTextStyles.heading`, `Semantics(header: true)` as today); paragraph
   (`AppTextStyles.paragraph`, the same sentence as today); the
   hand panel (`AspectRatio(6 / 5)` of the hero's inner width, radius 20,
   hero panel colour): a `Column` with the `HandLandmarksIllustration` in
   an `Expanded` on top and the "Hello" sample pill under it with 12 dp
   above and below (tooltip, own semantics node, speaks with the user's
   rate and pitch, all as today). Size check: the painter draws the hand at
   0.82 of the shorter side of its box. Today the box is 372 x 192 on a
   412 dp phone (hand 157 dp) and 320 x 160 on a 360 dp phone (131 dp).
   With 6/5 the box is 332 x 205 (hand 168 dp) and 280 x 161 (132 dp), so
   the hand is never smaller than today, and at large text the taller pill
   pushes the hand up instead of covering its wrist. Then the start
   button: full width, 56 high,
   stadium shape, hero action colours, label "Start translating" and a
   trailing arrow icon, opening the live screen as today.
4. Two tiles side by side in an `IntrinsicHeight` row with
   `CrossAxisAlignment.stretch`, so both are always the same height
   (minimum 128, growing with the text); when the text scale is above 1.3
   they stack full width instead, because two 154 dp tiles at 2.0 are too
   narrow. "Sign of the day" (lilac; eyebrow, the existing
   `SignDemoThumbnail` at 44 px in the top right corner, the sign name,
   the handshape and location line it shows today (two lines at most),
   "Learn it" with an arrow; the whole tile is one button that opens the
   sign page) and the status
   tile (sky; eyebrow "Ready to use", value "${SignCatalogue.length} ASL
   signs", badge "Works offline"; the tile opens the Library tab). The
   "No account" fact moves into the privacy note, which already says it.
5. "Signs you can use" with "See all" (opens the Library): all eight signs
   in a horizontal row of tiles, 76 x 76 tinted monogram plus the name
   below, each a button that opens the sign page. Built as a
   `SingleChildScrollView` + `Row` so its height follows text scaling.
6. "Recent translations" with "See all" (opens History): the existing
   `RecentTranslations` (loading, empty and error states unchanged), whose
   `TranslationTile` keeps its `ListTile`, monogram, replay button and
   tooltip; the monogram takes the sign's tint (`SignMonogram` gains an
   optional `tint`, default unchanged, so other callers do not move).
7. The privacy note ("Everything runs on this phone..."), unchanged text.

**Steps (one commit each on `feature/pastel-bento-theme`)**

1. Fonts. Fetch the four static Plus Jakarta Sans TTFs (TTF, not the woff2
   files of the preview: Flutter does not read woff2) and the OFL text
   from the type foundry's repository (`tokotype/PlusJakartaSans`,
   `fonts/ttf/PlusJakartaSans-{Regular,Medium,SemiBold,Bold}.ttf` and
   `OFL.txt`, through jsDelivr; checked reachable on 12 Dec 2026), with the
   commit hash written into CLAUDE.md so the same files can be fetched
   again; check each file opens and that weights 400 to 700 render;
   remove the Figtree TTFs, update `pubspec.yaml`, `main.dart` (licence
   entry name), `AppTheme.fontFamily` and `AppTextStyles`.
2. Tokens. Rewrite `app_colors.dart` (light, dark, tints, camera chrome,
   hand colours, doc comment with every contrast ratio); add
   `app_palette.dart` (`AppPalette extends ThemeExtension<AppPalette>`
   with `light` and `dark` constants, `copyWith`, `lerp` that lerps every
   field including the hand colours, and `AppPalette.of(context)`); add
   `hand_colors.dart` (`HandIllustrationColors`: ground, bone, joint,
   corner; const, `==`, `hashCode`, `lerp`; values from `AppColors`, so no
   hex outside `app_colors.dart`; in `core/theme/` so the theme never
   imports a widget); remove the colours from `AppTextStyles.heading` and
   `.paragraph` (they were const light colours that would show dark text
   on the dark theme) and let the text theme or the caller colour them;
   add `sign_tints.dart` (`SignTint` with container, onContainer, accent;
   `SignTints.forSign(String id, Brightness)`); add `AppRadius.tile`;
   `AppSpacing.section` = 32. Old token names that no screen needs any more
   are deleted, not left unused. The two signer stage colours
   (`avatarBackdropTop/Bottom`) change only together with the clips, in
   step 7b.
3. Themes. `AppTheme.light` and `AppTheme.dark` built by one private
   function from (ColorScheme, AppPalette), cached as `static final` so a
   settings change never builds a new ThemeData. App bar: scaffold colour,
   `textPrimary` title, status bar icons matching the brightness. Text
   theme from the scale above with colours from the scheme. Card borders
   and dividers use `outlineVariant` (pale); controls keep Material's use
   of `outline` (3:1). The Task 2.1 and 2.2 comments go (rule 3).
4. Hand colours. `HandLandmarksIllustration({super.key, this.colors =
   HandIllustrationColors.onInk})`, the class from step 2. `onInk` (light
   theme): ground #1C1C1F, bone #C3B1F5, joint #FFFFFF, corner #9CC4F2;
   `onBone` (dark theme): ground #E9E6DF, bone #3B2585, joint #0E0E10,
   corner #0E2440. Band contrast against the panel (the 0.38 and 0.9
   blends the painter uses) is 2.4 and 7.4 in light and 2.05 and 7.4 in
   dark, against 2.07 and 5.0 for today's mint, so the hand is at least as
   visible as now. The corners are drawn at 55 percent opacity and are
   decorative (inside `ExcludeSemantics`); blended they measure 3.75 and
   3.45. During the 200 ms theme animation the panel and the hand both
   come from the lerped `AppPalette`, so the bands always blend against
   the panel actually on screen. Home is the only caller and
   passes `AppPalette.of(context).hand`; the existing test pumps it with
   the default and does not change. In `_HandPainter` every
   `AppColors.mint` becomes `colors.bone`, `AppColors.cream` becomes
   `colors.joint`, `AppColors.mintSoft` becomes `colors.corner`, and
   `_solid` lerps from `colors.ground` (it is an instance method then);
   `shouldRepaint` compares the clock and the colours. The ground must equal the
   panel behind the hand, or the solid bands would show the wrong blend;
   both come from the same `AppPalette` field. No geometry, timing or
   motion line changes: the diff of this file is read line by line before
   the commit, and must touch only colour lines and the constructor.
5. Theme setting. `SettingsStore.appearance` of a new plain enum
   `Appearance { system, light, dark }` (key `theme_mode`, stored by name,
   default system, unknown value read as system; plan 14.9 row), so the
   store keeps importing only `foundation.dart`. The store also exposes
   `ValueListenable<Appearance> appearanceListenable`, updated by the
   setter, so only an appearance change rebuilds `MaterialApp`, not every
   slider tick. `app.dart`: a `ValueListenableBuilder` on it wraps
   `MaterialApp` with `theme`, `darkTheme`, and `themeMode` mapped from
   `Appearance` (the only place that knows `ThemeMode`).
   Settings gets an "Appearance" group at the top: "Theme" with a
   `SegmentedButton<ThemeMode>` (System, Light, Dark), same pattern as the
   other segmented settings.
6. Home. Rebuild `home_screen.dart`, `home_header.dart` (greeting + hero),
   `sign_of_the_day_card.dart` (tile), `signs_preview.dart` (tile row), a
   new private status tile, `translation_tile.dart` (tinted monogram),
   `sign_monogram.dart` (optional tint). Keep every callback the shell
   passes in.
7. Other screens. Replace each of the 126 direct `AppColors` uses (15
   files, listed by `grep -rn "AppColors\." lib`) with a theme role,
   `AppPalette` or camera chrome token; check each screen in both themes:
   Library, sign page, History, Settings, Help, onboarding (3 pages and the
   camera step), Practice, live translate (all states: permission, loading,
   no hands, phrase, error), capture (debug), the delete dialog and undo
   snack bar in History, the licence page. `BrandMark` becomes a drawn
   tile (primary colour, `onPrimary` sign-language icon) so it works in
   both themes, keeping `semanticLabel: 'SignVoice logo'`; the launcher
   icon PNG stays (decision Q2). The capture screen's red error text uses
   `colorScheme.error` (raw #DC2626 is 3.99:1 on the dark background).
   `SignMonogram` takes an optional corner radius so the 76 dp Home tiles
   use `AppRadius.tile` (its default stays 18 for other callers).
7b. Neutral signer stage (decision Q3). The clips have their stage painted
   in, so the stage colour lives in three places that must change in one
   commit: `BACKDROP` in `tools/avatar/pack.py`, `AppColors.avatarBackdrop
   Top/Bottom` (used by `SignDemoView`, `SignDemoThumbnail` and onboarding
   behind the clip), and the packed WebP files. New stage: top #F6F5F2,
   bottom #E4E2DD (warm neutral grey, no green tint; reads as a lit stage
   on both themes). Only a repack is needed, no render: the transparent
   frames from the 12 Dec 2026 seamless-loop render are still in
   `tools/avatar/out/` (958 MB, git-ignored; 8 signs, 12 views each).
   Run `py -3 -I tools/avatar/pack.py` (default size and quality, as
   CLAUDE.md records), then check: every sign has `_v00` to `_v11`,
   `_turn` and `_still`; total size within 5 percent of today's 56 MB;
   `test/domain/sign_clip_assets_test.dart` and the sign clip widget tests
   pass; frame 0 of each clip sampled at a corner equals the new top
   colour. Before running, confirm `out/` holds the frames of the current
   clips (same frame count per sign as `sign_demos.json` times the steps,
   which `pack.py` checks itself) and ask the other sessions that none is
   rendering.
8. Tests. (a) `test/domain/theme_contrast_test.dart`: for both palettes,
   every text/background pair in the token tables (including each tint,
   the hero, the sample pill, the snack bar and the camera chrome) is at
   least 4.5:1; the phrase bar pairs at least 7:1; icons at least 3:1
   (the hand is decorative and checked by eye on the phone); computed
   with the WCAG formula in plain Dart (`AppColors` is plain constants,
   so this stays a domain test). (b) `accessibility_test.dart` runs every
   tab in light and in dark.
   (c) `settings_store_test.dart`: appearance default (system), round
   trip of all three values, an unknown stored value read as system, and
   `appearanceListenable` notifying on change only. (d) `home_screen_test.dart`: the hand is on Home, the sample pill
   speaks, start opens the live screen, the sign-of-the-day tile opens the
   sign page, the status tile opens the Library, all eight sign tiles are
   there and open their page, the theme button flips the theme and saves
   it, the greeting uses the display name, and no overflow at text scale
   2.0 on a 360 x 640 screen in both themes, the tiles stacking above
   scale 1.3, the hand's and the logo's semantics labels, the sign of the
   day button label. (e) `greeting_test.dart`. (g) the live and practice
   screens set light status bar icons (find the `AnnotatedRegion` and its
   value). (h) the contrast test also covers `outline` against surface
   and background (3:1).
   (f) the existing `hand_landmarks_illustration_test.dart` passes
   unchanged, plus one test that the colours parameter repaints. Every
   existing test passes with only these intended edits: none is deleted
   or weakened.
9. Checks. `tools/check.ps1` (analyze, format, every test, web build, ml
   tests). Then plan 16.4: Chrome at 412 x 915 and 360 x 640, both themes,
   every tab and pushed screen, text scale 2.0; then a debug APK on the
   Galaxy A15 (`adb install -r`, never uninstall): every screen in both
   themes, the Home hand animating at 60 fps (no new jank in a profile
   build trace of Home), reduced motion shows the still hand, TalkBack
   labels through `uiautomator dump`, theme switch kept after a restart,
   "System" following the phone's dark mode. Screenshots before and after
   into `report/screenshots/`.
10. Docs. CLAUDE.md sections 3 (the Task markers are gone, Assignment 2
    no longer constrains the design), 4 (file list, fonts, the neutral
    signer stage), 7 (design system rewritten: colours, Plus Jakarta Sans
    and its pinned commit, scale, bento, dark theme; the "never" list
    stays and gains "no yellow or gold"); this plan: 14.9 `theme_mode`
    done, 15.2 dark theme done, 9.2 notes the icon follow-up (Q2). Merge
    into `develop` with `--no-ff` only after steps 8 and 9 pass;
    `main` only when the user says so.

**Decisions taken by the user on 12 Dec 2026**

- Q1, app bars and Assignment 2: the assignment is over; design for looks.
  Light app bars on the scaffold colour (title #0E0E10 in light, #F4F4F5
  in dark); the Task markers go (rule 3).
- Q2, launcher icon and splash: stay teal for now; recoloured in a
  separate follow-up step after the user has seen the new screens on the
  phone. Done the same day on `feature/launcher-icon-splash`: the user
  asked for a new logo rather than a recolour (9.2), and the splash
  follows the app background (15.2).
- Q3, signer stage: repack every clip on a neutral stage (step 7b).
- Copy (asked during the build): keep on-screen text concise, with clear
  spacing and type hierarchy. This replaces the "word for word" part of
  rule 1 for descriptions: the hero paragraph became one line ("Sign to
  the camera, hear it spoken."), its eyebrow (a repeat of the heading)
  and the handshape line of the sign-of-the-day tile went, and the long
  descriptions in History, Library, the sign page, Settings, Help,
  onboarding and the camera messages were cut to a few words. Labels that
  tests and TalkBack rely on are unchanged, and errors still say what to
  do.

**Found while building (12 Dec 2026)**

- The dark theme's snack bar is light, so `inversePrimary` there is the
  deep lilac #5B3FA8 (6.6:1), not the lilac accent the table named
  (1.75:1); found by the contrast test.
- The greeting is its own widget (`home_greeting.dart`, one public widget
  per file); the camera scaffolds share `CameraScaffold`; the brand mark
  no longer loads `icon.png`, so that file is no longer bundled (the
  launcher icon tool still reads it).

**Risks and how they are handled**

| Risk | Handling |
|---|---|
| A colour left hard-coded looks wrong in dark | step 7 grep must end with `AppColors.` only in theme files and camera chrome; both-theme accessibility tests |
| The Home hand changes by accident | only colour lines change (step 4), diff reviewed, existing test unchanged, phone check |
| Large text overflows the new tiles | tiles have minimum, not fixed, heights; overflow test at 2.0 on 360 x 640 |
| Rebuilding MaterialApp on every settings change animates the theme | cached `static final` themes; equal ThemeData does not animate |
| Status bar icons unreadable | `systemOverlayStyle` per theme on the app bars; the three camera screens wrap their scaffolds in a light `AnnotatedRegion` (rule 7, test 8g) |
| Font fetch fails (TLS interception) | jsDelivr worked on 12 Dec 2026; retry, else GitHub raw; files checked before commit |
| Web build breaks | `tools/check.ps1` builds web; fonts are plain assets |
| Another session edits the same files | branch from current `develop`; ask other sessions before starting (12 Dec 2026: none planned) |
| Splash colour differs from the chosen theme for a moment (the window background follows the phone's dark mode, not the app setting) | accepted: under half a second, no text. With Q2 the splash uses the app's own light and dark backgrounds, so only a phone in dark mode with the app set to light (or the reverse) still sees the change |
| Every settings change (a slider drag) rebuilds `MaterialApp` | avoided: only `appearanceListenable` rebuilds it (step 5) |
| `design/` previews (HTML and woff2 fonts) committed by accident | `design/` is added to `.gitignore` in the plan commit; the previews stayed on the laptop and were deleted once the redesign shipped (user, 12 Dec 2026) |

### 14.14 Folder redesign (D19)

Asked by Abdul Mateen on 13 Dec 2026. Replaces the look of 14.13; the
tokens are in CLAUDE.md section 7 and `app_colors.dart`.

Reasons, from a review of the screens and published studies (not a test with
Deaf users, which is still worth doing): all eight signs shared nearly the
same small picture; the translated word was small; steps were text below the
first screen; several buttons were icons only; text went down to 12 sp.

Step 1 (built on `feature/folder-redesign`): colours and type for the whole
app, logo, launcher icon, splash, Home. Home now holds the moving hand, three
folders (sign of the day, Greetings, Needs) and "Start signing". Left out of
Home on purpose: the greeting, the sample phrase, the status tile, the sign
row, recent translations (History tab) and the theme button (Settings).

Step 2 (built on the same branch): the Signs tab (was Library), eight folders
with stepped tabs and each sign's drawn hand. A category folder on Home opens
it on that category, with "All signs" to go back; the filter chips are gone.
Above 1.3 times text the folders become a plain list.

Step 3 (built on the same branch): the sign page. The 3D signer with Pause,
Slow, Normal and Turn (a quarter turn each press, so dragging is never
needed), then two or three steps, each a drawn person from the sign's own
recording with a few words, all on the first screen of a 412 x 915 phone.
"Back", "Hear it" and "Try it" have words, and "Try it" stays at the bottom.
The steps were shortened, so a person who knows ASL should check the words
together with the drawings. The long "start and finish" tip is now one row
under "What the camera looks for". Sick says that its pictures show one hand.

Next steps, in this order:
1. Live and practice: the word as wide as the phone, buttons with words, and
   no confidence figure (this changes 14.4; agree it first).
2. History, Settings, Help, onboarding.

Still to check on a phone: the launcher icon under round masks, the hand-over
from Android's splash to `SplashGate`, and the Home hand's frame rate in a
profile build. The report's screenshots and source appendix need a rebuild
before it is submitted again.

## 15. Phase 6: Testing, polish, release, report, demo

### 15.1 Tests

- Unit (host): contract, features, parity, stabiliser, catalogue and label
  match, settings store (`SharedPreferences.setMockInitialValues`), history
  and practice repositories (`sqflite_common_ffi`).
- Widget (host): onboarding pages, the dominant-hand choice, all three
  permission outcomes and "Not now", live
  screen with `ReplayLandmarkSource` and `FakeSignClassifier` (event shows
  the text and adds history; with `save_history` off it adds nothing),
  the idle and paused states of 13.3, each error state of 13.5, empty
  history, history error state (database failed, 14.1),
  library chips and detail, settings changes, dashboard with empty and
  non-empty data.
- Accessibility in widget tests (skill: `flutter-accessibility`): run each
  main screen with semantics enabled and check
  `androidTapTargetGuideline`, `labeledTapTargetGuideline` and
  `textContrastGuideline`, also at text scale 2.0. The phrase bar announces
  each new phrase once; status hints do not repeat announcements.
- Permission dialogs are native and cannot be tapped by Flutter finders
  (skill: `flutter-device-testing`). On the phone, set each state before a
  manual check with `adb shell pm revoke com.signvoice.signvoice
  android.permission.CAMERA` and `pm grant`, and record the result. No
  Patrol or other native-UI framework is added.
- On the phone: the integration tests of 13.6.
- Python: pytest for features, contract and segmentation.
- Acceptance test by the team: both members sign each core sign 10 times in
  two places not used for training (one like the demo room), plus 2 minutes
  of idle movement per place. Log per-sign accuracy and false triggers in
  `ml/reports/acceptance.md`. These are the numbers for the report.

### 15.2 Polish

- Dark theme from the existing tokens (Should).
- Splash (done 12 Dec 2026, with the 14.13 redesign): Android 12 and newer
  ignore `launch_background.xml` and use the SplashScreen API.
  `values-v31/styles.xml` and `values-night-v31/styles.xml` set
  `android:windowSplashScreenBackground` to the app background
  (`@color/splash_background`: #FAF9F6 light, #121214 dark, in
  `values[-night]/splash_colors.xml`) and the icon background to ink, so
  the splash shows the launcher icon in its ink circle and hands over to
  Home without a colour jump. The system icon is used as is (no
  `windowSplashScreenAnimatedIcon`). `launch_background.xml` (before
  Android 12) and the `NormalTheme` window behind Flutter use the same
  colour, so there is no white or black flash either.
- Accessibility: semantic labels, 48 dp targets, text scale up to 200 percent
  without overflow on every screen, phrase bar contrast at least 7:1, no
  information shown only by colour, TalkBack pass on the main flow.
- Performance (skill: `flutter-performance`): measure in profile mode on the
  Galaxy A15, never in debug mode. Record a baseline DevTools trace of the
  live screen before any optimisation, note the rendering backend (Impeller),
  and change only what the trace points to. A 5-minute run with processed
  rate, UI and raster frame times, memory (`adb shell dumpsys meminfo
  com.signvoice.signvoice`) and battery drop is written down before and
  after. APK size breakdown with `flutter build apk --analyze-size
  --target-platform android-arm64`.

### 15.3 Release signing and versioning

- Create a release keystore with `keytool`; keep the `.jks` and
  `key.properties` out of git (9.4) and keep a backup on a USB drive. Switch
  the release build type off the debug signing config.
- Switching from the debug-signed to the release-signed app needs an
  uninstall, which deletes app data. Pull all clips first (11.2).
- Version `1.0.0+N` in `pubspec.yaml` for the submission; increase `N` for
  every APK given to anyone.

### 15.4 Release build checks

- `flutter build apk --release --split-per-abi`; the arm64 APK is the one to
  install and submit. Target under 60 MB (MediaPipe and TFLite native
  libraries are large; the two `.task` models add about 13 MB).
- Merged release manifest: CAMERA and VIBRATE only, no INTERNET, no
  RECORD_AUDIO.
- Install the release APK and run the full flow in airplane mode, including
  first launch, onboarding and TTS.

### 15.5 Report

- The old report tooling was deleted with `assignments/` (9.1). Recreate it
  in `report/` without npm packages: an HTML source with an A4 print
  stylesheet, printed by the installed Chrome with
  `chrome --headless --no-pdf-header-footer --print-to-pdf=report.pdf report.html`;
  page numbers come from CSS `@page` margin boxes (supported since Chrome
  131). Add `puppeteer-core` or `pdf-lib` only if this proves insufficient,
  and only after the user approves them. Code snippets are cut from the real source files so they
  always match the code.
- Content, both names on the cover: problem; users; why no login (2.3); sign
  choice and scope; limitations (2.4); architecture diagram; contracts
  (coordinates, frame rate, features); data collection; model; CV, test,
  cross-signer and event-level results; latency and acceptance results;
  screenshots from the phone; proposal compliance (17); future work.

### 15.6 Live demo

- Mirror the phone to the laptop and projector with `scrcpy` over USB, so
  the class can see the text (scrcpy can also forward the phone's audio on
  Android 11 and newer, so TTS is heard through the laptop speakers).
- Rehearse the 8 signs in a fixed demo order at least twice in the demo
  room; check the light beforehand; plain background behind the signer; phone
  charged and in airplane mode (shows it is offline); release APK installed;
  history cleared before the demo; a backup phone with the APK installed.
- Prepare a 30-second screen recording of a working run as a fallback if
  the room light makes recognition fail.

Gate 6: release APK works offline on the phone; report PDF done; demo
rehearsed twice.

## 16. Engineering rules

### 16.1 Definition of done (every feature)

- Checked in the browser at phone size first, then works on the phone, not
  only in tests (16.4).
- `tools/check.ps1` passes: `flutter analyze` with no issues,
  `dart format --set-exit-if-changed` on `lib`, `test` and
  `integration_test` (each only if it exists, since `dart format` fails on
  a missing path),
  `flutter test`, and `pytest ml/tests` (skipped with a message while `ml/`
  does not exist yet).
- New widgets follow CLAUDE.md section 5 (const, tokens, semantic labels,
  48 dp targets, doc comments).
- CLAUDE.md updated when structure, packages or decisions change.

### 16.2 Git

Branch rule (user, 6 Dec 2026; replaces the v3.5 text that forbade Claude
from creating branches):

- `main` is the stable branch. Nothing is committed or pushed to `main`
  directly; it only receives a merge from `develop` when the user confirms
  (normally at a gate).
- `develop` is the integration branch. All work starts from it.
- Each piece of work gets its own branch from `develop`: `docs/<topic>`
  for plan and CLAUDE.md changes, `chore/<topic>` for setup and tooling,
  `feature/<step>-<topic>` for app and ML work (for example
  `feature/s2-landmark-spike`), `fix/<topic>` for bugs.
- On its own branch Claude commits at every checkpoint (small commits,
  plain messages, no attribution) and pushes the branch to `origin`.
- A branch is merged into `develop` (with `--no-ff`) only after
  `tools/check.ps1` passes and, for anything the browser or phone can show,
  after the 16.4 checks. Merging `develop` into `main` waits for the user.

`origin` is the team's private GitHub repository.

### 16.3 Sharing the finished app (D8)

One developer builds the whole project on one laptop, so no code exchange is
needed while building. When the project is complete:

1. Build the release APK (15.4) and run the airplane-mode check.
2. Give the arm64 APK file to the teammate locally (USB cable or the phone's
   nearby sharing). No upload to any hosted service.
3. On the teammate's phone: allow "Install unknown apps" for the file
   manager, install, run onboarding once.
4. Any later fixed version must be signed with the same release key and have
   a higher build number (`1.0.0+N`), so it installs as an update without
   deleting the teammate's history.
5. If the teammate also needs the source code, give them access to the
   private GitHub repository, or a `git bundle` of `main` on a USB drive.

### 16.4 Test order: browser first, then the phone (user rule, 6 Dec 2026)

Building and installing on the phone is slow (a debug APK build, `adb
install`, then finding the screen again), so every change that the browser
can show is checked there first, at the phone's size, and only then on the
phone.

1. `tools/check.ps1` passes (analyze, format, host tests).
2. **Browser at phone size**: `flutter run -d chrome --no-web-resources-cdn`
   (hot reload with `r`), with Chrome's device toolbar (F12, then
   Ctrl+Shift+M) set to a custom device "Galaxy A15" whose width and height
   are the phone's `adb shell wm size` divided by `adb shell wm density` /
   160, and that same ratio as the device pixel ratio. These are read once
   at Gate 0 and written in CLAUDE.md section 9; until then use 412 x 915 at
   2.625. Also look at one small phone (360 x 640) for overflow. Fix
   everything visible here before moving on. For automated looks (by
   Claude, or before a commit): serve `build/web` locally and screenshot it
   with headless Chrome inside a page that holds the app in an `<iframe>` of
   exactly the phone's size. Chrome will not make a window narrower than
   about 500 px, so a plain `--window-size=412,...` screenshot lays the app
   out wider than the phone and gives a false result (seen on 6 Dec 2026).
3. **Then the phone**: `flutter build apk --debug`, `adb install -r` (never
   `flutter install`, 9.6), and repeat the same checks on the real screen,
   plus everything the browser cannot show.

What the browser cannot test, so these always go straight to the phone:
the camera, MediaPipe, TFLite, Android TTS voices and the TTS settings
intent, vibration, keep-screen-on, sqflite, runtime permissions, app
lifecycle (pause, resume), the system bars and predictive back, the
splash, real fonts at the phone's density, and every performance number.
The spike (10), capture (11), on-device recognition (13) and performance
work (15.2) are phone-first steps.

What this needs from the code, so the app keeps compiling and running on
the web:
- Code that imports `dart:io`, `dart:ffi`, `tflite_flutter`, `sqflite` or
  a platform channel lives only in `data/` implementations (and
  `core/services/`) behind interfaces; nothing in `domain/` or
  `presentation/` imports it.
- One place, `core/services/service_factory.dart`, picks the
  implementations with a conditional import (`if (dart.library.io)`): on
  Android the real ones; on the web an in-memory `HistoryRepository` and
  `PracticeRepository`, a `DeviceChannel` that does nothing, the
  `FakeSignClassifier`, and a `ReplayLandmarkSource` that plays one short
  sample clip from the spike (`assets/demo/sample_clip.jsonl`, under
  100 KB, also used by widget previews). So the live screen, history and
  practice can all be clicked through in the browser with fake data.
- `shared_preferences` and `flutter_tts` work on the web as they are;
  `permission_handler` and `path_provider` are only called through the
  Android implementations.
- `tools/check.ps1` also runs `flutter build web --no-web-resources-cdn`,
  so an import that breaks the web build is caught at once, not when
  someone next opens the browser.
- The web build is a development tool only (CLAUDE.md section 4); it is
  never shipped or hosted.

### 16.5 Agent skills and tools

The project has 28 vendored agent skills in `.claude/skills/` (sources and
exclusions in `.claude/SKILLS.md`), UI/UX Pro Max as a global plugin, and the
official Dart MCP server in `.mcp.json`. CLAUDE.md section 11 maps tasks to
skills and lists where project rules override skill advice (no commits
unless asked, no extra packages, no Flutter Driver, no cloud ML services).

| Phase | Skills used |
|---|---|
| 0 Housekeeping | `dart-run-static-analysis` (stricter lints), `dart-resolve-package-conflicts` (icon package move), `verification-before-completion` |
| 1 Spike | `flutter-media` (camera stream and lifecycle), `flutter-platform-integration` (Kotlin channel), `dart-concurrency` (back-pressure, generations), `flutter-performance` (fps and frame cost in profile mode), `flutter-device-testing` (phone runs), `systematic-debugging` (rotation, handedness, R8 crashes) |
| 2 Capture and data | `flutter-media`, `flutter-persistence` (clip files), `flutter-implement-json-serialization` (JSONL), `ml-engineer` (session design) |
| 3 Training | `ml-engineer` (grouped CV, untouched test set, subgroups, export), `systematic-debugging` |
| 4 On-device recognition | `test-driven-development` (contract, features, stabiliser), `dart-add-unit-test`, `dart-concurrency` (streams, isolate decision), `flutter-add-integration-test` and `flutter-device-testing` (TFLite parity and replay on the phone), `flutter-performance` (latency, fps) |
| 5 Screens | `ui-ux-pro-max`, `frontend-design`, `flutter-accessibility`, `flutter-fix-layout-issues`, `flutter-build-responsive-layout`, `flutter-add-widget-preview`, `flutter-add-widget-test`, `flutter-persistence` (sqflite, settings), `flutter-apply-architecture-best-practices` (layering only), `dart-use-pattern-matching` |
| 6 Testing, release, report | `flutter-add-widget-test`, `flutter-accessibility`, `flutter-device-testing`, `flutter-performance`, `dart-collect-coverage` (numbers for the report), `dart-write-documentation` |
| Every gate | `verification-before-completion`, then `requesting-code-review`; review findings handled with `receiving-code-review` |
| Any failure | `systematic-debugging` first, `dart-fix-runtime-errors` for Dart exceptions |

## 17. Proposal compliance

| Proposal item | This plan | Note for the report |
|---|---|---|
| Native Kotlin, Jetpack, CameraX | Flutter, `camera` plugin (CameraX underneath), small Kotlin channel | Course requires Flutter |
| 50 signs | 8 core everyday ASL signs, stretch 15 | Teacher allows any everyday signs; accuracy first |
| Hand and pose landmarks | Kept (pose gives the body anchor for location) | |
| TFLite classifier | Kept (pure Dart fallback, 7) | |
| Android TTS | `flutter_tts` (uses the Android engine) | |
| Room for library and history | Library as a Dart catalogue, history and practice in sqflite | 8 fixed signs do not need a database |
| Library with search and category filter | Category chips kept; search only past 12 signs | |
| Practice mode (target users section) | Should item | |
| History with replay and clear | Kept | |
| Settings: voice, rate, camera | Kept, plus more | |
| Offline | Kept and verified (no INTERNET permission) | |
| Firebase (authentication, sync) | Not done; no login by design (2.3) | Was optional future work |

## 18. Team roles

- Developer (one member): everything in this plan: environment, spike,
  capture screen, data pipeline, training, recognition pipeline, all screens,
  storage, TTS, animations, tests, release, report.
- Teammate: second signer (S02) in the recording sessions and the acceptance
  test, learns the 8 signs with the developer, receives the finished APK
  (16.3).
- If the teammate cannot join the recordings, all sessions are by one signer
  (the capture screen's countdown lets one person record with the phone
  propped up). The cross-signer check (12.3) is then dropped and the report
  states that the model was trained on one person. Gate 4 and the
  acceptance test then use that one signer, plus at least one other person
  who learns the 8 signs, reported separately as an untrained-signer check.

## 19. Risks and mitigations

| Risk | Likelihood | Mitigation |
|------|-----------|-----------|
| MediaPipe from Flutter too slow or too hard | Medium | Spike first with go criteria, Option B fallback, then hand-only fallback |
| Native packages do not build on AGP 9.1 / Kotlin 2.4 / Gradle 9.3 | Medium | All native packages built together in the spike (10.3 step 3); pure Dart classifier fallback (7) |
| Only one or two signers, so the model overfits to them | Medium | Many varied sessions, augmentation, session-split evaluation, cross-signer check, limitation in report |
| Signs learned wrongly from videos | Medium | One reference video per sign, written specs, both practise together |
| Please/Sorry, Hello/Thank you or Thank you/Water confused | Medium | Location features, early confusion check (11.6), swap list ready |
| False triggers during normal movement | Medium | Large "none" class, per-class thresholds from CV, streak rule, continuous-recording evaluation |
| Native library not 16 KB aligned (prebuilt TFLite in a plugin) | Medium | Check in the spike (10.3 step 5); pure Dart or Kotlin LiteRT fallback (7) |
| Disk space on C: (12 GB free, 96 percent used, 5 Dec 2026) runs out during TensorFlow install or Gradle builds | Medium | Check `df -h /c` before big downloads, one venv only, `flutter clean` old builds, Gradle cache cleanup |
| Latency number wrong because clocks differ, or frame times missing (`CameraImage` has no timestamp) | Low | One session stopwatch for every frame time (4.6); latency gate measured from the screen recording (13.7), not from in-app numbers |
| Clips cannot be copied off the phone (`adb` access to `Android/data` on Android 17) | Low to medium | Checked in the spike with the sample clips (10.3 step 7); `run-as` fallback (9.6) |
| Labels from speed-based segmentation are wrong because the window is shorter than the sign plus its approach | Medium | T fixed from measured segment durations at Gate 2 (4.2, 12.1), 4 s clips, plots checked by eye |
| Help's two touching hands make MediaPipe lose one hand | Medium | Tested in the spike (10.3 step 2); swap for Wait (section 3) |
| Tuning and testing on the same data inflates results | Medium | Test sessions fixed before recording and used once, early stopping inside folds, threshold rule, `continuous_dev` against `continuous_test` (11.5, 12.2, 12.3) |
| Python and Dart features differ | Medium | Written contracts (4), parity fixtures and tests, version checks at load |
| Coordinate or handedness mistakes (mirroring, rotation) | Medium | Contract 4.1, verified in the spike with the overlay, slot rules robust to label noise |
| Clips lost (uninstall, id change, signing change, laptop failure) | Medium | Pull after every session, data committed to git plus a USB copy (11.2, 11.7) |
| Release build crashes (R8 strips MediaPipe) | Medium | Release build in the spike and again at Gate 5, keep rules |
| Camera keeps running in background, battery drain, heat | Medium | Live screen as a route without forward navigation, lifecycle handling, idle auto-pause, low resolution if enough |
| TTS voice not installed offline, or engine not found | Low to medium | Availability check, message and link to TTS settings, TTS_SERVICE query in the manifest |
| Test phone lost or broken | Low | The teammate's Android phone as backup; features are body-normalised, so the model transfers reasonably |
| Demo room light differs from training | Medium | A session in a similar room, light check before the demo, sensitivity setting, fallback recording |

---

## Appendix A: Review of v2.1, flaws found and where v3 fixes them

Critical (would break the recogniser or give false results):

1. **Frame-rate contract contradicted itself.** The go criterion accepted
   12 fps while the window, resampling and stabiliser assumed 15 fps, and the
   stabiliser counted frames ("every 3rd frame") instead of time. Fixed: F
   measured and fixed at Gate 1, sample-and-hold resampling on a time grid,
   time-based stabiliser (4.2, 10.3, 13.3).
2. **Mirroring and handedness were ambiguous.** The front camera stream is
   not mirrored while the preview is; MediaPipe labels handedness as if the
   image were mirrored; the clip flag `"mirrored": true` and the step "undo
   mirroring" could each be implemented two opposite ways, and Python and
   Dart could disagree. Fixed: one canonical frame, Kotlin converts labels to
   the signer's real hand, verified in the spike (4.1, 10.3 step 2).
3. **Window labels were undefined.** "Windows centred on the sign" needs the
   sign's onset and offset, which nothing produced, and windows partly
   covering the sign had no label. Fixed: automatic segmentation with manual
   overrides and an overlap rule (12.1).
4. **Thresholds leaked the test set.** Thresholds were "chosen on validation
   data" but only train and test sessions existed. Fixed: grouped
   cross-validation on development sessions, test sessions touched once
   (12.3).
5. **The app's real behaviour was never evaluated offline.** Window accuracy
   says nothing about missed events, double fires or false triggers during
   continuous signing. Fixed: continuous scripted recordings and event-level
   targets, with a Python copy of the stabiliser checked against Dart (11.5,
   12.4, 13.6).
6. **Left-handed handling contradicted itself.** Canonicalisation by setting
   and mirror augmentation were both planned. Fixed: canonicalisation only,
   tested with one mirrored session (4.4, 11.3, 12.2).
7. **Option A would block the Android main thread and build an unbounded
   queue.** MethodChannel handlers run on the main thread by default, and no
   frame dropping was planned, so latency would grow without limit. The
   double frame copy was not listed as a cost. Fixed: background task queue,
   one frame in flight, buffer reuse, resolution measured (10.2).
8. **Native build compatibility proven too late.** The project is on
   AGP 9.1, Kotlin 2.4 and Gradle 9.3, and `tflite_flutter` was only added in
   Phase 4. Fixed: all native packages built together in the spike, pure Dart
   and LiteRT fallbacks (7, 10.3 step 3).
9. **Model tests could not run as planned.** `flutter test` on Windows has no
   TFLite library, so the parity and replay tests would fail on the laptop.
   Fixed: pure Dart tests on the host, model tests with `integration_test` on
   the phone (13.6).
10. **The camera would ask for the microphone.** `CameraController` defaults
    to `enableAudio: true`, which contradicts the privacy claim. Fixed:
    `enableAudio: false` and a RECORD_AUDIO check in the merged manifest
    (10.2, 10.3 step 6, 15.4).
11. **Training data could be lost.** Uninstalling, changing the
    applicationId (planned for Phase 6) or switching the signing key deletes
    the app's external files folder; there was no backup rule. Fixed: D2
    decided at Gate 0, pull after every session, data committed (6, 11.2,
    11.7, 15.3).
12. **No order of work across phases**, and no rule for when to abandon
    Option A. Fixed: ordered steps with gates, no dates by the team's choice
    (8, 10).

App and product:

13. **The dashboard fakes a logged-in user** ("AM" avatar, "Welcome back,
    Abdul", notifications bell) although the app has no accounts. Fixed:
    explicit no-login decision and replacements (2.3, 14.10).
14. **"Permanently denied" could not be detected.** The `camera` plugin
    reports a denial but not whether it is permanent. Fixed: D10,
    `permission_handler` recommended (7, 14.3).
15. **Vibration was unreliable.** `HapticFeedback` depends on the system
    touch-feedback setting and can be silent, which defeats feedback for Deaf
    users. Fixed: system vibrator through `DeviceChannel`, VIBRATE permission
    (14.4, 15.4).
16. **TTS engine lookup would fail on Android 11+.** The `TTS_SERVICE`
    `<queries>` entry was missing. Fixed in 14.7.
17. **Orientation was not locked.** Landscape frames would not match the
    portrait training data. Fixed: portrait lock (9.3).
18. **No bootstrap order and no way to share services** other than passing
    them through every constructor. Fixed: bootstrap and `AppScope` (14.1,
    14.2).
19. **The fake classifier had no interface, and the live screen's preview
    was not abstracted**, so the planned widget tests were impossible.
    Fixed: `SignClassifier`, `LandmarkSource.buildPreview`,
    `RecognitionSession` (13.1).
20. **Screen work needed replay clips before any existed.** Fixed: sample
    clips recorded in the spike (10.3 step 7).
21. **Stabiliser rules were ambiguous**: a different sign was blocked until
    "none" appeared, and holding a sign could repeat it. Fixed: explicit
    state machine (13.3).
22. **"Average response time" cannot be measured inside the app**, because
    the end of a sign is unknown there. Fixed: processing time on the
    dashboard, latency measured with screen recordings (4.6, 13.7, 14.10).
23. **The dashboard mapping was incomplete.** Removing Fingerspelling left a
    broken category row; the Keep learning card, quick actions, bell and
    avatar had no target; tab switching from Home was not possible. Fixed:
    complete mapping table and `selectTab` (14.2, 14.10).
24. **Practice results had no storage, the database had no versioning, and
    5 s was too short for a learner.** Fixed: `practice_attempts` table,
    `onUpgrade` rule, 10 s (14.11, 14.12).
25. **Missing pose and handedness noise were not handled.** Shoulders out of
    frame broke the location feature; slots flipped when MediaPipe changed
    the label. Fixed: pose hold and "step back" state, slot rules a to d
    (4.2, 4.4).
26. **Feature standardisation was undefined**, so Dart and Python could scale
    features differently. Fixed: `Normalization` layer inside the model (4.4).
27. **Opening another page from the live screen would leave the camera
    running underneath.** Fixed: no forward navigation, bottom sheet (13.4).
28. **No battery or heat protection.** Fixed: idle auto-pause and a
    "phone is warm" state (13.3, 13.5).
29. **The planned splash would not show on the Android 13 phone**, because
    Android 12+ ignores `launch_background.xml`. Fixed: SplashScreen API
    attributes (15.2).
30. **The latency gate had no measurement method.** Fixed: screen recording
    and frame stepping (13.7).
31. **The audience cannot see a phone in a live demo.** Fixed: scrcpy
    mirroring with audio, fallback recording, backup phone (15.6).
32. **One-way communication and PSL were not stated as limitations.** Fixed
    (2.4).
33. **Error states of the core screen were not listed.** Fixed (13.5).
34. **TTS spoke bare words** ("Help") where a full phrase serves a
    pharmacist better. Fixed: `spokenText` in the catalogue (14.5).

Phase 0 and environment:

35. **"Set minSdk = 24" was presented as a fix**, but Flutter 3.47 already
    defaults to 24. Corrected: pin it explicitly for safety (9.3).
36. **Python 3.11 is not installed**; the laptop has 3.13 to 3.15, which
    TensorFlow may not support. Fixed: `uv venv` with 3.12 (9.6).
37. **Two launcher icon names would coexist** (`ic_launcher` and
    `launcher_icon`), and the adaptive icon needs a transparent PNG, not the
    JPEG. Fixed (9.2).
38. **Where the MediaPipe models live was not settled.** Fixed: Android
    `src/main/assets/models/`, loaded by Kotlin; the classifier files stay in
    Flutter assets (5).
39. **No .gitignore entries for the venv, keystore and key.properties.**
    Fixed (9.4).
40. **No Python tests, no single check command, no definition of done.**
    Fixed (5, 16.1).
41. **The report had no build path**: the old tooling was deleted with
    `assignments/`. Fixed (15.5).
42. **Unused files after cleanup** (`placeholder_screen.dart`, the
    Fingerspelling photo). Fixed (5).
43. **Decision list gaps**: no D2, and no decisions for roles, sharing the
    app, permissions, login or model rate. Fixed (6).
44. **No plan for handing over the finished app** (signing, updates without
    losing data, local transfer). Fixed (16.3).
45. **Device model unknown and no backup phone.** Fixed (1, 9.6, 19).

## Appendix B: Review of v1 (summary, all still fixed in v3)

1. Location and motion thrown away by wrist-only normalisation: 4.4.
2. Pose dropped although the proposal promises it: 1, 4.4, 17.
3. Circular dependency between data capture and the landmark pipeline: 10, 11.1.
4. Hardest risk (MediaPipe in Flutter) scheduled late: 10.
5. Random train/test split: 12.3.
6. Train/serve skew between Python and Dart: 4, 13.6.
7. Sign language never named: 1, 3.
8. Scope not justified: 2.1, 17.
9. Two-handed signs not handled: 4.4.
10. Wrong static/dynamic labels and an undefined two-model rule: 3, 12.2.
11. Please and Sorry nearly identical: 3, 11.6.
12. Impossible latency target: 12.1, 13.3, 13.7.
13. Window defined in frames with fps unspecified: 4.2.
14. Aspect ratio and mirroring ignored: 4.1, 4.4.
15. "Sample" undefined, "none" class thin, no variety plan: 11.3.
16. LSTM/GRU suggested without TFLite caveats: 12.2.
17. Isolates before measuring: 13.2.
18. "Acceptable accuracy" as the done criterion: 12.4, Gate 4.
19. Camera running in the background: 13.4.
20. Who holds the phone never considered: 13.4, 14.3.
21. Audio-first feedback for Deaf users: 14.4.
22. Settings storage, permanent denial, keep-screen-on, TTS check, minSdk missing: 7, 9.3, 14.
23. Library media without a source: 14.6.
24. Practice mode dropped: 2.2, 14.12.
25. Dashboard metrics undefined: 14.10.
26. No state or routing approach: 14.2.
27. Release build left to the end: 10.3, 15.3, 15.4.
28. No testable camera abstraction: 13.1.
29. Arbitrary "20k stars" research filter: 10.1.
30. CLAUDE.md asked to record results before they existed: 9.5, 10.1.
31. Stale workspace facts: 9.1.
32. Defects in the uncommitted launcher icon work: 9.2.
33. Strictly sequential work: 8, 18.
34. No priorities or cut order: 2.2.
35. No proposal compliance check: 17.
36. No live demo preparation: 15.6.
37. Vague decision list: 6.

## Appendix C: Improvements from the skills review (v3.1)

After the skills were installed, each relevant skill was read against this
plan. These changes came out of it:

1. Channel contract written in one doc comment on both sides, contract
   version checked at `start`, values validated, typed Dart errors; Pigeon
   rejected for code generation (10.2, `flutter-platform-integration`).
2. Generation numbers on camera starts and switches, so stale results are
   dropped (10.2, `dart-concurrency`).
3. Camera open, close and switch serialised; late initialisations from an
   old generation disposed; resume only when the live route is on top and
   was running; five distinct permission outcomes (13.4, `flutter-media`).
4. Inference isolate, if ever needed, is one long-lived worker with
   transferable buffers, never `Isolate.run` per call (13.2,
   `dart-concurrency`).
5. Database migrations: ordered paths, sqflite transaction, real version 1
   fixture, never delete on failure (14.11, `flutter-persistence`).
6. Accessibility guideline matchers in widget tests, at text scale 2.0
   (15.1, `flutter-accessibility`).
7. Permission states set with `adb shell pm grant/revoke` for manual checks,
   no native-UI test framework (15.1, `flutter-device-testing`).
8. Performance measured in profile mode with a baseline trace and the
   rendering backend recorded, plus an APK size breakdown (15.2,
   `flutter-performance`).
9. Subgroup accuracy per recording condition, Wilson intervals, and
   dependency versions in `model_info.json` (12.3, 12.5,
   `ml-engineer`).
10. A design pass for every screen: UI/UX Pro Max lookup, design system as
    the brief, widget previews for every state, `frontend-design` critique
    (14, `ui-ux-pro-max`, `frontend-design`).
11. Verification and a code review before every gate (16.5, Superpowers).
12. Test phone, disk space and Android 17 facts updated from the
    environment check (1, 6, 9.6).

## Appendix D: Review of v3.1 and the existing app (v3.2)

Flaws found on 5 Dec 2026 and where they are fixed.

1. The app's screens claimed 50 signs, invented usage numbers and a
   logged-in user, contradicting 2.1 and 2.3: 9.7.
2. Stock photos with no relation to the product and loose typography from
   inherited letter spacing: 9.7, CLAUDE.md section 7.
3. "Runs on API 37 in compatibility mode" was wrong; behaviour changes
   follow the target SDK: 1.
4. 9.2 still described the broken icon state and the old cyan
   `#0E7490` after the icon had been redone in `#032A2A`: 9.2.
5. 9.6 asked for Android Studio and JDK 17; the laptop has neither and
   works with the command-line SDK and JDK 21. It also said "Android 13
   notes" for an Android 17 phone: 9.6.
6. Predictive back (enforced by target SDK 36) and the 16 KB page-size
   rule were missing: 9.3.
7. `flutter install` can uninstall the app first and delete recorded
   clips; installs now use `adb install -r`: 9.6, CLAUDE.md section 8.
8. CLAUDE.md section 6 said samples with no hand are dropped, which
   contradicts the "none" class and 12.1 (rest windows, often handless, are
   "none"): CLAUDE.md section 6 now follows 12.1.
9. CLAUDE.md section 6 set focal loss as the starting point while 12.2 says
   class weights: 12.2 wins; focal loss is an alternative to compare.
10. CLAUDE.md section 6 copied Model Maker's head and 10 epochs as the
    starting model, but 12.2 specifies a Conv1D model over a window with
    early stopping: clarified that only the conventions are copied.
11. 2.2 and the cut order referred to a "Keep learning" card that no longer
    exists: 2.2.
12. 14.5 asked for a grid, which wraps badly at large text before
    animations exist: list (14.5).
13. 14.10 described the old dashboard as current: updated with what 9.7
    did and what remains.
14. Section 5 still listed `assets/images/` for dashboard photos: section 5.
15. The adaptive icon foreground is not transparent: check on the phone
    (9.2).
16. The root `.gitignore` holds only `node_modules/`: 9.4.

## Appendix E: Second critical pass (v3.3)

Done on 5 Dec 2026 over the whole plan and CLAUDE.md, after the UI refresh.
Grouped by how much damage each would have caused.

Would have produced wrong results:

1. **Shipped model trained on the test sessions.** 12.5 retrained the app
   model on everything, including the test sessions, while 13.6 replays the
   test sessions through the app model. The replay check would have measured
   a model on its own training data. Fixed: ship the development-only model
   (D14, 12.5).
2. **Clip format had no dominant hand.** 4.4 step 2 needs it per clip, but
   the 4.3 schema had no field, so Python could not canonicalise left-handed
   clips. Fixed: `dominant_hand` in every clip (4.3, 11.1).
3. **Detector settings not fixed.** Training clips and live input could use
   different MediaPipe confidences, a classic train/serve skew. Fixed:
   settings are part of contract 4.1 and stored in clips and
   `model_info.json`.
4. **Processing time compared two clocks.** The camera timestamp (time since
   boot) was subtracted from a Dart time. Fixed: clock rule in 4.6.
5. **Division by zero in features.** Palm size and shoulder width could be
   near zero. Fixed: clamps in 4.4, applied identically in both languages.
6. **Slot rule 3d did not say which image side is "right".** Python and Dart
   could pick opposite sides. Fixed: image sides stated in 4.1, rule 3d
   explicit.
7. **Hello and Thank you differ only by location**, which breaks the
   two-difference rule of section 3, and nothing watched for it. Fixed: named
   as a risk pair in 3, 11.6 and 19.

Would have caused build, release or runtime trouble:

8. Prebuilt native libraries (TFLite inside `tflite_flutter`) may not be
   16 KB aligned: alignment check in the spike and fallback trigger
   (7, 10.3, 19).
9. `permission_handler` was scheduled for Phase 5, but the live screen's
   permission states in Phase 4 need it: moved to Phase 4 (7).
10. Releasing the camera on `inactive` loops while the permission prompt is
    open: exception added (13.4).
11. "Version from the build" needed `package_info_plus`, which is not in the
    package list: constant plus a unit test instead (D15, 14.9).
12. The splash background was set to "the primary colour", which since 9.7
    is a lighter teal than the icon and app bar: ink (15.2).
13. `textMuted` gave 4.3:1 on the background colour, below WCAG AA for
    13 sp text: darkened in code (9.7 note, CLAUDE.md section 7).
14. The help page said "an arm's length or more" while onboarding and data
    collection use 0.5 to 1.5 m: help text fixed in code.

Contradictions and stale text:

15. 16.2 told the developer to create a branch per feature, while CLAUDE.md
    forbids Claude from creating branches: clarified (16.2).
16. 13.3 said three ticks are "0.6 s of agreement"; at 200 ms per tick they
    span 0.4 s (13.3).
17. 13.4, 14.2 and 14.10 still referred to quick actions, category cards and
    the stat tiles removed in 9.7 (13.4, 14.2, 14.10, section 3).
18. 14.2 put the constant `SignCatalogue` into `AppScope`: imported directly.
19. Section 7 still said `flutter_launcher_icons` was under `dependencies`.
20. 9.6 called "Only this time" an Android 17 behaviour; it has existed since
    Android 11 (9.6).
21. The report tooling needed two npm packages without approval; Chrome's
    own headless print does the job (15.5).
22. 10.1 and Gate 1 put research notes into CLAUDE.md, which holds rules and
    state only: notes go to 10.4, numbers to CLAUDE.md.
23. `tools/check.ps1` would fail while `ml/` does not exist: pytest skipped
    until then (16.1).
24. Decision D9 was missing without explanation (6).
25. Section 8 still scheduled the library, which exists since 9.7.

CLAUDE.md fixes in the same pass: plan version, asserts versus runtime
checks for model files, the detector-confidence rule, "one folder per sign"
(our data is one file per session), SafeArea wording, the stale hero-card
exception, the absolute "loading, empty and error states" rule, the
`report/` folder, `textMuted`, and "every change is covered by tests".

## Appendix F: Third critical pass (v3.4)

Done on 5 Dec 2026 over the whole plan and CLAUDE.md, checked against the
code in `signvoice/` (analyze clean, 22 tests pass), the Gradle files, the
laptop, and the `camera` plugin's source on GitHub.

Would have produced wrong results:

1. **No camera timestamp exists.** 4.3, 4.6 and 10.2 used "the camera
   timestamp", but the `camera` plugin's `CameraImage` has none (fields:
   format, height, width, planes, lensAperture, sensorExposureTime,
   sensorSensitivity). Option A could not have implemented `t_ms`,
   `detectForVideo` timestamps or `processingMs`. Fixed: one Dart
   stopwatch per session stamps every frame on arrival (4.6, 10.2).
2. **Windows shorter than what they label.** Speed-based segmentation
   measures "leave rest, sign, return to rest" (about 1.5 to 2.5 s), but
   T was fixed at 1.6 s, so most sign windows fell under the "segment
   longer than the window" rule and windows holding only the shared raise
   from rest were labelled as the sign. Fixed: T from measured segment
   durations at Gate 2, extra middle-frame condition, 4 s clips (4.2,
   11.1, 12.1).
3. **3 s clips cut the end** of circling and repeated signs once reaction
   time is added. Fixed: 4 s (11.1).
4. **Throttling the source to exactly F** made the grid repeat and skip
   frames under jitter. Fixed: aim for about 1.5 x F (4.2, 10.2).
5. **Two hands with the same handedness label** matched none of the slot
   rules a to d, so Python and Dart could resolve them differently. Fixed:
   rules c and d cover two hands (4.4).
6. **Pose on every second frame was not in the clip format**: whether a
   frame repeats the old pose or carries none was unspecified, which
   breaks the 1 s pose hold. Fixed: `"pose": null`, held only by the
   contract code (4.2, 4.3).
7. **2D palm size** shrinks when the hand turns edge-on, inflating the
   shape values in exactly the rotating signs. Fixed: 3D palm size with z
   (4.4).
8. **Test sessions chosen after the data was seen**, and the early
   confusion check could have trained on them. Fixed: sessions 5 and 6
   marked `test` in `sessions.csv` before recording; early check on
   sessions 1 to 3 only (4.3, 11.3, 11.6, 12.3).
9. **Quantisation chosen on test accuracy**, a decision made on the test
   set. Fixed: no quantisation; the float32 model is about 200 KB (12.5).
10. **Stretch batches had no test sessions** for the new signs. Fixed
    (11.4).
11. **Sensitivity "low" could push a threshold above 1.0**, so that sign
    could never fire. Fixed: cap at 0.99 (13.3).
12. **Stabiliser timings had two possible homes** (`model_info.json` or a
    Dart constant), so `stabiliser_sim.py` and Dart could drift. Fixed:
    one `stabiliser` block in `model_info.json` (4.5, 13.3).
13. **D14 changed by the user**: ship the model retrained on all sessions.
    The replay test is a Python-against-Dart parity check and stays valid;
    honest live numbers come from the acceptance test and the continuous
    recordings (6, 12.5, 13.6, 14.9).
14. **The nose was recorded and sent but never used.** Fixed: stated as
    raw data for a planned feature version 2 comparison (4.4, 12.2).

Would have caused build, test or runtime trouble:

15. **The replay integration test had no way to get its data**: declaring
    the test sessions as assets would ship them in the release APK. Fixed:
    `tools/push-fixtures.ps1` with `adb push` (5, 13.6).
16. **`adb pull` of `Android/data` on Android 17 was assumed.** Fixed:
    proven in the spike with the sample clips, `run-as` fallback (9.6,
    10.3, 19).
17. **Package timing by phase contradicted the order of work**: onboarding
    (step 3) needs `permission_handler`, scheduled for "Phase 4" (step 5);
    the step 3 bootstrap opened sqflite, scheduled for step 4. Fixed:
    packages listed by step (7, 8).
18. **Database opened before `runApp`**: an open or migration failure would
    crash on the splash screen with no message. Fixed: opened on first use,
    error states, the rest of the app keeps working (14.1, 14.8).
19. **Layer rule broken by the target layout**: the TFLite implementation
    and `RecognitionSession` (which depends on a `Widget` preview and the
    camera plugin's `CameraLensDirection`) sat in `domain/`. Fixed: shared
    `features/recognition/` with a pure-Dart domain, `CameraFacing` enum
    (5, 13.1).
20. **Model file checks did not include the input shape**, and F and T
    were treated as constants. Fixed: read from `model_info.json`, checked
    at runtime (4.2, 4.5, CLAUDE.md section 6).
21. **Clip writing was unspecified**: discarding the last clip and a
    half-written line after a crash. Fixed (4.3).

Product:

22. **Idle auto-pause after 60 s** would force a Deaf user to walk back to
    the propped phone mid-conversation. Fixed: low-rate idle after 2
    minutes with automatic wake, full stop after 10 (13.3).
23. **Front-camera mode faces the signer**, so "readable by the hearing
    person across a counter" was wrong there, and a vibration is not felt
    by a signer 1 m from a propped phone. Fixed: roles stated, visual
    highlight as the signer's confirmation (13.4, 14.4).
24. **No way to keep no record** of what a Deaf user said. Fixed:
    `save_history` setting (14.4, 14.8, 14.9).
25. **Recording each clip by hand** needs a second person and doubles the
    session time; 15 clips of one sign in a row also make them uniform.
    Fixed: automatic loop with shuffled blocks (11.1, 11.3).

Contradictions and stale text:

26. 14.5 wired `SignCatalogue` into `AppScope` while 14.2 imports it
    directly: 14.5 fixed.
27. D2 and 9.3 marked the TODO cleanup and explicit `minSdk = 24` as done;
    `build.gradle.kts` still has both open: marked open, added to Gate 0.
28. Disk space given as 6 to 6.6 GB; the laptop has 12 GB free (9.6, 19,
    CLAUDE.md).
29. Gate 5's search for "50" would match unrelated code: string literals
    only, plus the existing widget test (14.12).
30. Decision table out of order (D13 after D15): sorted; D16 added for the
    classifier runtime.

CLAUDE.md fixes in the same pass: plan version, the test list
(`app_info_test.dart`), the two lint rules missing from the list
(`sort_child_properties_last`, `use_key_in_widget_constructors`), asserts
only for compile-time sizes (F and T are runtime values from
`model_info.json`), disk space, and the shared `recognition/` feature in
the target structure.

## Appendix G: Fourth critical pass (v3.5)

Done on 6 Dec 2026 over the whole plan after the v3.4 edits, and over
CLAUDE.md. Many of these came from v3.4's own changes, which is why the
whole text was read again rather than only the changed parts.

Would have produced wrong or inflated results:

1. **Stabiliser tuned and tested on the same recordings.** 13.3 tuned on
   the continuous recordings and 12.4 measured the event targets on them.
   Fixed: 3 recordings per signer, `c01` for tuning (`continuous_dev`),
   `c02` and `c03` for the targets (`continuous_test`) (4.3, 11.5, 12.4,
   13.3, 13.6).
2. **Early stopping on the scored fold.** 12.2 stopped training on the
   "validation fold", which in grouped CV is the session being scored, so
   every out-of-fold number would be optimistic; and 12.5 asked the
   development model for an early-stopping epoch with no session left to
   find it. Fixed: early stopping on a session inside each fold, fixed
   `epochs` for the final models (12.2, 12.5, 4.5).
3. **Thresholds had no selection rule.** Fixed: lowest value with 95
   percent out-of-fold precision, capped at 0.95 (12.3).
4. **No rule after a failed test.** Re-testing a changed model on the same
   test sessions would quietly turn them into development data. Fixed: the
   test set is used once; a changed model gets new test sessions (12.3).
5. **Training on windows the app never classifies.** "None" clips with
   nobody in view have no shoulders, so their features are undefined and
   the live app never classifies such windows. Fixed: one `canClassify`
   rule shared by live, training and evaluation; those clips dropped (4.2,
   11.3, 12.1).
6. **Ticks on a wall-clock timer.** 13.2 classified "every 0.2 s", which
   with a timer places ticks differently on each run: the Dart event list
   could never equal the Python simulation, and replay could not run faster
   than real time, so replaying hours of test sessions on the phone was
   impractical. Fixed: ticks on frame time, fast replay (4.2, 13.2, 13.6).
7. **Windows mixing cameras or frame rates** after a camera switch or a
   wake from idle (3 frames per second). Fixed: window resets (4.2, 13.3).
8. **Uniform scale augmentation did nothing**: every feature is divided by
   palm size or shoulder width, so it cancels. Fixed: unequal x and y
   scaling instead (12.2).
9. **Delegate and resolution were not part of the detector contract**,
   although CPU against GPU and low against medium were measured and give
   different landmarks. Fixed: fixed at Gate 1, stored in clips and
   `model_info.json`, and the live screen sends the model's settings to
   Kotlin (4.1, 4.3, 4.5, 10.3).
10. **A swapped-in sign would have one development session per signer**,
    because the swap happens after session 3 and sessions 5 and 6 are test.
    Fixed: make-up mode for sessions 1 to 3 (11.1, 11.6).
11. **Swap list included Good**, which in ASL is nearly the same sign as
    Thank you, and Eat, Drink and Home, which sit in the chin cluster that
    already causes the risk pairs. Fixed (section 3).
12. **Help's touching hands** are a known MediaPipe weakness that nothing
    tested. Fixed: spike check and a swap rule (3, 10.3, 19).
13. **Segmentation undefined when the hand enters the frame already
    moving** (the rest pose is below the frame). Fixed (12.1).
14. **"Mean top-1 accuracy" was ambiguous** (per window, per clip, or per
    class). Fixed: mean of per-sign rates, one centred window per clip
    (12.4).
15. **Cross-signer check had no data rule.** Fixed: development sessions of
    one signer against test sessions of the other, once (12.3).
16. **Capture in a debug build** can run slower than the release app,
    giving training data a different frame rate. Fixed: measured in the
    spike, profile-build fallback with a `--dart-define` flag (10.3, 11.1).

Would have caused build, runtime or product trouble:

17. **Continuous recordings had no capture mode** (the loop only records
    4 s clips) and could be recorded before the sign list was final.
    Fixed (11.1, 11.5).
18. **Onboarding never asked for the dominant hand**, so a left-handed
    user would get poor results without knowing why. Fixed (14.3).
19. **Onboarding could trap a user who refuses the camera.** Fixed: "Not
    now", flag set either way (14.3).
20. **Two sources of truth for speech** (live mute toggle and `auto_speak`).
    Fixed: the toggle is the setting (14.4).
21. **Silent speech with the media volume at 0.** Fixed: hint on the live
    screen (14.4, section 5).
22. **Screen kept on while paused.** Fixed (13.3, 13.4).
23. **`.task` models may fail to open from a compressed APK asset.**
    Fixed: release-build check and the `noCompress` rule (10.3 step 5).
24. **`dart format` on a missing `integration_test/` folder** would fail
    `tools/check.ps1` until step 5. Fixed (16.1).
25. **Spike sample clips could leak into training** with different
    detector settings. Fixed: `x` session ids, never trained on (4.3).
26. **The wrist's shape values are always zero**, which needs a
    standard-deviation floor in the `Normalization` layer. Fixed: stated and
    checked at export (4.4).

Contradictions and stale text:

27. 4.6 still defined `processingMs` from "the camera timestamp", which
    v3.4 itself showed does not exist; and said it was for the dashboard.
28. 8 said recording needs two people; 11.1 lets one person record alone.
29. 11.3 said sign-clip rest edges add "none" windows; 12.1 says they do
    not.
30. 14.9 said `last_processing_ms` is for the dashboard; 14.10 puts it in
    About.
31. 9.1, 9.2, 9.4 and Gate 0 still said the icon, the UI refresh and the
    deletions were not committed; all were committed and pushed on 6 Dec
    2026. `git show HEAD:...` would no longer find the deleted script; the
    first commit `b2ea5d4` does.
32. 11.7 said "nothing goes to cloud storage" while the repository,
    including the committed data, is pushed to the private GitHub
    repository. The user clarified (6 Dec 2026) that the no-cloud rule
    means nothing goes to Anthropic-hosted storage (claude.ai Artifacts,
    Claude Docs); GitHub is fine. 11.7, 16.2, 16.3 and CLAUDE.md updated.
33. 16.4 (now 16.5) still listed quantisation, which v3.4 removed.
34. 10.2 still said "every k-th frame", against the 1.5 x F rule.
35. `ml/data/raw/incoming/` was not in the planned `.gitignore` (9.4).
36. Section 5 pointed `main.dart` at 14.2 instead of 14.1.
37. 18 dropped the cross-signer check for one signer but left Gate 4 and
    the acceptance test asking for "each team member".

CLAUDE.md fixes in the same pass: plan version, the git state (pushed,
private remote), the `git show` commit for the deleted script, the
detector-settings rule (delegate and resolution), and the early-stopping
rule.

## Appendix H: Review log of the visual redesign plan (v3.7, 14.13)

The plan for 14.13 was read and corrected in ten passes on 12 Dec 2026
before any code was written. Each pass had one focus; every finding was
fixed in 14.13 in the same pass.

1. **Facts against the code.** The Task 2.5 marker was moved to the date
   line by mistake (it belongs to "ASL to speech"); the hand's default
   colours kept an old teal set although Home is its only caller; the
   greeting assumed a display-name field that Settings does not have (none
   is added); the sign-of-the-day handshape line was silently dropped
   (kept now); `TranslationTile` already uses `SignMonogram` (tint goes
   there, not into a new box).
2. **Contrast, computed.** Every pair in the token tables measured with
   the WCAG formula. Missing tokens found and added: the sample pill, the
   snack bar in dark (`inverseSurface`), the phrase bar highlight that
   replaced teal (#2A1A5E, 14.9:1, keeps the 7:1 rule).
3. **Full re-read for contradictions.** `labelLarge` had two weights;
   step 6 still said "tint box"; the theme toggle's behaviour under
   System was undefined; the contrast test left out camera chrome and the
   phrase bar.
4. **Feasibility.** The Plus Jakarta Sans TTFs and OFL text were fetched
   from the foundry's repository by URL to prove they exist; the commit is
   to be pinned. Flutter cannot read the woff2 files of the preview.
   `AppSpacing.section` has one other user (the sign page), noted.
5. **User decisions (Q1 to Q3).** Assignment 2 no longer binds the
   design, so the Task markers go; the icon waits for a follow-up; the
   signer stage is repacked (step 7b). The rendered frames were checked to
   be on disk (958 MB), so only `pack.py` runs, no render.
6. **Independent review** by a separate agent that read the plan and the
   code without the author's notes. Twelve findings, all fixed: light
   status bar icons on the three camera screens (`AnnotatedRegion`); the
   hand panel would have drawn the hand about 30 percent smaller (now
   6/5 with measured hand sizes never below today's); the corner 3:1 claim
   was measured on the unblended colour (now decorative, measured blended,
   darker dark corner); the hand had no `lerp` and would blend against the
   wrong panel during the theme animation; outline was 1.2:1 and would
   fail on switches and segmented buttons (3:1 outline, pale
   outlineVariant for cards, every `ColorScheme` role set); semantics
   labels that had to stay were missing from the keep list; the fallback
   tint never showed and used `String.hashCode`; a debug text failed in
   dark; `AppTextStyles` carried const light colours; small contradictions
   (white title, unused `OverflowBar`, monogram radius, a caption
   ratio); unequal tile heights and cramped tiles at 2.0 text scale
   (`IntrinsicHeight`, stacking above 1.3); `MaterialApp` rebuilt on every
   slider tick and `ThemeMode` leaking into the store (now a plain
   `Appearance` enum with its own listenable); the dark hand's bands were
   fainter than today's (deeper violet #3B2585).
7. **Re-read after the review fixes.** Leftover wording ("theme mode" in
   the store test, CLAUDE.md section 3 missing from the docs step, card
   borders not tied to `outlineVariant`) fixed.
8. **Step order.** Each step only needs earlier steps: tokens and the
   hand colour class (2) before themes (3) and the hand (4); the setting
   (5) before Home's toggle (6) and the both-theme tests (8); the stage
   colour, `pack.py` and the clips change in one commit (7b).
9. **Feature parity.** Every Home element of today mapped to its new
   place: app bar and help, eyebrow, heading, paragraph, hand and its
   label, sample pill, start button, the three facts (sign count tile,
   offline badge, privacy note), sign of the day with picture and
   handshape, all eight signs, recent translations with all states, the
   privacy note; no other screen loses anything; the tests' fixed texts
   all survive.
10. **Process.** Branches from the current `develop` after the other
    session merged its hand and clip fixes; one commit per step; checks,
    then Chrome, then the phone, never uninstalling; `design/` ignored;
    `develop` only after every check passes, `main` only when the user
    says so.
