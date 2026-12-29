# CurioCam - Application Audit

Audit date: 2026-12-21. Scope: `C:\Users\Welcome\app 2\CurioCam`. This is a **pre-implementation audit**. No application code, tests, assets, manifest, or `pubspec.yaml` exist yet, so runtime, accessibility, content-rendering, and offline claims cannot be verified. This report records actual command output and explicit limitations only.

## 1. Command results

All commands were run from `C:\Users\Welcome\app 2\CurioCam\Source-Code`.

### 1.1 Tool availability

`Get-Command flutter` and `Get-Command dart` returned no command object. `flutter` is not on `PATH`.

### 1.2 `flutter --version`

Exit code: `1`. Actual output:

```text
flutter : The term 'flutter' is not recognized as the name of a cmdlet, function, script file, or operable program. 
Check the spelling of the name, or if a path was included, verify that the path is correct and try again.
At line:1 char:1
+ flutter --version
+ ~~~~~~~
    + CategoryInfo          : ObjectNotFound: (flutter:String) [], CommandNotFoundException
    + FullyQualifiedErrorId : CommandNotFoundException
```

### 1.3 `flutter analyze`

Exit code: `1`. Actual output:

```text
flutter : The term 'flutter' is not recognized as the name of a cmdlet, function, script file, or operable program. 
Check the spelling of the name, or if a path was included, verify that the path is correct and try again.
At line:1 char:1
+ flutter analyze
+ ~~~~~~~
    + CategoryInfo          : ObjectNotFound: (flutter:String) [], CommandNotFoundException
    + FullyQualifiedErrorId : CommandNotFoundException
```

**Result:** not run. There is no analyze result, and no claim of “0 errors” can be made.

### 1.4 `flutter test`

Exit code: `1`. Actual output:

```text
flutter : The term 'flutter' is not recognized as the name of a cmdlet, function, script file, or operable program. 
Check the spelling of the name, or if a path was included, verify that the path is correct and try again.
At line:1 char:1
+ flutter test
+ ~~~~~~~
    + CategoryInfo          : ObjectNotFound: (flutter:String) [], CommandNotFoundException
    + FullyQualifiedErrorId : CommandNotFoundException
```

**Result:** not run. There is no passing/failing test result. The canonical tests in `AUTOMATED_TESTING.md` are specified but not written.

## 2. Actual repository state

Files found by recursive directory listing:

```text
Source-Code/README.md                 474 bytes
apk/README.md                         508 bytes
assets/README.md                      438 bytes
assets/screenshots/.gitkeep             0 bytes
```

Confirmed absent:

```text
Source-Code/pubspec.yaml
Source-Code/android/app/src/main/AndroidManifest.xml
Source-Code/assets/models/catalogue_v1.tflite
Source-Code/assets/models/LICENSE.txt
Source-Code/assets/models/MODEL_CARD.md
Source-Code/assets/illustrations/LICENSES.md
Source-Code/assets/fonts/OFL.txt
```

No `.dart` files exist under `Source-Code/`. No APK/AAB exists under `apk/`. `assets/screenshots/` contains no screenshot.

Git status: all CurioCam files are untracked on `main`; `git remote -v` is empty. No files were staged, committed, pushed, reviewed, or merged during this audit. The `setup/AGENTS.md` commit workflow was not invoked because no commit was requested. `Common-Template` was not modified by this audit.

## 3. Audit by requested area

### 3.1 Child-friendly accessibility

**Spec review: defined. Runtime verification: not performed.**

The design contract specifies:

- Material 3 with fixed light/dark colour schemes; body contrast target ≥4.5:1 and large text/UI boundary target ≥3:1 (`DESIGN_SYSTEM.md` §3).
- ≥48×48 dp targets with ≥8 dp spacing, semantics labels/tooltips, focus traversal, active-language image labels, and screen-reader tests (`DESIGN_SYSTEM.md` §9).
- Text scaling to 2.0 without clipping; Tamil shaping/wrapping matrix from 320–840 dp and scalers 1.0–2.0 (`DESIGN_SYSTEM.md` §11, `ILLUSTRATION_LANGUAGE_SWITCHING.md`).
- Reduced-motion support; no looping, auto-playing, celebratory, shake, buzzer, or score/progress animation (`DESIGN_SYSTEM.md`, `HOME_EXPLORATION.md`, `RECOGNITION_UNCERTAINTY.md`).
- Persistent “Explore with a grown-up” note, manual catalogue fallback, and no copy telling a child to approach, touch, or pick up an object (`HOME_EXPLORATION.md`).

Not verified: actual contrast ratios, real widget sizes, TalkBack, focus order, Tamil glyph rendering, clipping, animation durations, or screen-reader labels. No widget tests ran. A TalkBack smoke test remains a release gate.

### 3.2 English/Tamil content accuracy

**Spec review: partial. Fluent approval: not obtained.**

Recorded status:

- Six catalogue labels have EN/Tamil names, two original story pages each, and two facts each in the content ledger (`DISCOVERY_CATALOGUE.md`).
- English copy is described as internally reviewed. Tamil names, stories, facts, and accessibility labels are drafted and script/consistency checked, but all remain `fluentReviewPending` (`DISCOVERY_CATALOGUE.md` §13, `BILINGUAL_STORYTELLING.md` §81).
- All twelve Tamil story pages are explicitly `fluentReviewPending`; no fluent-speaker reviewer/date is recorded. Release requires `fluentApproved` (`BILINGUAL_STORYTELLING.md` §§81–89).
- Fact ledger: 10 facts are `verified`; `fact.cup.02.v1` and `fact.ball.02.v1` are `needsSourceApproval` and excluded from selection (`FUN_FACT_ENGINE.md` §§75–82).
- Earlier source checks recorded HTTP 403 responses from Britannica Kids automated fetches; some source claims were therefore recorded from indexed search results rather than fetched pages. Those sources were not revalidated during this audit.
- No live English/Tamil text rendering was inspected because no app or l10n files exist.

No Tamil content is marked fluent-approved, and no claim of natural fluency or final meaning parity is made.

### 3.3 Model and illustration licences

**Model artifact: checksum verified outside repo. Bundling/licence packaging: not present.**

Actual check of the external artifact:

```text
PATH=C:\Users\Welcome\AppData\Local\Temp\opencode\efficientnet_lite0_int8_2.tflite
LENGTH=5434493
SHA256=AA03E4017F54FD5C743BD397B0A3E136FAB0942F9C7CD715064A31CA3E4FC996
```

This matches the contract in `RECOGNITION_MODEL.md`: 5,434,493 bytes and SHA-256 `AA03E4017F54FD5C743BD397B0A3E136FAB0942F9C7CD715064A31CA3E4FC996`.

Declared licence contract:

- Model: Apache-2.0; upstream notice must be copied to `Source-Code/assets/models/LICENSE.txt`, with `MODEL_CARD.md` (`RECOGNITION_MODEL.md` §16, §§101–102).
- 19 illustrations and 12 reference images: CurioCam originals, CC0-1.0, with `Source-Code/assets/illustrations/LICENSES.md` (`ILLUSTRATION_LANGUAGE_SWITCHING.md` §§70–71).
- Noto Sans Tamil: OFL-1.1 with bundled TTF and `Source-Code/assets/fonts/OFL.txt` (`ILLUSTRATION_LANGUAGE_SWITCHING.md` §72).

Unresolved: the model is not in `Source-Code/assets/models/`, no illustration/reference/font files exist, and none of the required licence files are present. Asset byte/pixel budgets and `asset_budget_test.dart`/`asset_license_test.dart` gates cannot be run. No runtime download is specified, but there is no implementation to prove it.

### 3.4 Privacy

**Spec review: defined. Static production scan: not possible. Runtime verification: not performed.**

The privacy contract specifies:

- No accounts, login, child profiles, parent account, cloud sync, analytics, advertising IDs, device IDs, cookies, fingerprinting, session tracking, or remote logging (`CHILD_PRIVACY_SAFETY.md` §1).
- No location permission, GPS/EXIF location extraction, face detection, face embedding, person recognition, or biometric step (`CHILD_PRIVACY_SAFETY.md` §§3–4, `CAMERA_INTERFACE.md` §108–109).
- Camera/gallery bytes stay on-device; `photoAssetId = null` by default; any thumbnail is ≤512 px, metadata-stripped, parent-opt-in only, and deletable (`CHILD_PRIVACY_SAFETY.md` §5, `COLLECTIBLE_ALBUM.md`).
- CurioCam makes no network request. Only gated parent handoffs to a curated source URL or OS share sheet leave the app (`CHILD_PRIVACY_SAFETY.md` §90).
- Adult gate is deliberate friction, not authentication; parental consent is per-payload and memory-only (`PARENT_AREA.md`, `CHILD_PRIVACY_SAFETY.md` §17).
- Full local deletion removes records, entries, summaries, thumbnails/files, exports, retention flag, and temp files; bundled assets and preferences are preserved unless reset is chosen (`PARENT_AREA.md` §6).

Not verified: no `pubspec.yaml`, manifest, Dart source, or built app exists to scan for forbidden packages/permissions or to exercise deletion, consent, camera cleanup, and upload-absence paths. No claim of runtime privacy compliance is made.

### 3.5 Offline behaviour

**Spec review: defined. Actual offline run: not performed.**

The offline matrix specifies:

- No runtime asset, model, voice, or font download; no CDN, analytics, remote config, or cloud fallback (`PERFORMANCE_OPTIMISATION.md` §9).
- Android network-disabled run must match online results for Home/catalogue, Scan, recognition, story, save, Album/History, weekly summary/export, and deletion (`PERFORMANCE_OPTIMISATION.md` §165).
- Web service worker may cache only the built app shell and registered static assets; never camera frames, images, thumbnails, or discovery rows (`CHILD_PRIVACY_SAFETY.md` §86, `PERFORMANCE_OPTIMISATION.md`).
- Read-aloud uses installed offline voices only, rejects Android `network_required` voices, never substitutes English for Tamil, and never downloads a voice (`READ_ALOUD.md` §§8–50).
- Model load and inference make no HTTP request; Web uses the bundled heuristic fallback (`RECOGNITION_MODEL.md`).

Not verified: no app shell, service worker, model bundle, or device/emulator run exists. No network-disabled acceptance matrix was executed. No HTTP request log, timing evidence, or screenshot was captured.

## 4. Unresolved limitations

1. Flutter/Dart SDK is not installed or not on `PATH`; `flutter analyze` and `flutter test` could not start.
2. No Dart code, tests, `pubspec.yaml`, Android manifest, bundled assets, or build output exist.
3. No reference modest Android device, emulator/adb, JDK 17, Android SDK, or usable Python 3 was available for this audit.
4. Exact dependency versions remain unresolved until `flutter pub get` runs with the real SDK floor. Current floors for `url_launcher`, `share_plus`, `flutter_local_notifications`, and `flutter_tts` are documented but not resolved.
5. Tamil fluent-speaker sign-off is missing for all twelve story pages and all other Tamil copy.
6. Two facts remain `needsSourceApproval` and are excluded; some Britannica Kids pages returned 403 to automated fetches and were not revalidated here.
7. Model artifact checksum is verified outside the repo, but the model and all licence files are not bundled in `Source-Code/`.
8. No illustration, reference image, or Tamil font files exist to inspect for CC0/OFL compliance, dimensions, or size budgets.
9. No accessibility widget tests, contrast tests, TalkBack smoke test, Tamil shaping goldens, or text-scaling run exists.
10. No privacy static production scan, manifest permission scan, network-off Android/Web run, consent/deletion exercise, or camera-cleanup exercise exists.
11. No screenshots exist; `assets/screenshots/` contains only `.gitkeep`. Screenshots must come only from a real `flutter run -d chrome --web-port=8080` capture with Chrome focused and maximized.
12. CurioCam has no Git remote; all files remain untracked. No commit or push was performed.

## 5. Audit conclusion

**Not release-ready and not audit-passable as an application.** The only executable result obtained was that `flutter analyze` and `flutter test` failed to start because `flutter` is unavailable. The model artifact checksum and repository emptiness were verified directly. All accessibility, content-accuracy, licence-packaging, privacy, and offline findings are **spec-level only** and remain unverified at runtime.

Still pending before a meaningful re-audit: plan approval, Flutter/JDK/Android toolchain, app scaffold and test implementation, bundled verified assets with licence files, fluent Tamil review, fact-source approvals, reference device, Git remote, and real analyze/test/offline/accessibility output.
