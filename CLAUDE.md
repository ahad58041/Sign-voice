# SignVoice: Mobile Application Development semester project

This file is the long-term memory for this workspace. Read it fully before doing
any work here, and update it at the end of every session that changes the
project (new screens, new decisions, new assignment). Keep it accurate. If
something here turns out to be wrong, fix it here rather than working around it.

## 1. Who and what

- Course: Mobile Application Development (CSC303), BCS-5, COMSATS University
  Islamabad, Wah Campus, Department of Computer Science.
- Team (always put both names on deliverables, one shared submission):
  - Abdul Mateen, FA24-BCS-064
  - Abdul Ahad, FA24-BCS-115
- Project: **SignVoice: A Real-Time Sign Language to Speech Translator**.
  The phone camera watches a person signing, hand and pose landmarks are
  extracted on the device, a classifier recognises one of 50 everyday signs,
  and the phrase is shown on screen and spoken aloud with text-to-speech.
  It works fully offline.
- Target users: Deaf and hard-of-hearing people (primary), their families,
  service staff (pharmacists, receptionists, shopkeepers, teachers), and
  students learning sign language.
- Source of truth for scope: `SignVoice Project Proposal.pdf` (Assignment 1,
  submitted 21 September 2026). Read it with `pdftotext -layout` (see section 9).

### Important: Flutter, not Kotlin

The proposal says native Android with Kotlin and Jetpack. The course
assignments require Flutter, so **the app is built in Flutter (Dart)**. Map the
proposal's stack to Flutter equivalents when those features are built:

| Proposal (Kotlin)      | Flutter direction (not yet chosen or added)        |
|------------------------|----------------------------------------------------|
| CameraX                | `camera` plugin                                    |
| MediaPipe + TFLite     | MediaPipe hand/pose landmarker through a plugin or platform channel, plus `tflite_flutter` for the classifier |
| Room (SQLite)          | `sqflite` or `drift`                               |
| Android TTS API        | `flutter_tts`                                      |
| Firebase (future only) | `firebase_core` / `firebase_auth` (optional, later)|

Do not add any of these packages until the assignment or milestone that needs
them. Each one is a decision to confirm with the user first.

## 2. Workspace layout

```
mobile project/
  CLAUDE.md                          <- this file
  Assignment 02-BCS-5-MAD.pdf        <- assignment brief (given by teacher)
  SignVoice Project Proposal.pdf/.docx  <- Assignment 1 (proposal)
  app-project-briefs.html            <- original list of project ideas
  signvoice/                         <- the Flutter app (see section 4)
  assignments/
    assignment-02/
      build-report.js                <- generates report.html and the PDF
      report.html                    <- generated, do not hand-edit
      screenshots/                   <- PNGs used in the report
      Assignment-02-SignVoice-Abdul-Mateen-Abdul-Ahad.pdf  <- submission
  tools/
    screenshots/shoot.js             <- headless Chrome screenshot tool
    screenshots/package.json         <- needs `npm install` once (puppeteer-core, pdf-lib)
```

Put every future assignment in `assignments/assignment-NN/` with the same
pattern: a build script, generated HTML, screenshots, and the final A4 PDF.

## 3. Assignment log

### Assignment 1: Project proposal (done, 21 Sep 2026)
Proposal document only. No code.

### Assignment 2: Material Design UI + ThemeData and TextStyle (done, 13 Oct 2026)
Brief: `Assignment 02-BCS-5-MAD.pdf` (CLO-3, 10 marks, deadline 13 Oct 2026).

- Task 1 (5 marks): professional Material Design dashboard for the project
  using Scaffold, AppBar (title or user name plus icon), Container featured
  sections, Image widgets, Column for information, Row for stats, features or
  services, Material icons, custom colours, icons, images, text, text styles,
  padding, margins and alignment. Screenshot after each major step.
- Task 2 (5 marks): ThemeData sets primary colour and scaffold background
  colour (1); global AppBarTheme with background colour and white title (1);
  heading TextStyle size 24, bold, suitable colour (1); paragraph TextStyle
  size 16 with a suitable colour (1); use `Theme.of(context).textTheme` for at
  least one widget (1). Output must show an AppBar, heading, paragraph and a
  button.
- Deliverable: one PDF with step-by-step explanation, code snippets, widget
  explanations, a screenshot of each stage and the final output.

Where each requirement lives in code:

| Requirement | File |
|---|---|
| Scaffold, AppBar with title, subtitle, logo icon, avatar | `signvoice/lib/features/home/presentation/home_screen.dart` |
| ThemeData primaryColor + scaffoldBackgroundColor (Task 2.1) | `signvoice/lib/core/theme/app_theme.dart` |
| AppBarTheme, white title (Task 2.2) | `signvoice/lib/core/theme/app_theme.dart` |
| Heading 24 bold (Task 2.3), paragraph 16 (Task 2.4) | `signvoice/lib/core/theme/app_text_styles.dart`, used in `greeting_section.dart` |
| `Theme.of(context).textTheme` (Task 2.5) | `greeting_section.dart` (date line), and every card widget |
| Button | `live_translation_card.dart` (FilledButton "Start translating") |
| Featured Container with Image | `live_translation_card.dart`, `learning_progress_card.dart`, `sign_category_card.dart` |
| Row of stats / services | `stats_row.dart`, `quick_actions_row.dart` |
| Column of information | `greeting_section.dart`, `recent_translations_list.dart` |

Development steps used in the report (keep this order if the report is rebuilt):
1. Theme + Scaffold + AppBar
2. Greeting section (heading, paragraph, themed date line)
3. Featured "Live translation" container with image and button
4. Stats row and quick actions row
5. Keep learning card, sign library image cards, recent translations list
6. Bottom NavigationBar shell with placeholder tabs (final output)

The report notes that the screenshots come from the Flutter web build in a
phone-sized viewport (412 x 915 dp, device pixel ratio 2.625), because no
Android emulator is set up on this machine.

## 4. The Flutter app (`signvoice/`)

- Flutter 3.47.0 stable, Dart 3.13.0, Material 3 (`useMaterial3: true`).
- Package name `signvoice`, org `com.signvoice`, version `0.1.0+1`.
- Platforms created: android, ios, web. Web exists only for previews and
  screenshots. The product target is Android first.
- No third-party packages yet. Only `flutter`, `flutter_test`, `flutter_lints`.

### Folder structure (feature-first)

```
lib/
  main.dart                     runApp(SignVoiceApp)
  app.dart                      MaterialApp, theme, home: AppShell
  core/
    constants/app_assets.dart   asset paths (never hardcode paths in widgets)
    constants/app_spacing.dart  AppSpacing (4 dp grid) and AppRadius tokens
    theme/app_colors.dart       colour tokens
    theme/app_text_styles.dart  custom heading (24 bold) and paragraph (16)
    theme/app_theme.dart        ThemeData: colour scheme, AppBar, text theme,
                                buttons, cards, navigation bar
  features/
    shell/presentation/
      app_shell.dart            NavigationBar + IndexedStack of tabs
      placeholder_screen.dart   empty state for tabs not built yet
    home/
      data/home_content.dart    models + static placeholder content
      presentation/
        home_screen.dart        dashboard Scaffold, composes the widgets below
        widgets/
          greeting_section.dart
          live_translation_card.dart
          stats_row.dart
          section_header.dart
          quick_actions_row.dart
          learning_progress_card.dart
          sign_category_card.dart
          recent_translations_list.dart
assets/
  fonts/Figtree-*.ttf (400-800) + OFL.txt
  images/*.jpg (+ CREDITS.md)
test/widget_test.dart           smoke test: app builds and shows "SignVoice"
```

New features go in `lib/features/<feature>/` with `data/` and `presentation/`
(and `domain/` only if real business logic appears). Shared widgets that more
than one feature uses move to `lib/core/widgets/`.

### Current behaviour
- Home tab is the full dashboard. Library, History and Settings tabs show a
  placeholder empty state.
- Every action button shows a floating SnackBar "<feature> arrives in the
  next milestone." through `HomeScreen._showComingSoon`. Replace these with
  real navigation as screens are built.
- All numbers on the dashboard (50 signs, 126 phrases, 0.8 s, 8 of 12
  practised, recent phrases) are **placeholders** in `home_content.dart`.
  They must come from real data once the database and recogniser exist.

## 5. Coding rules

- Keep logic simple and readable. This is a student project that should look
  and feel like a shipped product, but never add architecture before it is
  needed (no state management package, no DI, no routing package until a
  milestone needs one; then ask first).
- One public widget per file, small private helper widgets in the same file.
- `const` constructors everywhere possible; `super.key` on public widgets.
- Colours only from `AppColors` or `Theme.of(context).colorScheme`; spacing
  from `AppSpacing`; radii from `AppRadius`; text styles from
  `Theme.of(context).textTheme` or `AppTextStyles`. No raw hex in feature
  widgets except inside `app_colors.dart` (a few overlay alphas in the hero
  card are the only exception).
- Use `SizedBox` for gaps, not empty Containers.
- Every `Image` gets a `semanticLabel`; icon-only buttons get a `tooltip`.
  Touch targets at least 48 x 48 dp.
- Lints: `flutter_lints` plus the rules in `analysis_options.yaml` (single
  quotes, trailing commas, const, final locals). `flutter analyze` must report
  no issues and `dart format lib test` must be clean before finishing.
- Comments: short doc comment on each widget class saying what it is for.
  Mark assignment-specific requirements with a short comment (for example
  `// Task 2.3: ...`) so the report and the code stay easy to match.

## 6. Design system

Direction: calm, trustworthy, accessible. Clean Material 3 with soft depth.
Derived from the ui-ux-pro-max skill ("Soft UI Evolution" style, calm cyan
with a health green accent, Figtree typeface) and adjusted by hand.

**Never**: purple or pink gradients, neon colours, glassmorphism, emoji as
icons or decoration, heavy motion, generic "AI" visuals. The user explicitly
does not want anything that looks vibe-coded or silly.

### Colours (`app_colors.dart`)
| Token | Hex | Use |
|---|---|---|
| primary | #0E7490 | AppBar, icons, links, accents |
| primaryDark | #0B4F61 | avatar, selected nav label and icon |
| primaryContainer | #DDF1F5 | icon tiles, nav indicator |
| ink | #082F3A | hero card background |
| success / successContainer | #059669 / #D9F2E8 | progress, "offline ready" |
| live | #DC2626 | errors, future live-recording indicator |
| background | #F3F6F7 | scaffold |
| surface | #FFFFFF | cards |
| outline | #DCE4E7 | card borders, dividers |
| textPrimary | #0B1F26 | headings |
| textSecondary | #4A5E66 | body text |
| textMuted | #6B7C83 | captions, labels |
| onDark / onDarkMuted | #FFFFFF / #B9D3DA | text on ink and primary |

### Typography
Figtree (bundled TTFs, weights 400, 500, 600, 700, 800; never load fonts from
the network because the app must work offline). Scale: headline 24/700,
titleLarge 20/700, titleMedium 17/700, titleSmall 15/600, bodyLarge 16,
bodyMedium 14, bodySmall 13, labels 12 to 14 / 600.

### Shape and spacing
Cards: white, 1 px outline border, radius 20, no elevation. Hero card: ink,
radius 24, soft shadow. Buttons: height 52, radius 14. Spacing on a 4 dp grid,
screen padding 20, section gap 24.

### Icons and images
Material Icons, rounded or outlined style, one style per level. Photos are
free Unsplash images, listed in `signvoice/assets/images/CREDITS.md`. Add new
photos there with their source URL.

### Not done yet (design debt)
- Dark theme (planned; tokens are centralised so it can be added in
  `app_theme.dart`).
- Custom app launcher icon and splash screen.

## 7. Roadmap (from the proposal, in order)

1. Splash and onboarding with camera permission request.
2. Live translation screen: camera preview, recognised phrase bar, speaker
   button, recording indicator.
3. Recognition pipeline: landmarks + TFLite classifier, 50 signs.
4. Text-to-speech output.
5. Sign library: searchable grid of the 50 signs with category filter.
6. Translation history stored locally, with replay and clear.
7. Settings: TTS voice and rate, camera preference, about/help.
8. Testing, polish, dark theme, final build and presentation.

Only build what the current assignment asks for, unless the user says
otherwise. Keep the dashboard consistent with new screens.

## 8. Commands

Run from `signvoice/`:

```
flutter pub get
flutter analyze
dart format lib test
flutter test
flutter run -d chrome                                   # quick preview
flutter build web --release --no-web-resources-cdn       # for screenshots
```

`--no-web-resources-cdn` is required: this network intercepts TLS for some
hosts, so CanvasKit from the Google CDN may fail to load.

Screenshots (from the workspace root, after a web build):

```
cd tools/screenshots && npm install      # once
node shoot.js "<abs path>/signvoice/build/web" "<out prefix>" "name:height:scroll[:clickX:clickY]"
```

The viewport is 412 dp wide at DPR 2.625 (Pixel 7 size). Height 915 gives a
phone screen. A taller height (for example 1730) captures the whole dashboard
in one image. Mouse-wheel scrolling in Flutter web is unreliable, so use a
tall viewport instead of scrolling. Clicks are in CSS pixels, for example
`library:915:0:154:879` taps the Library tab.

Report PDF (from `assignments/assignment-02/`):

```
node build-report.js
```

It reads the real source files, so code snippets always match the code. It
writes `report.html`, prints it to A4 through headless Chrome, then adds the
page footer with `pdf-lib` (the cover page gets no footer). Snippets are cut by
text markers (`cut(file, startText, endText)`). If a marker line changes in
the code, the script throws an error that names the marker. Figure numbers
are assigned in order of appearance. If you add or move a figure, update the
"Figure N" references in the text.

To review a PDF visually (the Read tool cannot render PDFs here), render pages
to PNG with PyMuPDF, which is installed for `py -3`:
`pymupdf.open(pdf)[i].get_pixmap(dpi=60).save(png)`. Placing several pages
on one contact sheet image saves review time.

The Step 5 screenshot was taken with `home: const HomeScreen()` set in
`app.dart` for one build, so it shows the dashboard before the navigation bar
existed. `app.dart` was restored to `AppShell` afterwards.

## 9. Environment notes (Windows 11)

- Shells: PowerShell and Git Bash. Python is `py -3` (not `python`).
- Node 24 is installed. Chrome is at
  `C:/Program Files/Google/Chrome/Application/chrome.exe`.
- No Android emulator or AVD is configured. The Android SDK has not been
  checked. Run `flutter doctor` before the first Android build.
- `pdftotext` works (Git Bash mingw64). `pdftoppm` is missing, so the Read
  tool cannot render PDF pages. Use `pdftotext -layout file.pdf -` instead.
- Some HTTPS hosts fail with SEC_E_UNTRUSTED_ROOT in curl (Unsplash, some
  CDNs) and sometimes work after a retry. jsdelivr and npm work.
- No git repository yet. Do not commit unless the user asks.

## 10. User preferences (also in the global CLAUDE.md)

- No emojis or hashtags anywhere (code, comments, docs, UI, replies).
- No AI or Claude attribution in commits, PRs or documents.
- Everything stays local. No cloud publishing, no Artifacts, no Google Docs.
  Deliverables are local files; documents to read or print are A4 PDFs.
- The user writes casually and wants work done directly. Keep explanations
  short and practical.
