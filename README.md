# CurioCam

CurioCam is an offline-first, curiosity-first bilingual discovery app for children. A child points the camera at an everyday object or animal, confirms a suggested label, opens a short English/Tamil story and one checked fun fact, and may save the discovery to a local family album. A parent area shows locally generated weekly summaries, language preferences, neutral reminders, and data deletion.

Playful discovery is the goal. CurioCam has **no scores, drills, timers, streaks, badges, points, leaderboards, rewards, or competitive learning**. Recognition suggests labels only; it never decides safety. Failures degrade honestly to `unknown`, retry, or catalogue browsing.

> **Status (2026-12-21): pre-implementation specification only. No release APK has been built.** `Source-Code/` contains only `README.md`; there is no Dart code, `pubspec.yaml`, Android manifest, bundled model, assets, or tests. `flutter build apk --release` failed because `flutter` is not installed/on `PATH`. Nothing here should be read as a passing runtime result.

## Repository layout

```text
Source-Code/   Flutter app root (currently only README.md)
setup/         Single-copy agent/commit workflow; do not duplicate at root
apk/           Release APK destination; CurioCam.apk is NOT present
assets/        Documentation/screenshot placeholder folders
*.md           CurioCam specification, audit, and test-contract records
```

The four required top-level folders (`Source-Code/`, `setup/`, `apk/`, `assets/`) are preserved. `C:\Users\Welcome\app 2\Common-Template` was not modified.

## Setup — intended, not yet completed

These steps are the documented setup path. They have **not** been executed in this workspace.

### 1. Toolchain prerequisites

- Flutter/Dart with Dart `>= 3.10.0`
- JDK 17
- Android SDK platform-tools, Android 8 / API 24+ target, and a connected device/emulator with USB debugging
- Chrome for the required real Web screenshot capture
- Python 3 only if using the bundled `setup/` changelog helper

Current workspace check:

```text
Get-Command flutter -> no command object
Get-Command dart    -> no command object
where.exe flutter   -> not found
ANDROID_HOME=
ANDROID_SDK_ROOT=
adb                 -> not found
```

### 2. Scaffold and resolve dependencies

From `Source-Code/`:

```powershell
flutter create . --project-name curiocam --org com.example --platforms=android,web
flutter pub get
```

Selected packages (exact resolved versions are pending `pub get` with the real SDK floor):

```text
camera ^0.12.2              image_picker ^1.2.4       image ^4.13.1
flutter_litert ^4.5.0       drift ^2.36.0              drift_flutter ^0.3.1
shared_preferences ^2.5.6   path_provider ^2.1.7       uuid ^4.7.0
flutter_tts ^4.2.5          url_launcher (gated)       share_plus (gated)
flutter_local_notifications (parent opt-in reminders)
```

Rejected: `tflite_flutter`, Firebase/ML Kit, cloud vision APIs, analytics, tracking, location, face/biometric, HTTP clients, remote config, and runtime model/asset downloads.

### 3. Bundle and verify the model

The external artifact has been verified outside the repo:

```text
efficientnet_lite0_int8_2.tflite
Length:   5434493 bytes
SHA-256: AA03E4017F54FD5C743BD397B0A3E136FAB0942F9C7CD715064A31CA3E4FC996
```

Intended copy and checks:

```powershell
Copy-Item 'C:\Users\Welcome\AppData\Local\Temp\opencode\efficientnet_lite0_int8_2.tflite' `
  'assets\models\catalogue_v1.tflite'
Get-FileHash 'assets\models\catalogue_v1.tflite' -Algorithm SHA256
```

The hash must equal the value above before the asset is added. `LICENSE.txt` and `MODEL_CARD.md` must accompany it. The file is **not** currently bundled.

### 4. Run and build — commands to use once the toolchain and app exist

```powershell
# From Source-Code/
flutter analyze
flutter test
flutter run -d chrome --web-port=8080
flutter build apk --release
Copy-Item 'build\app\outputs\flutter-apk\app-release.apk' '..\apk\CurioCam.apk'
```

Screenshots must be real captures from `flutter run -d chrome --web-port=8080` with Chrome focused and maximized. No screenshot has been captured, fabricated, or reused.

## Supported labels

Six stable labels are defined. `key` is catalogue/manual-only: it has no ImageNet mapping and is never a model suggestion. Animals are `adultSupervise` and never offer a child-facing **Save** action on a supervised suggestion.

| Stable ID | English | Tamil | Category | Supervision | Recognition |
|---|---|---|---|---|---|
| `label.object.cup.v1` | Cup | கோப்பை | object | everyday | suggested at ≥0.55 with ≥0.10 margin |
| `label.object.ball.v1` | Ball | பந்து | object | everyday | suggested at ≥0.55 with ≥0.10 margin |
| `label.object.key.v1` | Key | சாவி | object | everyday | manual / catalogue only |
| `label.animal.cat.v1` | Cat | பூனை | animal | adultSupervise | suggested at ≥0.65 with ≥0.10 margin, grown-up check required |
| `label.animal.dog.v1` | Dog | நாய் | animal | adultSupervise | suggested at ≥0.65 with ≥0.10 margin, grown-up check required |
| `label.animal.bird.v1` | Bird | பறவை | animal | adultSupervise | suggested at ≥0.65 with ≥0.10 margin, grown-up check required |

Anything outside this allow-list, including person/face-like output, becomes `unknown`. Confidence is internal only and is never shown as a score or safety verdict.

## Content sources

### Stories

Each label has two original illustrated story pages in English and Tamil. Stories are separate from facts, contain no assessment language, and keep the same page/illustration when the language switches. All Tamil story copy is currently `fluentReviewPending`; release requires `fluentApproved` from a fluent speaker.

### Selected fact for each label

Only `sourceValidation = verified` facts are eligible. One verified fact is selected per discovery in stable order.

| Label | Selected fact ID | Source publisher(s) |
|---|---|---|
| Cup | `fact.cup.01.v1` | Britannica — Pottery; Glassware: Roman Empire; Metalwork |
| Ball | `fact.ball.01.v1` | Lenny — Sphere Speedsters teacher guide; Britannica — Ball |
| Key | `fact.key.01.v1` | Britannica — Ward; Britannica — Key |
| Cat | `fact.cat.01.v1` | PetMD — Facts About Cat Whiskers |
| Dog | `fact.dog.01.v1` | AKC — Chaser; AKC — Dog Training Hand Signals |
| Bird | `fact.bird.01.v1` | Cornell Lab — How Feathers Are Built |

`fact.cup.02.v1` and `fact.ball.02.v1` remain `needsSourceApproval` and are excluded. Britannica Kids pages returned HTTP 403 to automated fetches; those claims were checked via indexed search results and their parent-facing URLs are recorded. Full URLs, access dates, claim notes, and the other verified-but-not-selected facts are in `FUN_FACT_ENGINE.md` and `DISCOVERY_CATALOGUE.md`. Tamil fact copy is also `fluentReviewPending`.

## Model and asset licences

| Item | Licence | Required bundled location | Actual state |
|---|---|---|---|
| `efficientnet_lite0_int8_2.tflite` / `catalogue_v1.tflite` | Apache-2.0 | `Source-Code/assets/models/LICENSE.txt`, `MODEL_CARD.md` | Checksum verified outside repo; not bundled; licence files absent |
| 19 illustrations + 12 reference images | CC0-1.0, CurioCam original | `Source-Code/assets/illustrations/LICENSES.md` | No image files or licence file present |
| Noto Sans Tamil | OFL-1.1 | `Source-Code/assets/fonts/OFL.txt` | No TTF or licence file present |

Licence gates are specified in `asset_license_test.dart`; no test has run. No runtime asset/model/font download is allowed.

## Privacy safeguards

- All camera/gallery bytes are processed on-device; no upload, cloud vision, remote inference, or server call exists.
- No accounts, login, child/parent profiles, cloud sync, analytics, ad IDs, device IDs, cookies, fingerprinting, session tracking, or remote logging.
- No location permission, GPS/EXIF location extraction, face detection, face embedding, person recognition, biometric, contacts, microphone, SMS, phone, or account access.
- EXIF orientation may be honoured in memory; GPS, timestamps, device make/model, and all other metadata are discarded.
- `photoAssetId = null` by default. A ≤512 px local thumbnail exists only after explicit parent opt-in, is metadata-stripped, and is deletable.
- Non-allow-listed or low-confidence output returns `unknown`; no guessed label, story, fact, count, or success is fabricated.
- Adult gate is deliberate friction, **not authentication**. No PIN/biometric/parental-control claim.
- External source links and OS sharing are parent-only, gated, and require fresh, informed consent for the exact payload; no persistent sharing permission.
- Child-facing surfaces have no share action. Share payloads contain only the neutral on-screen summary text/PNG: no photo, EXIF, location, child tag, device ID, or assessment language.
- Full local deletion removes discovery rows, album entries, summaries, settings, opted-in thumbnails/files, reminder schedules, and temporary captures; it is idempotent and makes no remote call.
- Read-aloud uses installed offline voices only, rejects `network_required` voices, never substitutes English for Tamil, and never downloads/upload voices or audio.
- Everything works with sound off and network off; Web loads no third-party script, font, image, model, or CDN.

These are specified contracts, not runtime-verified results. See `CHILD_PRIVACY_SAFETY.md`, `APPLICATION_AUDIT.md`, and `PHYSICAL_DEVICE_TESTING.md`.

## Actual test and build results

All commands were run from `C:\Users\Welcome\app 2\CurioCam\Source-Code` unless noted.

| Check | Actual result |
|---|---|
| `Get-Command flutter` / `Get-Command dart` | No command object |
| `where.exe flutter` | Not found |
| Common Flutter install paths | All absent |
| `flutter --version` | Exit 1 — `CommandNotFoundException` |
| `flutter analyze` | Exit 1 — `CommandNotFoundException`; no analyze result |
| `flutter test` | Exit 1 — `CommandNotFoundException`; no test result |
| `flutter devices` | Exit 1 — `CommandNotFoundException`; no device list |
| `adb devices` | Exit 1 — `CommandNotFoundException`; no device verified |
| `flutter build apk --release` | Exit 1 — `CommandNotFoundException`; no APK built |
| `apk/CurioCam.apk` | Not present; no fabricated placeholder created |
| External model checksum | Verified: 5,434,493 bytes; SHA-256 as recorded above |
| Dart files / `pubspec.yaml` / manifest / bundled assets | Absent |
| APK/AAB / screenshots | Absent |
| Android physical-device cases | Not executed; every requested case listed in `PHYSICAL_DEVICE_TESTING.md` |
| Tamil fluent review | Pending; no `fluentApproved` sign-off |
| Fact ledger | 10 `verified`, 2 `needsSourceApproval` and excluded |

Representative actual error:

```text
flutter : The term 'flutter' is not recognized as the name of a cmdlet, function, script file, or operable program.
    + CategoryInfo          : ObjectNotFound: (flutter:String) [], CommandNotFoundException
    + FullyQualifiedErrorId : CommandNotFoundException
```

There is **no** passing `flutter analyze`, **no** passing/failing `flutter test` result, **no** installed app, **no** device result, and **no** real screenshot.

## Release blockers

1. Explicit implementation-plan approval before app/test code is written.
2. Flutter/Dart, JDK 17, Android SDK/platform-tools, and a connected Android device.
3. App scaffold, `pubspec.yaml`, manifest, assets, licence files, and canonical tests.
4. Bundled verified model and licence files.
5. Fluent Tamil review sign-off for all Tamil copy.
6. Source approval for the two excluded facts if they are ever used.
7. Real `flutter analyze`, `flutter test`, offline, accessibility, and device results.
8. CurioCam Git remote; the repository currently has no remote and no commits.

## Documentation map

- `IMPLEMENTATION_PLAN.md` — milestones and verification gates
- `ARCHITECTURE.md` — layer boundaries and stable IDs
- `AUTOMATED_TESTING.md` — canonical unit/widget test contracts
- `APPLICATION_AUDIT.md` — actual analyze/test/audit results
- `PHYSICAL_DEVICE_TESTING.md` — actual device attempts and untested cases
- `DISCOVERY_CATALOGUE.md` — labels, stories, facts, illustrations
- `FUN_FACT_ENGINE.md` — fact validation ledger and parent sources
- `RECOGNITION_MODEL.md` — model checksum, tensor contract, label mapping
- `RECOGNITION_UNCERTAINTY.md` — confidence policy and unknown states
- `CHILD_PRIVACY_SAFETY.md` — privacy and safety contract
- `DESIGN_SYSTEM.md`, `ILLUSTRATION_LANGUAGE_SWITCHING.md`, `BILINGUAL_STORYTELLING.md`
- `PERFORMANCE_OPTIMISATION.md`, `ERROR_HANDLING.md`, `PARENT_AREA.md`, `READ_ALOUD.md`

## Repository state

All CurioCam files are untracked on `main`; `git log` reports no commits yet and `git remote -v` is empty. No files were staged, committed, pushed, reviewed, or merged. The `setup/AGENTS.md` commit workflow was not invoked because no commit was requested.
