# Changelog

All notable commit-by-commit progressions for this project are documented in this file (most recent first).

> The entries below `[Unreleased]` were inherited from `Common-Template` documentation. This fresh CurioCam repository currently has **no commits** (`git log`: `your current branch 'main' does not have any commits yet`) and **no remote**.

---

## [Unreleased] - 2026-12-24 - On-device AI multi-object detection and full details screen

**Not a commit progression entry.** No commit or push was requested or performed in this step.

- **More than one object per picture, on-device:** replaced the single-guess tap flow with a bundled EfficientDet-Lite0 multi-object detector (`Source-Code/assets/models/catalogue_detector_v1.tflite`, Apache-2.0, `LICENSE.txt`, `MODEL_CARD.md`). Added `flutter_litert ^4.5.0` and `image ^4.13.1`, with new services in `Source-Code/lib/services/recognition/` (`label_map_service.dart`, `preprocess_service.dart`, `object_detector_service.dart`). Deviation from `RECOGNITION_MODEL.md` is recorded in the model card and a top-of-file implementation note.
- **Privacy-preserving detection pipeline:** EXIF-aware, aspect-preserving contain preprocessing into `[1, 320, 320, 3]` uint8 RGB with neutral grey padding; runtime tensor-contract assertion; strict 5-class allow-list (bird, cat, dog, ball, cup) with `person` and all other classes discarded in memory before any UI/state/storage; internal thresholds 0.55 everyday / 0.65 adultSupervise, 0.10 ambiguity margin for competing labels on the same region, max 3 suggestions; no score, box, confidence, or safety verdict shown to children; any failure fails closed to the neutral "I'm not sure yet" card. Nothing is uploaded or saved from the camera frame.
- **Complete multi-object → full-details flow:** "Scan with camera" now offers "Look with AI" on live preview; results appear on a new `DetectedObjectsScreen` ("Things we spotted") listing every suggested object, with Try again, Choose from list, and Ask a grown-up. Tapping any suggestion opens the complete `StoryScreen` (AI-guess hint, bilingual story pages with Back/Next, little fact, expandable grown-up source, "Other things we spotted" chips to switch objects, explicit Save discovery for everyday labels, Ask a grown-up with Parent area handoff for supervised labels).
- **Verification:** `dart format`, `flutter analyze` (No issues found), `flutter test` (17 passed, including real bundled-model tensor contract and decode failure paths), `flutter build apk --release` (with `aapt2 dump badging` and `apksigner verify --print-certs`).
- **APK:** `apk/CurioCam.apk` (85,546,196 bytes, SHA-256 `6E3691ADD7C188C9FFB2F787338A08D96C316BA0E3FD143C9A716CA3855F4645`), `com.example.curiocam` v1.0.0 (1), minSdk 24 / targetSdk 36, contains the `.tflite` asset and `flutter_litert` native libraries for arm64-v8a / armeabi-v7a / x86_64, signed with the Android Debug certificate (installable, not production Play Store keystore-signed).
- **Still pending:** physical-device camera and inference validation (`adb devices` showed no device/emulator), fluent Tamil review, fact-source approval for excluded facts, bundled licensed illustrations, full CurioCam specification implementation, and Git identity/remote for submission.

---

## [Unreleased] - 2026-12-24 - Grown-up exploration flows and verified release APK

**Not a commit progression entry.** No commit or push was requested or performed in this step.

- **"Explore with a grown-up" is now interactive:** tapping the banner opens a bilingual "Explore together" guide sheet with child/grown-up safety and discovery tips and a "Ready to explore" dismissal button (`Source-Code/lib/main.dart`).
- **"Ask a grown-up" now completes a flow:** instead of a snackbar only, it shows a bilingual confirmation dialog with "Not now" / "Open Parent area"; choosing "Open Parent area" returns to the first route and opens the Parent tab (with the small adult gate). `onOpenParent` is threaded through ExploreHome, CameraScanScreen, CatalogueScreen and StoryScreen.
- **Discovery list reachable without the camera:** added a "Browse the discovery list" button on the Explore home screen that opens `CatalogueScreen`, where a child and grown-up can pick a labelled story or use "Scan with camera" with the existing camera permission flow.
- **Verification:** `dart format`, `flutter analyze` (No issues found), `flutter test` (5 passed: grown-up note, together guide, discovery list, Ask a grown-up dialog, EN/Tamil toggle), `flutter build apk --release`, `aapt2 dump badging` and `apksigner verify --print-certs`.
- **APK:** `apk/CurioCam.apk` (50,943,921 bytes, SHA-256 `A3360B4D422DE38E96FD253B659EB6EA7A1A0BE61858A6A3D77BE1AA36D994A3`), `com.example.curiocam` v1.0.0, minSdk 24 / targetSdk 36, includes `android.permission.CAMERA`, signed with the Android Debug certificate (installable, not production Play Store keystore-signed).
- **Still pending:** physical device install/camera-permission test (`adb devices` showed no device/emulator), fluent Tamil review, fact-source approval for excluded facts, bundled licenced assets, full CurioCam specification implementation, and Git identity/remote for submission.

---

## [Unreleased] - 2026-12-21 - CurioCam pre-implementation documentation and audit

**Not a commit progression entry.** No commit was requested, so no commit hash was created and the `setup/AGENTS.md` commit workflow was not invoked.

- **Keylogger Report:** not generated; no `.log` was fabricated and no commit/changelog commit/push was performed.
- **APK:** `apk/CurioCam.apk` was **not created**. `flutter build apk --release` failed with `CommandNotFoundException` because `flutter` is absent from `PATH`. Common Flutter install paths were also absent. No placeholder APK was fabricated.
- **Setup documented in `README.md`:** Flutter/Dart `>= 3.10.0`, JDK 17, Android SDK/API 24+, Chrome, `flutter create .` in `Source-Code/`, `flutter pub get`, model copy/checksum verification, `flutter analyze`, `flutter test`, `flutter run -d chrome --web-port=8080`, and `flutter build apk --release` with copy to `apk/CurioCam.apk`. Exact dependency resolution remains pending `pub get`.
- **Supported labels documented:** six stable IDs — cup `label.object.cup.v1`, ball `label.object.ball.v1`, key `label.object.key.v1` (manual/catalogue only), cat `label.animal.cat.v1`, dog `label.animal.dog.v1`, bird `label.animal.bird.v1` (animals are adult-supervise). EN/Tamil names, categories, supervision, and confidence policy are recorded; non-allow-listed output is `unknown`.
- **Content sources documented:** two original EN/Tamil story pages per label; one source-verified fact selected per label. Sources are Britannica, Lenny, PetMD, AKC, and Cornell Lab. `fact.cup.02.v1` and `fact.ball.02.v1` remain `needsSourceApproval` and excluded. Britannica Kids automated fetches previously returned HTTP 403; claims were checked via indexed results with parent-facing URLs recorded. All Tamil copy remains `fluentReviewPending`.
- **Model and asset licences documented:** model Apache-2.0 with verified SHA-256 `AA03E4017F54FD5C743BD397B0A3E136FAB0942F9C7CD715064A31CA3E4FC996` (5,434,493 bytes) outside the repo; 19 illustrations and 12 reference images CC0-1.0 CurioCam originals; Noto Sans Tamil OFL-1.1. Required `LICENSE.txt`, `MODEL_CARD.md`, `LICENSES.md`, and `OFL.txt` files are not present, and no assets are bundled.
- **Privacy safeguards documented:** on-device image processing; no accounts, tracking, analytics, device/ad IDs, location, face/person/biometric processing, upload, cloud fallback, runtime download, or child-facing sharing; `photoAssetId = null` by default; opt-in ≤512 px metadata-stripped local thumbnail; adult gate is friction, not authentication; parent-only gated links/sharing with per-payload consent; full idempotent local deletion; offline device voices only.
- **Actual test results:** `flutter --version`, `flutter analyze`, `flutter test`, `flutter devices`, `adb devices`, and `flutter build apk --release` all exited `1` with `CommandNotFoundException`. No analyze result, no test result, no device list, no app build, no network-off run, no screenshot, and no device test was obtained. Full output is in `APPLICATION_AUDIT.md` and `PHYSICAL_DEVICE_TESTING.md`.
- **Verified directly:** external model artifact length/hash match the recorded contract; `Source-Code/` contains only `README.md`; `apk/` and `assets/screenshots/` are placeholders; all CurioCam files are untracked; `Common-Template` was not modified.
- **Still blocked:** implementation-plan approval, toolchain/device, app/test code, bundled licensed assets, fluent Tamil sign-off, fact-source approval for excluded facts, real analyze/test/offline/accessibility/device results, and a Git remote.

---

## [a2b4a70] - 2026-12-10 23:51:22 IST

- **Progression**: `a46535e` --> `57bde24` --> `a2b4a70`
- **Old Commit Hash**: `a46535e`
- **New Commit Hash**: `a2b4a70`
- **Timestamp (IST)**: `2026-12-10 23:51:22 IST`
- **Commit Message**: `chore(template): single-copy agent layout and 5-step build prompt`

### Progression Summary
Removed the duplicate root .agents/, keylogger/ and .opencode/commands copies so setup/ is the single home for the agent.
Added a root opencode.json that registers the nested skill, loads setup/AGENTS.md and defines /commit from setup/COMMIT_COMMAND.md.
Renamed the app folder SRC/ to Source-Code/ and rewrote PROMPT.md as a five-step build plan with commit checkpoints, screenshots, APK and AAB output.
Deleted the 53.63 MB apk/app-release.apk artifact and repointed setup docs, SKILL.md and update_changelog.py to setup/ paths.

### Keylogger Report
setup/keylogger/Windows/logs/2026-12-10__22-20-26.log (6.8 KB) covers this session in VS Code on application-02.
It records the OpenCode chat asking which files matter, the request to stop duplicating the agent, and the SRC to Source-Code rename.
It also shows edits to PROMPT.md, README.md and COMMIT_COMMAND.md, plus typing /commit.
A newer log, 2026-12-10__23-00-00.log, is empty, and no root keylogger/ logs exist because that folder was removed.

---

## [a46535e] - 2026-12-10 22:34:40 IST

- **Progression**: `None (Initial Commit)` --> `a46535e`
- **Old Commit Hash**: `None (Initial Commit)`
- **New Commit Hash**: `a46535e`
- **Timestamp (IST)**: `2026-12-10 22:34:40 IST`
- **Commit Message**: `first commit on the opencode`

### Progression Summary
Added the commit-progression-changelog-builder skill and the /commit slash command.
Documented the mandatory two-commit changelog workflow in AGENTS.md and PROMPT.md.
Promoted the keylogger to keylogger/ with logs/.gitkeep tracked and binaries/logs ignored.
Captured the initial project template (docs, assets, APK) in the repository's first commit.

### Keylogger Report
keylogger/Windows/logs/ contains only .gitkeep; no promoted-keylogger .log exists for this session.
The active keylogger is klog_main.exe (pid 11636) running from setup/keylogger/Windows/, writing to setup logs.
Its newest log, 2026-12-10__22-20-26.log, records the VS Code edits and git add/commit typing behind this commit.
No root-path keylog matched this commit; start the promoted keylogger/Windows copy to populate that folder.

---
