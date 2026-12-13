# SignVoice: Mobile Application Development semester project

This file is the long-term memory for this workspace. Read it fully before doing
any work here, and update it at the end of every session that changes the
project (new screens, packages, decisions, environment). Keep it accurate. If
something here turns out to be wrong, fix it here rather than working around it.

The roadmap and every technical detail live in `implementation.md` (plan v3.5).
This file holds the rules and the current state; the plan holds the how.
If the two disagree, stop and ask which one is right, then fix the wrong one.

## 1. Who and what

- Course: Mobile Application Development (CSC303), BCS-5, COMSATS University
  Islamabad, Wah Campus, Department of Computer Science.
- Team (always put both names on deliverables, one shared submission):
  - Abdul Mateen, FA24-BCS-064
  - Abdul Ahad, FA24-BCS-115
- Project: **SignVoice: A Real-Time Sign Language to Speech Translator**.
  The phone camera watches a person signing, hand and body landmarks are
  extracted on the device by MediaPipe, a small sequence classifier recognises
  the sign, and the phrase is shown on screen, spoken aloud and confirmed with
  a vibration. Fully offline.
- Users: Deaf and hard-of-hearing people (primary), their families, service
  staff (pharmacists, receptionists, shopkeepers, teachers), sign language
  learners.
- Original scope source: `SignVoice Project Proposal.pdf` (Assignment 1).
  The current scope is the plan in `implementation.md`, which narrows it.

### Scope decisions (final unless the user changes them)

- Sign language: **ASL**. Limitation stated in the report: most Deaf users in
  Pakistan sign PSL; the pipeline can be retrained on PSL.
- Vocabulary: **8 core signs plus a "none" class**, stretch to 15 only while
  accuracy holds. Candidates: Hello, Thank you, Please, Sorry, Yes, No, Help,
  Water (plan section 3). Final list fixed at Gate 2.
- Isolated signs only, one-way (sign to speech). No continuous sentences, no
  speech-to-text reply.
- **No login, no accounts, no server, no INTERNET permission** in the release
  build. An optional display name lives in `shared_preferences` only.
- Flutter (Dart), not Kotlin as the proposal said; the course requires
  Flutter. A small Kotlin platform channel is allowed for MediaPipe, vibration
  and system intents.

### Work rule for this phase

The user confirmed plan v3.5 and approved the section 7 package list (D6)
on 6 Dec 2026. Development follows the order of plan section 8, starting
with the step 2 spike. Each package is still added only in the step that
needs it, with its version pinned; a package outside section 7 needs a new
approval.

Test order (user rule, plan 16.4): every change the browser can show is
checked first in Chrome at the phone's size, and only then installed and
checked on the phone. Camera, MediaPipe, TFLite, TTS voices, vibration,
sqflite, permissions, lifecycle and performance go straight to the phone.

## 2. Workspace layout (current)

```
mobile project/
  CLAUDE.md                          <- this file
  implementation.md                  <- plan v3.5, the roadmap
  .claude/skills/                    <- project agent skills (section 11)
  .claude/SKILLS.md                  <- skill sources, licences, exclusions
  .mcp.json                          <- Dart MCP server (section 11)
  SignVoice Project Proposal.pdf/.docx
  signvoice/                         <- the Flutter app (section 4)
  tools/avatar/, tools/branding/     <- signer clip renderer, logo drawer (section 4, 7)
  report/                           <- lab project report: report.html, report.css,
                                        SignVoice-Report.pdf (built by tools/report/build.py)
  report/screenshots/lab/           <- phone screenshots in the report (13 Dec 2026)
  report/screenshots/ui-pastel/      <- splash and launcher icon shots used by the report
  report/screenshots/signer-angles/  <- hello-all-views.png (report figure)
```

Target layout after the plan is cleared (`ml/`, `tools/check.ps1`, the
report source in `report/`, `assignments/assignment-NN/`, Kotlin channel
files): see
`implementation.md` section 5. Create folders only when the phase that needs
them starts.

Removed on 5 Dec 2026 (deletion committed 6 Dec 2026):
`assignments/` (Assignment 2 report and tooling, never tracked by git),
`tools/screenshots/`, `Assignment 02-BCS-5-MAD.pdf`,
`app-project-briefs.html`. `git show b2ea5d4:tools/screenshots/shoot.js` can
recover the screenshot script if the report tooling needs it. Also removed
in plan 9.7: `signvoice/assets/images/` (stock photos, CREDITS.md), the old
dashboard widgets, `home_content.dart` and `placeholder_screen.dart`.

## 3. Assignment log

- Assignment 1: project proposal (done, 21 Sep 2026).
- Assignment 2: Material Design dashboard + ThemeData and TextStyle (done,
  13 Oct 2026). Graded and over: the user released its rules on
  12 Dec 2026 ("go for better looking"), so the `// Task 2.x` markers were
  removed in the plan 14.13 redesign.
- Lab project submission (report built 13 Dec 2026, submitted to
  Mr. Majid Ayub through a Google Form, one upload per group): report PDF
  with full source code, screenshots of every major screen and of database
  operations, and the database technology named. The instructions ask for
  Firebase or Supabase plus authentication; the user chose to keep the app
  offline (13 Dec 2026), so the report names SQLite (sqflite) and explains
  why there is no login (report "Submission overview"). Names on that
  cover, as the user gave them: Abdul Ahad FA24-BCS-115, Abdul Mateen
  Mustaq Sarwar FA24-BCS-064.
- Future assignments: map their requirements onto the current plan step
  instead of starting separate work (plan section 8). Put deliverables in
  `assignments/assignment-NN/` as an A4 PDF.

## 4. The Flutter app (`signvoice/`)

- Flutter 3.47.0 stable, Dart 3.13.0, Material 3. AGP 9.1, Gradle 9.3,
  Kotlin 2.4.
- Package name `signvoice`, Android applicationId `com.signvoice.signvoice`
  (never change it: that moves the app's data folder and loses clips).
- Platforms: android (product target), ios (out of scope, untouched), web
  (UI previews only; the camera and MediaPipe do not work there).
- minSdk 28 (MediaPipe 1.3.0 requires it), targetSdk 36. The release
  manifest strips the INTERNET, network-state, phone-state and storage
  permissions that MediaPipe and the TFLite GPU library add; the release
  APK asks for CAMERA only at runtime (VIBRATE is an install-time
  permission). The manifest `<queries>` lists `TTS_SERVICE` (plan 14.7).
- Packages (pinned exactly): `tflite_flutter` 0.12.1, `path_provider`
  2.1.6, `shared_preferences` 2.5.6, `flutter_tts` 4.2.5,
  `permission_handler` 12.0.1, `sqflite` 2.4.6 (added 6 Dec 2026, D6;
  permission_handler stays on 12.x because 13.x needs compileSdk 37 and
  only SDK platform 36 is installed; `flutter_tts` 4.2.5 still applies the
  Kotlin Gradle plugin, a warning under AGP 9, recheck before release);
  dev: `flutter_test`, `flutter_lints`, `flutter_launcher_icons`,
  `sqflite_common_ffi` 2.4.7.
  The `camera` package was removed in the spike (Option B, D5): Kotlin owns
  CameraX. Android Gradle: `com.google.mediapipe:tasks-vision:1.3.0`,
  `androidx.camera:camera-core`, `camera-camera2`, `camera-lifecycle`
  1.6.2. MediaPipe models
  (`hand_landmarker.task`, `pose_landmarker_lite.task`, float16, fetched
  6 Dec 2026) live in `android/app/src/main/assets/models/`, stored
  uncompressed (`noCompress += "task"`). Still to add from plan section 7:
  `integration_test` (SDK, step 5).

### Current code (step 4: recognition and the app screens)

```
lib/
  main.dart            portrait lock, font licence, AppServices.create, runApp
  app.dart             AppScope + MaterialApp (light, dark, themeMode from
                       the appearance setting); onboarding until done
  core/app_scope.dart  AppServices (platform factory, settings, history, tts)
                       and the AppScope InheritedWidget (plan 14.2)
  core/constants/      app_spacing (AppSpacing, AppRadius), app_info
  core/theme/          app_colors (all hex), app_theme (light, dark),
                       app_palette (ThemeExtension: hero, hand panel, sample
                       pill, muted text), hand_colors, sign_tints,
                       app_text_styles
  core/widgets/        brand_mark (the logo, painted), camera_scaffold (ink, light
                       status bar), empty_state, section_header, sign_monogram,
                       hand_landmarks_illustration (animated 3D hand, 21
                       points: fist, thumbs up, point, V, ILY, OK; solid
                       palm and finger-thick opaque bands, drawn back to
                       front, so the far side never shows through)
  core/services/       service_factory (+ _io, _stub): the one conditional
                       import (plan 16.4); settings_store (shared_preferences,
                       plan 14.9 keys), tts_service (+ flutter_tts_service),
                       device_channel (+ platform_device_channel), camera_
                       permissions (+ system_camera_permissions)
  features/shell/      app_shell (4 tabs, selectTab, PopScope back to Home)
  features/onboarding/ onboarding_screen (3 pages, signing hand, camera step)
  features/home/       domain/greeting (greeting by hour, long date),
                       home_screen (bento: greeting, hero, two tiles, sign
                       row, recent) + widgets/ (home_greeting, home_header
                       (hero with the hand), sign_of_the_day_card,
                       signs_preview, recent_translations)
  features/library/    domain/ (sign_catalogue: the 8 signs, byId; sign_demo:
                       the ISLR recordings, key frame), data/sign_demo_assets
                       (recordings JSON, clip and still asset names),
                       presentation/ (library_screen, sign_detail_screen,
                       widgets/ sign_list_tile, sign_demo_view (signer with
                       speed and pause), sign_clip_player (plays a WebP clip
                       one frame at a time), sign_demo_thumbnail (still))
  features/practice/   domain/ (practice_round, practice_repository), data/
                       sqlite_practice_repository, presentation/practice_screen
  features/history/    domain/ (translation_record, history_repository with
                       InMemoryHistoryRepository, day_label), data/
                       sqlite_history_repository (schema v1, plan 14.11),
                       presentation/ (history_screen, widgets/translation_tile)
  features/settings/   settings_screen (speech, recognition, history, about
                       with model accuracy from model_info.json; Developer
                       group in debug or SIGNVOICE_CAPTURE), help_screen
  features/recognition/ domain/ (landmark_frame, landmarker_settings,
                       contract_versions, hand_topology,
                       landmark_contract (GridSampler, FeatureExtractor),
                       model_info, model_assets, prediction_stabiliser,
                       recognition_engine), data/ (landmark_source,
                       platform_landmark_source, sign_classifier + Fake,
                       tflite_sign_classifier), presentation/
                       (recognition_session, landmark_overlay)
  features/translate/  presentation/live_translate_screen + widgets/
                       (phrase_bar, recognition_message)
  features/capture/    domain/ (clip_record, spike_stats), presentation/
                       landmark_spike_screen (debug only, plan 10.3)
android/.../kotlin/    MainActivity (registers channels), LandmarkerChannel
                       (MediaPipe on one background thread), DeviceChannel
                       (signvoice/device: vibrate, keepScreenOn,
                       openTtsSettings, mediaVolume); each contract is in the
                       doc comment, same text as the Dart side
assets/models/         signs.tflite, model_info.json, labels.txt (ISLR model,
                       copied from ml/models/islr-2026-12-06/)
assets/branding/icon.png, icon_foreground.png (launcher icon sources, not
                       bundled; drawn by tools/branding/make_icon.py)
assets/fonts/PlusJakartaSans-{Regular,Medium,SemiBold,Bold}.ttf, OFL.txt
assets/signs/          sign_demos.json (ml/tools/make_sign_demos.py); from
                       tools/avatar/: <id>_v00..v11.webp (a clip per view,
                       12 views 30 degrees apart, v00 front), <id>_turn.webp
                       (clearest pose per view, shown while dragging),
                       <id>_still.webp (list picture)
test/helpers/fakes.dart  FakeLandmarkSource, FakeServiceFactory, testServices
test/domain/           catalogue, app_info, landmark_frame, spike_stats,
                       contract parity (fixtures from ml/), recognition_engine,
                       model_assets, day_label, greeting, theme_contrast
                       (every colour pair, both themes)
test/data/             landmarker_channel_codec, settings_store,
                       sqlite_history_repository (sqflite_common_ffi)
test/presentation/     app, accessibility (every tab, light and dark),
                       home_screen (2x text, both themes), recognition_session,
                       live_translate_screen, history_screen
```

Every number on screen comes from `SignCatalogue`, the history repository
or `model_info.json`; nothing is invented. Plan 14.10 lists what each part
of the dashboard became; plan 14.13 the pastel bento redesign.

### The 3D signer (decided 10 Dec 2026)

The signs are shown by a VRM character, "Captain", made by the user for
another project of theirs. Only the one file `captain.vrm` may be read from
that project (user rule): its path is passed to the renderer on the command
line and the model is never copied into this repository. The clips are
rendered offline on the laptop, not on the phone:

```
node tools/avatar/fetch-vendor.mjs     # once: three.js 0.186.1, three-vrm 3.5.5 (MIT)
node tools/avatar/render.mjs "<path>/captain.vrm" --angles 12 --probe   # about 10 min
py -3 -I tools/avatar/pack.py          # clips per view, turn strip, still into assets/signs/
```

`render.js` retargets each ISLR frame onto the VRM normalized humanoid rig
(bone directions only, so the character keeps her proportions), renders at
twice the recording's frame rate, and keeps the hand that is out of the
recording hanging relaxed (`--probe` checks it moves 0 px a frame in every
view). In-between frames follow a Catmull-Rom curve, so the arm's speed has
no corners. Every clip is a closed loop (user, 12 Dec 2026: no visible
stop when a sign repeats): after the recording a Hermite path carries her
back to the first pose at matching speeds, the curve wraps round, the hair
physics is warmed through one unseen loop, and `SignClipPlayer` plays at
an even beat with no holds (`--probe` also reports the speed change across
the loop, which must stay below the sign's own largest). The lights ride with the camera and her eyes stay on a viewer
in front, so every view is lit and looks natural. Drag on the sign page
turns her all the way round: the turn strip shows while dragging, then the
clip of the nearest view plays from the same pose. The clips are opaque
with the stage gradient painted in (half the size of transparent WebP);
`pack.py` BACKDROP must match `AppColors.avatarBackdrop*`. Every view is
576 px: the user chose quality over APK size (11 Dec 2026). 56 MB for all
signs; release APK 188 MB; on the A15 the sign page drags at 60 fps with
about 240 MB in use. Replaced the procedural Dart
mesh avatar (commits 4a63272 to 053014c), which read as a mannequin and
whose resting arm shivered. The user approved publishing the clips.

### Lessons from the phone tests (11 Dec 2026)

- Release builds are shrunk by R8. MediaPipe needs the keep rules in
  `android/app/proguard-rules.pro` (protobuf-lite fields, Flogger class
  names); without them hand tracking fails only in release. Test the camera
  in a release build after any Gradle or dependency change.
- After "Don't allow" twice Android refuses the camera without a dialog;
  `SystemCameraPermissions.request` reports that as permanently denied so
  the screen offers "Open settings".
- `ThemeData.iconTheme` colours every IconButton, filled ones included:
  give filled icon buttons an explicit `foregroundColor`.
- A `Slider` label is also its TalkBack label; the settings sliders have no
  value bubble so the value is read once.
- The test suite runs with reduced motion on (`test/flutter_test_config.dart`)
  so the endless Home hand animation does not stall `pumpAndSettle`; tests
  about motion set their own `MediaQuery`.
- Screen reader checks without TalkBack: `adb shell uiautomator dump`
  exposes Flutter's semantics tree (content-desc, selected, clickable).

### Target structure

Feature-first: `lib/features/<feature>/{data,domain,presentation}/`.
Shared services in `lib/core/services/`, shared widgets in `lib/core/widgets/`,
services reached through one `AppScope` InheritedWidget. Recognition code
(landmark sources, contract, features, classifier, stabiliser, session) is
one shared feature, `lib/features/recognition/`, used by translate,
practice and capture; native plugins and anything returning a `Widget` stay
out of its `domain/`. Full tree in plan section 5.

## 5. Coding rules

- Keep logic simple and readable. Student project that should feel like a
  shipped product. No architecture before it is needed: no state management
  package (ChangeNotifier + ListenableBuilder + AppScope), no DI package, no
  routing package (Navigator + MaterialPageRoute), no code generation.
- One public widget per file, small private helpers in the same file.
- `const` constructors wherever possible; `super.key` on public widgets.
- Colours only from `AppColors` or `Theme.of(context).colorScheme`; spacing
  from `AppSpacing`; radii from `AppRadius`; text styles from
  `Theme.of(context).textTheme` or `AppTextStyles`. No raw hex in feature
  widgets; transparency is applied to tokens with `withValues(alpha: ...)`.
- `SizedBox` for gaps, not empty Containers.
- Every `Image` gets a `semanticLabel`; icon-only buttons get a `tooltip`;
  touch targets at least 48 x 48 dp. No content under the system bars
  (target SDK 36 enforces edge-to-edge): tab screens rely on their `AppBar`
  and the shell's `NavigationBar`; pushed screens use
  `SafeArea(top: false)` (plan 9.3).
- Keep the app compiling for the web (plan 16.4): `dart:io`, `dart:ffi`,
  `tflite_flutter`, `sqflite` and platform channels are imported only in
  `data/` implementations and `core/services/`, chosen in
  `core/services/service_factory.dart`; the web gets in-memory and fake
  implementations.
- Every screen that loads or can fail has loading, empty and error states;
  screens over bundled constant data need only the empty state.
- Text colours must reach 4.5:1 against their background (3:1 for 18 sp
  bold and larger); the accessibility widget tests check every tab.
- Short doc comment on each widget and service class saying what it is for.
- `flutter analyze` must report no issues and `dart format` must be clean
  before finishing.
- The Python (`ml/`) and Dart feature code implement the same written
  contracts (plan section 4). Change the contract text first, bump its
  version, then change both sides together; parity tests must pass.

## 6. Best practices adopted from high-star repositories

Researched 5 Dec 2026. Only repositories with more than 20k GitHub stars
were used as sources of practice; star counts were read from the GitHub API
that day. The star rule applies to borrowing practices only: official
documentation and samples (Flutter docs, MediaPipe docs,
`google-ai-edge/mediapipe-samples`) are still the reference for how an API
works, whatever their star count. These practices do not justify adding
packages on their own.

### Sources that qualified

| Repository | Stars | Why it is relevant |
|---|---|---|
| immich-app/immich (`mobile/`) | 120,891 | Large production Flutter app: layering, lints, local SQLite, platform channels, tests |
| localsend/localsend (`app/`) | 102,324 | Production Flutter app that works offline on the local device; lints and contribution rules |
| flutter/flutter | 181,611 | The framework's own style guide (`docs/contributing/Style-guide-for-Flutter-repo.md`) |
| google-ai-edge/mediapipe | 38,036 | Hand landmarker and the Model Maker gesture recognizer, which trains a classifier on hand landmarks: the same idea as SignVoice |

Checked and rejected because they are under 20k: flutter/samples (19,297),
felangel/bloc (12,495), jonataslaw/getx (11,197), tensorflow/examples
(8,280), rrousselGit/riverpod (7,439), google-ai-edge/mediapipe-samples
(2,912), google/flutter-mediapipe (309), and the popular landmark-classifier
tutorial repos (under 1k). Over 20k but not used: Solido/awesome-flutter
(a link list, no code), ultralytics/ultralytics (image detection, not
landmarks), tensorflow/tensorflow (nothing project-specific beyond what
MediaPipe already covers).

### Architecture (immich)

- Layer rule: `domain/` (models, services, pure logic) has **no dependency
  on presentation, Flutter widgets or platform code**. Data access sits in
  `data/`, UI in `presentation/`. For SignVoice this means `contract.dart`,
  `frame_features.dart`, `prediction_stabiliser.dart` and the catalogue are
  plain Dart and fully testable on the laptop.
- Never hand-edit generated files (icons, any future generated code).
- Database changes: bump the schema version, add a migration step and a
  test for it. The version 1 `CREATE` statements are never edited after a
  team phone has installed them (matches plan 14.11).
- Tests are organised by layer (`test/domain/`, `test/data/`,
  `test/presentation/`), with repository tests run against a real database
  rather than mocks (immich `test/medium/`; for us `sqflite_common_ffi`).
- Platform channels: immich defines each channel's API in one place
  (pigeon). We skip pigeon (code generation) but keep the idea: one Dart
  file and one Kotlin file per channel, with the method names, argument maps
  and result shape written in a doc comment at the top of both.

### Lints (immich and localsend)

Both extend `flutter_lints` with stricter rules. The rules below are in
`analysis_options.yaml` (adopted 5 Dec 2026, plan 9.7):

```
always_use_package_imports      directives_ordering
prefer_single_quotes            sort_pub_dependencies
unawaited_futures               discarded_futures
cancel_subscriptions            close_sinks
avoid_void_async                avoid_print
use_build_context_synchronously use_super_parameters
prefer_final_locals             require_trailing_commas
prefer_const_constructors       prefer_const_declarations
sized_box_for_whitespace        use_colored_box
use_decorated_box               avoid_unnecessary_containers
sort_child_properties_last      use_key_in_widget_constructors
```

`cancel_subscriptions`, `close_sinks` and `unawaited_futures` matter most
here: the camera stream, the landmark stream and the recognition event
stream must all be closed when the live screen leaves, or the camera keeps
running in the background.

Generated files (`lib/**/*.g.dart`) are excluded from analysis, as both
repos do.

### Flutter framework style guide (flutter/flutter)

- No slow synchronous work on the UI thread: MediaPipe runs on a background
  queue in Kotlin, the classifier off the build path, file and database work
  is async.
- Be explicit about `dispose()` and object lifecycle: every controller,
  stream subscription and native resource has one owner that disposes it.
- Avoid secret global state: services come from `AppScope`, not top-level
  singletons.
- Avoid duplicating state: the history count shown on the dashboard is read
  from the repository, not cached in a second place.
- Use asserts for programmer invariants inside pure code that are fixed at
  compile time (feature vector size of 90 for feature version 1, two hand
  slots). Asserts are removed in release builds, so anything that depends
  on files or the device (label count equals model output size, the model
  input shape, the frame rate F and window length T, which come from
  `model_info.json`, its versions, plan 4.2 and 4.5) is a runtime check
  that shows a clear error.
- No magic numbers without a derivation: thresholds, window length and frame
  rate are named constants that point to the plan section or to
  `model_info.json`.
- Error messages must say what to do ("Step back so your shoulders are
  visible"), and the console only gets actionable messages.
- Prefer explicit types; avoid `dynamic` except at the platform-channel
  boundary, where maps are converted to typed objects immediately.

### Landmark classifier (mediapipe Model Maker gesture recognizer)

MediaPipe's own custom gesture training is built exactly like our model, on
hand landmarks instead of pixels. Conventions copied from it:

- A **"none" class is mandatory** and is always label index 0. Training
  fails without it. (Our `labels.txt` line 1 is `none`; plan 4.5.)
- Model Maker drops single images with no hand. SignVoice classifies
  windows, so it follows plan 12.1 instead: rest windows (often with no
  hand in view) are labelled "none", and frames inside a window are never
  dropped (missing hands are zero-filled with a presence flag, plan 4.4).
- Hand detection confidence 0.7, and the **same** landmarker settings for
  capture and live recognition (plan 4.1), stored in every clip and in
  `model_info.json`. The settings include the MediaPipe delegate (CPU or
  GPU) and the camera resolution, and the live screen sends the values from
  `model_info.json` to Kotlin. Different settings would train the model on
  input it never sees live.
- Model Maker's head is small: BatchNorm, ReLU, Dropout (0.05), Dense with
  softmax; learning rate 0.001, learning-rate decay 0.99 per epoch, focal
  loss with gamma 2. SignVoice's model is the Conv1D window model of plan
  12.2, trained with class weights; early stopping inside each CV fold (never
  on the scored session) picks the epoch count, and the final models train
  for that fixed count (plan 12.2), not Model Maker's fixed 10 epochs. Borrow the learning rate, decay and small dropout as starting
  values; try focal loss (gamma 2) only as a comparison against class
  weights, and keep whichever scores better on the validation folds.
- Model Maker keeps one folder per label. SignVoice keeps one JSONL file per
  recording session with the sign id in each clip (plan 4.3); what is copied
  is the other half of the rule: the label order is saved next to the model
  (`labels.txt`) and checked at load time.
- Difference to note in the report: Model Maker recognises static one-frame
  gestures. ASL signs move, so SignVoice classifies a window of frames
  (plan 4.2) and adds body anchor points for location. We adopt the
  conventions, not the tool.

### Contribution rules (localsend)

- Every logic change is covered by tests; UI changes are covered by widget
  and accessibility tests where they change behaviour.
- Code is formatted and documented to the Dart style guide.
- Commit messages are short, plain and describe what changed.

## 7. Design system

Direction (plan 14.13, D18, chosen by the user on 12 Dec 2026): pastel
bento. A warm off-white ground, one ink hero tile, rounded pastel tiles,
black as the primary colour, light and dark themes. The app itself is now
the reference (current screenshots in `report/screenshots/lab/`; the
older screenshot sets were removed on 13 Dec 2026 at the user's request
and stay in git history at commit 254cc11); the HTML
mock-ups in `design/` were deleted on 12 Dec 2026 at the user's request
and the folder stays git-ignored, never pushed. Replaced the teal look of
plan 9.7.

**Never**: green or teal (user), yellow or gold (user), gradients on
surfaces, neon colours, glassmorphism, emoji as icons or decoration, heavy
motion, generic "AI" visuals, stock photos, all-caps eyebrow labels,
invented numbers. The user does not want anything that looks vibe-coded or
silly.

**Copy** (user, 12 Dec 2026): concise. A heading plus a few words; no
paragraphs of description on screens. Errors still say what to do.

### Colours (`app_colors.dart`, the only place with hex values)
Widgets read `Theme.of(context).colorScheme`, the text theme, `AppPalette.of
(context)` (hero, hand panel, sample pill, muted text) or `SignTints`.
Only the camera screens use `AppColors` directly (dark in both themes).

| Role | Light | Dark |
|---|---|---|
| background | #FAF9F6 | #121214 |
| surface (cards, nav bar) | #FFFFFF | #1C1C1F |
| outlineVariant (card borders, dividers) | #ECEAE5 | #2C2C31 |
| outline (control borders, 3:1) | #80808A | #7A7A84 |
| text primary / secondary / muted | #0E0E10 / #45454D / #5E5E66 | #F4F4F5 / #D4D4D8 / #A1A1AA |
| primary / onPrimary | #0E0E10 / #FFFFFF | #F4F4F5 / #121214 |
| hero / on hero / muted | #0E0E10 / #FFFFFF / #B9B9C0 | #F5F3EE / #0E0E10 / #55555C |
| hero panel (behind the hand) | #1C1C1F | #E9E6DF |
| error | #B42318 | #F87171 |

Sign tints (container / text / accent), light then dark: rose #FFDCE6 /
#3D0F1E / #9B2C4E and #34171F / #FFE4EC / #F2A7BF; sky #CDE3FF / #0E2440 /
#1D4E89 and #132338 / #E0EDFF / #9CC4F2; lilac #E7DDFF / #2A1A5E / #5B3FA8
and #221B38 / #EEE8FF / #C3B1F5; peach #FFD9C7 / #3D1708 / #8A3B1C and
#321E16 / #FFE6DA / #F2AE8F. Each sign keeps one tint everywhere
(`sign_tints.dart`). Camera chrome: ink #0E0E10, inkRaised #1C1C1F, text
#FFFFFF / #B9B9C0, accent #9CC4F2, phrase highlight #2A1A5E, live #DC2626.
Signer stage #F6F5F2 to #E4E2DD (must match `BACKDROP` in
`tools/avatar/pack.py`). `test/domain/theme_contrast_test.dart` checks
every pair in both themes.

### Typography
Plus Jakarta Sans (OFL, tokotype/PlusJakartaSans commit 18d1cd2), static
TTFs 400/500/600/700, never loaded from the network. Every style sets
`height` and `letterSpacing`: displaySmall 32/40 700 (-1.1, Home greeting),
headlineMedium 28/36 700 (-0.8), headlineSmall = `AppTextStyles.heading`
24/32 700 (-0.6), titleLarge 20/28 700 (-0.4, app bars), titleMedium 18/24
700 (-0.3, sections, tile values), titleSmall 16/24 600 (-0.1, list titles),
bodyLarge = `AppTextStyles.paragraph` 16/24 400, bodyMedium 14/20 500,
bodySmall 13/20 500, labelLarge 15/20 600 (buttons 700), labelMedium 13/16
600, labelSmall 12/16 600. Sentence case. The live phrase bar is at least
36 sp with contrast at least 7:1.

### Shape and spacing
4/8 grid, screen edge 20, gap between bento tiles 12, section gap 32.
Radii nest: hero 28, tiles and cards 24, sign tiles and the hand panel 20,
list cards 18, buttons 14, the start button and pills fully round. No
elevation; cards have a 1 px outlineVariant border.

### Icons and images
Material Icons, outlined in content and rounded in navigation (filled when
selected); the selected tab is a solid primary pill. No photos. The Home
hero is the animated `CustomPaint` hand (21 MediaPipe landmarks), coloured
through `HandIllustrationColors` (lilac on ink, violet on bone); never
remove it.

Logo (user asked for a new one, 12 Dec 2026): a raised hand whose four
fingers stand like level bars, with two sound arcs beside it (a sign
becoming voice). Lilac hand, sky arcs, ink ground. Drawn by
`tools/branding/make_icon.py` (`py -3 -I tools/branding/make_icon.py`,
then `dart run flutter_launcher_icons` in `signvoice/`); the in-app
`BrandMark` paints the same unit-box geometry on the hero tile (ink in
light, bone with violet and navy in dark). Change both together.

Splash: the launcher icon in its ink circle on the app background
(#FAF9F6 light, #121214 dark, `values[-night]/splash_colors.xml`); the
window behind Flutter uses the same colour (plan 15.2).

### Design debt
Large-text check at scale 2.0 on the phone (plan 9.2).

## 8. Commands

Full check from the project root (analyze, format, tests, web build, and
the `ml/tests` unit tests with stdlib `unittest` (pytest is not installed); about 4 minutes, `-SkipWeb` for a quick run):

```
powershell -ExecutionPolicy Bypass -File tools/check.ps1
```

Run from `signvoice/`:

```
flutter pub get
flutter analyze
dart format lib test
flutter test
flutter build apk --debug                 # first build about 9 min, later much faster
adb install -r build/app/outputs/flutter-apk/app-debug.apk   # keeps app data; avoid `flutter install`, it can uninstall first
flutter run -d <serial>                   # wired debugging with hot reload
flutter run -d chrome --no-web-resources-cdn   # step 1 of every UI check: browser at phone size (plan 16.4)
flutter build web --no-web-resources-cdn  # part of tools/check.ps1: catches imports that break the web build
```

Browser at phone size: in Chrome press F12, then Ctrl+Shift+M, and pick the
custom device "Galaxy A15" (size from section 9; until it is measured,
412 x 915 at DPR 2.625). Also check 360 x 640. Only then build and install
on the phone.

Phone screenshots for reports: `adb exec-out screencap -p > shot.png`.

Report PDF (lab submission, plan 15.5): `py -3 -I tools/report/build.py`
from the project root, about 1 minute. It inserts Appendix A (every file in
`lib/`, the Kotlin channels, pubspec, manifest, Gradle) and Appendix B
(tests) from the real source at the `<!-- SOURCE-APPENDICES -->` line,
prints with Chrome twice and fills the contents and file index page numbers
with pdftotext. Output `report/SignVoice-Report.pdf` (259 pages, 16 MB on
13 Dec 2026; the team chose full syntax colour and full-size screenshots
over a smaller file). Rebuild after any code change so Appendix A matches.
Mirroring the phone on the laptop: `scrcpy` (to be installed, plan 9.6).

## 9. Environment (Windows 11 laptop)

- Shells: PowerShell and Git Bash. Python is `py -3` (not `python`); `uv`
  installed. ML venv: `ml/.venv`, Python 3.12.13, TensorFlow 2.22.0, numpy
  2.5.5, Keras 3.16 (created 6 Dec 2026, pinned in `ml/requirements.txt`;
  run with `ml/.venv/Scripts/python.exe -I`). `pyarrow` 26.0.1 added
  6 Dec 2026 to read the ISLR dataset. The first TensorFlow import takes
  a minute or two.
- Kaggle key at `~/.kaggle/kaggle.json` (Ahad's account; never print it).
  The ISLR dataset (plan 12.0) lives in `ml/data/external/` (git-ignored,
  about 2 GB with caches); `ml/tools/fetch_islr.py` refetches it.
- Node 24, Chrome at `C:/Program Files/Google/Chrome/Application/chrome.exe`.
- Android SDK at `%LOCALAPPDATA%\Android\Sdk` (no Android Studio):
  platform 36, build-tools 36.0.0, platform-tools, cmdline-tools, NDK
  28.2.13676358 (and 27.1). Set with `flutter config --android-sdk`.
- JDK: Flutter uses `C:/Program Files/Java/jdk-21` (`flutter config
  --jdk-dir`). The system `java` on PATH is 1.8; run `sdkmanager` with
  `JAVA_HOME` set to jdk-21 or it fails.
- Two `adb` binaries exist (`C:\platform-tools` and the SDK one). If the
  phone disappears, run `adb kill-server` and use the SDK one.
- `flutter doctor`: no issues (5 Dec 2026).
- Lints: the stricter set in section 6 is active; `flutter analyze` must
  stay at "No issues found".
- **Disk space is tight**: about 8.7 GB free on C: after the ML venv and the
  first MediaPipe build (97 percent used, 6 Dec 2026). Check
  `df -h /c` before large downloads (TensorFlow, Gradle caches).
- Some HTTPS hosts fail with SEC_E_UNTRUSTED_ROOT (TLS interception); a retry
  sometimes works. GitHub API, jsdelivr and npm work. Use
  `--no-web-resources-cdn` for web builds.
- `pdftotext` works; to look at PDF pages render them with PyMuPDF
  (`py -3`), since `pdftoppm` is missing.

### Test phone

Samsung Galaxy A15 (SM-A155F), Android 17 (API 37), wired USB debugging,
adb serial `RF8X80DT01N`. The refreshed debug app (plan 9.7) was installed
on 5 Dec 2026 with `adb install -r`. Chipset and RAM are
still to be recorded (`adb shell getprop ro.soc.model`,
`adb shell cat /proc/meminfo`) at Gate 0.

### Git

Remote `origin` = the team's GitHub repository (`ahad58041/mobile-project`,
owned by Abdul Ahad; it showed as public on 13 Dec 2026). On 6 Dec 2026 everything up to plan v3.4 was
committed to `main` in 29 small commits and pushed; from then on the branch
rule applies (user decision, 6 Dec 2026, plan 16.2):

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

GitHub is allowed; the no-cloud rule in section 10 is about
Anthropic-hosted storage.

### Second laptop

Abdul Mateen's laptop, checked 13 Dec 2026. It cannot build the project
yet; what is missing is listed at the end.

- Windows 11 Pro (build 26300), Core i7-8650U, 8 GB RAM, about 45 GB free
  on C:. The clone is at `C:\Users\USER\mobile-project`, outside OneDrive
  so that syncing does not lock build files.
- Flutter 3.29.0 stable with Dart 3.7.0, in `C:\Users\USER\Downloads\flutter`.
  Too old: `pubspec.yaml` needs Dart 3.13.0 or newer.
- A separate Dart SDK from winget is also on PATH, after Flutter's `dart`.
- Android SDK at `%LOCALAPPDATA%\Android\Sdk`: platform 37.0 only (no 36),
  build-tools 36.0.0, NDK 26.3.11579264, platform-tools, cmdline-tools.
  `flutter doctor` reports the licence status as unknown. `adb` is not on
  PATH; use the one in the SDK's `platform-tools`.
- JDK: Flutter uses the JDK 25 bundled with Android Studio 2026.1.4. The
  `java` on PATH is 17.0.12. No JDK 21.
- Python 3.12.3 and 3.13 (`py -3.12` and `py -3`; plain `python` is 3.12.3).
  No `uv` and no `ml/.venv`.
- Node 24.18, Chrome in the usual place. No `pdftotext`, `scrcpy` or `gh`.
- Test phone: none connected yet, so no model or adb serial to record.
- `signvoice/android/gradle.properties` gives Gradle up to 8 GB of heap,
  which is all the RAM here; watch memory on the first Android build.

`tools/check.ps1` on 13 Dec 2026: failed at its first step (`flutter
analyze`), because Dart 3.7.0 cannot resolve the packages. Nothing after
that step ran.

Missing: Flutter 3.47.0, SDK platform 36, NDK 28.2.13676358, JDK 21,
accepted SDK licences, and `ml/.venv` (the last step of `tools/check.ps1`
fails without it, so it is needed even for app-only work).

## 10. User preferences (also in the global CLAUDE.md)

These bind every Claude session in this repository, on either team
laptop, whether or not that laptop has the global file.

- No emojis or hashtags anywhere (code, comments, docs, UI, replies).
- No AI or Claude attribution in commits, PRs or documents.
- Nothing on Claude's cloud: never publish claude.ai Artifacts, never
  create Claude Docs, never put project work in any Anthropic-hosted
  storage (user clarification, 6 Dec 2026). Every other service is allowed
  (GitHub, Google tools, email) when the task calls for it. Deliverables
  are local files by default; documents to read or print are A4 PDFs.
- The user writes casually and wants work done directly. Keep explanations
  short and practical. Ask before installing anything on the laptop or the
  phone.

## 11. Agent skills and tools

Project skills live in `.claude/skills/` (28 skills, vendored and pinned);
sources, licences and the skills left out are in `.claude/SKILLS.md`.
UI/UX Pro Max is installed globally as a plugin (`ui-ux-pro-max:*`). The
official Dart MCP server is registered in `.mcp.json` as `dart`.

### Which skill for which task

Invoke the matching skill before starting the task. Several can apply.

| Task | Skills |
|---|---|
| New screen, restyle, visual review | `ui-ux-pro-max:ui-ux-pro-max` (search with `--stack flutter`), `frontend-design`, then `flutter-accessibility` |
| Overflow, layout or large-text clipping | `flutter-fix-layout-issues`, `flutter-build-responsive-layout` |
| Camera preview, frame stream, camera lifecycle and permissions | `flutter-media` |
| Kotlin channels (MediaPipe, vibration, intents), native lifecycle | `flutter-platform-integration` |
| Streams, frame back-pressure, isolates, cancellation, disposal | `dart-concurrency` |
| sqflite schema, migrations, shared_preferences, clip files | `flutter-persistence` |
| JSONL clips, `model_info.json`, channel maps to typed objects | `flutter-implement-json-serialization`, `dart-use-pattern-matching` |
| Domain logic (contract, features, stabiliser, repositories) | `test-driven-development`, `dart-add-unit-test` |
| Widget tests | `flutter-add-widget-test`, `flutter-accessibility` (guideline matchers) |
| On-device tests (TFLite parity, replay) | `flutter-add-integration-test`, `flutter-device-testing` |
| Any bug, crash, parity mismatch or failing test | `systematic-debugging`, `dart-fix-runtime-errors` |
| fps, jank, memory, startup, APK size | `flutter-performance` |
| Training, evaluation, export, quantisation (laptop `ml/`) | `ml-engineer` |
| Package version conflicts | `dart-resolve-package-conflicts` |
| Before saying a task or gate is done | `verification-before-completion`, `dart-run-static-analysis` |
| Before each gate, and when review feedback arrives | `requesting-code-review`, `receiving-code-review` |
| Doc comments | `dart-write-documentation` |
| Coverage numbers for the report | `dart-collect-coverage` |
| Previewing widgets while building screens | `flutter-add-widget-preview` |

Superpowers skills refer to each other as `superpowers:<name>`; in this
project that means the project skill `<name>`.

### This project's rules win over skill advice

The skills are general. Where one conflicts with this file or
`implementation.md`, follow this file:

- Git follows the branch rule in section 9 (user, 6 Dec 2026): never
  commit or push to `main`; work on a branch from `develop`, commit at
  checkpoints there, push the branch. No worktrees. Pull requests only when
  the user asks.
- No new packages without the user's approval, and none of: `freezed`,
  `built_value`, `provider`, `get_it`, `riverpod`, `go_router`, `http`,
  `mockito`, `build_runner`, Pigeon, Patrol, Maestro. The architecture skill
  suggests some of these; use its layering ideas only, on the structure in
  section 4 and plan section 5.
- Integration tests run with `flutter test integration_test` on the phone.
  Do not add the Flutter Driver extension or `test_driver/` unless the user
  asks.
- `ml-engineer` is written for cloud serving. Use its evaluation and
  reproducibility advice (session splits, untouched test set, versioned
  artifacts, subgroup results). Ignore serving, Kubernetes, feature stores,
  experiment-tracking services, A/B testing and anything that needs a server
  or uploads data.
- `frontend-design` asks for bold, distinctive choices. In this project the
  brief is the design system in section 7: follow it exactly; change it only
  when the user asks.
- `flutter-device-testing`: never uninstall the app, clear its data or reset
  the phone without asking (that deletes recorded clips, plan 11.2).
- Plans stay in `implementation.md`; do not write plan files elsewhere.
- The Dart MCP server needs the user's approval once (Claude Code prompts on
  start). Its `pub_dev_search` tool queries pub.dev; prefer it over guessing
  package facts.

## 12. Working as a team of two (from 13 Dec 2026)

Two people now work on this repository, each with their own Claude Code:
Abdul Ahad (repository owner, the laptop in section 9) and a collaborator
added on GitHub on 13 Dec 2026 (`Rammsarwar73`). Every rule in this file
applies to both. Section 9 describes Ahad's laptop; the second laptop's
facts go in a new subsection "Second laptop" under section 9 (add it, never
overwrite the first).

Git, on top of the branch rule in section 9:

- Never commit to `main`, never push to `main`, never merge into `main`.
  Only Ahad merges `develop` into `main`, when he decides.
- Start every session with `git fetch origin`, `git checkout develop`,
  `git pull --ff-only origin develop`, then create the work branch from
  that `develop`. Check `git log origin/develop` and `git branch -r` for
  work the other person pushed.
- Never force-push, never rebase or amend a pushed commit, never delete
  or push to the other person's branch.
- Before merging a branch: `git fetch origin`, `git merge origin/develop`
  into the branch, fix conflicts, run the full
  `powershell -ExecutionPolicy Bypass -File tools/check.ps1` (with the web
  build) and the 16.4 browser and phone checks for anything visible. Then
  `git checkout develop`, `git pull --ff-only origin develop`,
  `git merge --no-ff <branch>`, `git push origin develop`. If that push is
  rejected because the other person pushed first, pull again and re-run
  the check before pushing.
- Commit messages are plain and short, written as a person would. No
  `Co-Authored-By` trailer, no "Generated with Claude Code", no mention of
  Claude or AI (Claude Code adds a trailer by default: leave it out).
- No pull requests unless asked, no worktrees.
- Files that conflict easily: `CLAUDE.md`, `implementation.md`,
  `pubspec.yaml`, `pubspec.lock`, `signvoice/assets/models/`. Change them
  in small, separate commits and say so in the hand-over message.

Not in git, so each laptop has its own or none:

- Release signing (`signvoice/android/key.properties` and the `.jks`):
  only on Ahad's laptop. Never commit or upload them. Without them a
  release build falls back to the debug key and cannot be installed over
  the release app already on a phone without uninstalling it first.
- `ml/.venv` (recreate from `ml/requirements.txt`), the ISLR dataset in
  `ml/data/external/` (`ml/tools/fetch_islr.py`, needs that person's own
  Kaggle key), `report/build/`, the avatar renderer's `tools/avatar/vendor/`.
- The VRM model behind the signer (`captain.vrm`) belongs to Ahad's other
  project and is never copied here; the rendered clips are already in
  `signvoice/assets/signs/`, so app work does not need it.

Phones: never uninstall the app, clear its data, delete history rows,
tap "Clear all" or reset a team phone without asking that phone's owner
(it deletes recorded history and clips, plan 11.2). Copy `signvoice.db`
off the phone first when a test could change data:
`adb exec-out run-as com.signvoice.signvoice cat databases/signvoice.db > backup.db`
(debug and profile builds only; `exec-out`, not `shell`, or the bytes are
corrupted).

The report PDF (`report/SignVoice-Report.pdf`) prints the source code, so
rebuild it with `py -3 -I tools/report/build.py` after code changes if it is
going to be submitted again.
