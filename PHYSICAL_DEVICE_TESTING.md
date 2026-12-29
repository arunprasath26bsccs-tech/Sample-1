# CurioCam - Physical Device Testing Record

Record date: 2026-12-21. Requested scope: Android physical-device testing of camera capture, supported object/animal recognition from safe sample images, low-confidence results, bilingual story rendering, album persistence, and weekly summaries. This is a **record of attempts and limitations**, not a pass/fail test report. No device test was executed.

## 1. Actual environment checks

All commands were run from `C:\Users\Welcome\app 2\CurioCam` unless stated otherwise.

### 1.1 Tool availability

```text
Get-Command adb      -> no command object
Get-Command flutter  -> no command object
ANDROID_HOME=
ANDROID_SDK_ROOT=
```

`adb` and `flutter` are not on `PATH`. Android SDK environment variables are unset.

### 1.2 `adb devices`

Exit code: `1`. Actual output:

```text
adb : The term 'adb' is not recognized as the name of a cmdlet, function, script file, or operable program. Check the 
spelling of the name, or if a path was included, verify that the path is correct and try again.
At line:1 char:1
+ adb devices
+ ~~~
    + CategoryInfo          : ObjectNotFound: (adb:String) [], CommandNotFoundException
    + FullyQualifiedErrorId : CommandNotFoundException
```

No device serial, model, Android version, or connection state was obtained. Device presence was **not** verified.

### 1.3 `flutter devices`

Run from `Source-Code/`. Exit code: `1`. Actual output:

```text
flutter : The term 'flutter' is not recognized as the name of a cmdlet, function, script file, or operable program. 
Check the spelling of the name, or if a path was included, verify that the path is correct and try again.
At line:1 char:1
+ flutter devices
+ ~~~~~~~
    + CategoryInfo          : ObjectNotFound: (flutter:String) [], CommandNotFoundException
    + FullyQualifiedErrorId : CommandNotFoundException
```

No Flutter device list was obtained. No app installation or launch was possible.

## 2. Actual build/sample-image state

Recursive file inventory showed:

```text
apk/README.md                         508 bytes
assets/screenshots/.gitkeep             0 bytes
```

Image search across `C:\Users\Welcome\app 2\CurioCam` for `*.png`, `*.jpg`, `*.jpeg`, and `*.webp` returned **no files**. The same search under `C:\Users\Welcome\AppData\Local\Temp\opencode` returned **no files**.

`Source-Code/` contains only `README.md`. There is no `pubspec.yaml`, no Dart code, no bundled model, no bundled reference images, no Tamil font, and no APK/AAB. Therefore there is no installable application and no safe sample-image set to feed through camera or gallery paths.

The external model artifact `efficientnet_lite0_int8_2.tflite` was previously verified at 5,434,493 bytes with SHA-256 `AA03E4017F54FD5C743BD397B0A3E136FAB0942F9C7CD715064A31CA3E4FC996`, but it is outside the repo and not bundled into an app.

## 3. Requested test matrix

Status definitions:

- **Not executed** — no command, device, app, image, or runtime path was available.
- **Not applicable yet** — the app/harness does not exist, so there is nothing to test.

| # | Requested case | Status | Actual evidence / blocker |
|---|---|---|---|
| 1 | Camera permission grant flow | Not executed | No device, no app, no manifest, no runtime permission prompt |
| 2 | Camera preview and capture on Android | Not executed | `flutter devices` failed; no installed app |
| 3 | Capture cancellation / retry / temp cleanup | Not executed | No camera implementation or build |
| 4 | Camera release when leaving Explore | Not executed | No app routes/state implementation |
| 5 | Supported object recognition: cup, ball, key | Not executed | No sample images, no bundled model, no app, no device |
| 6 | Supported animal recognition: cat, dog, bird | Not executed | Same as above |
| 7 | Safe sample images used instead of child photos | Not applicable yet | No image files found in repo or temp workspace |
| 8 | Low-confidence result → `unknown` card | Not executed | No inference runtime or threshold policy implementation |
| 9 | Non-allow-listed / person-like output → `unknown` | Not executed | No model path or allow-list runtime |
| 10 | Bilingual story rendering: English only | Not executed | No l10n or story widgets |
| 11 | Bilingual story rendering: Tamil only | Not executed | No Tamil font/assets or l10n files |
| 12 | Dual-language modes and place preservation | Not executed | No story state/widgets |
| 13 | Album save persistence across app restart | Not executed | No Drift database or app build |
| 14 | Repeat saves / history rows / neutral “Found before” | Not executed | No repository/state implementation |
| 15 | Album persistence with `photoAssetId = null` by default | Not executed | No save flow or storage |
| 16 | Weekly summary unique discoveries/categories/revisits | Not executed | No saved records, no summary runtime |
| 17 | Weekly local date range and export copy | Not executed | No week bucketing implementation or export |
| 18 | Offline Android run | Not executed | No app/device/model bundle; no network-off run |
| 19 | Screenshot evidence from device | Not captured | No device run and no real screenshot |

## 4. Untested cases beyond the requested list

The following also remain untested and must not be claimed as working:

- Camera denial, restricted, no-hardware, and controller-error recovery cards.
- Blurry, corrupt, unsupported, and too-small image rejection before inference.
- Gallery fallback and 2048 px longest-edge cap behaviour.
- Tensor-contract assertions, quantised-score decoding, and stale-result discard.
- Adult-supervise path for cat/dog/bird and absence of child-facing **Save** on supervised suggestions.
- Manual catalogue selection with `source = manual`.
- Missing story, missing fact, missing font, and database failure recovery cards.
- English/Tamil text scaling at 2.0, TalkBack labels, focus order, and reduced motion.
- Read-aloud with offline device voices, missing Tamil voice, Pause availability, and stop-on-exit.
- Parent adult gate, second deletion confirmation, consent gating, and local data deletion scope.
- Camera/resource cleanup on app background, tab switch, route pop, and `Use this`.
- Performance budgets: frame timing, resize, warm/cold inference, asset sizes, query timings.
- Web offline behaviour and Chrome screenshot capture.

## 5. Actual results summary

There are **no passing or failing device-test results**. The only actual results obtained were:

1. `adb devices` failed to start with `CommandNotFoundException`.
2. `flutter devices` failed to start with `CommandNotFoundException`.
3. `adb` and `flutter` are absent from `PATH`; Android SDK environment variables are empty.
4. No APK/AAB exists; `Source-Code/` contains only `README.md`.
5. No safe sample images exist in the repo or temporary workspace.
6. No screenshots were captured, fabricated, or reused.

## 6. Requirements before real device testing can begin

1. Approve the implementation plan and allow app/test code to be written.
2. Install Flutter/Dart, JDK 17, Android SDK platform-tools, and an Android device with USB debugging enabled.
3. Confirm a connected device via `adb devices` and `flutter devices`.
4. Scaffold the app in `Source-Code/`, resolve dependencies with `flutter pub get`, and build/install a debug APK.
5. Bundle the verified model, licence files, Tamil font, illustrations, reference/sample images, and curated content under `Source-Code/assets/`.
6. Add safe, non-child sample images for cup, ball, key, cat, dog, bird, plus low-confidence/non-catalogue samples.
7. Implement the canonical unit/widget tests from `AUTOMATED_TESTING.md` and the offline matrix from `PERFORMANCE_OPTIMISATION.md`.
8. Capture real screenshots only from `flutter run -d chrome --web-port=8080` with Chrome focused and maximized; device screenshots must also be genuine captures if used as evidence.

## 7. State

No app code or test files were written. No files were staged, committed, pushed, reviewed, or merged. The `setup/AGENTS.md` commit workflow was not invoked because no commit was requested. CurioCam remains untracked on `main` with no Git remote. `Common-Template` was not modified.
