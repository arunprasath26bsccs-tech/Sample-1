# CurioCam - Camera Interface

Spec only. **No Flutter/Dart code has been written.** This document defines the camera preview, permission-aware capture, optional gallery selection, local image resizing for inference, cancellation handling, temporary-photo cleanup, framing guidance, and safety states for the `/explore/scan` route defined in `NAVIGATION.md`. Images stay on-device; see `CHILD_PRIVACY_SAFETY.md`. Performance limits for decode/resize and camera release are defined in `PERFORMANCE_OPTIMISATION.md`; the language-switch camera non-reinitialisation case is in `AUTOMATED_TESTING.md` §7.

## 1. Screen placement

- Route: `/explore/scan`, reached only from the Explore chooser.
- Screen: `lib/screens/explore/scan_screen.dart` (the recognition screen referenced in `ARCHITECTURE.md`).
- State: extend `RecognitionState` with camera UI status; no new notifier is required.
- Bottom navigation remains **Explore / Album / Parent**; Scan has no tab and keeps the one-tap Close from `NAVIGATION.md`.

## 2. Preview layout (top to bottom)

| Order | Element | Widget | Behaviour |
|---|---|---|---|
| 1 | App bar | `ScanAppBar` | Close (`X`) button ≥48 dp, title “Look closer”, semantics label; always visible. |
| 2 | Safety strip | `SafetyNote` | “Explore with a grown-up” / Tamil equivalent, persistent. |
| 3 | Framing overlay | `CameraFrameOverlay` | Rounded rectangular guide (16 dp radius), soft dark scrim outside, no animated scan lines. |
| 4 | Framing instruction | `CaptureInstructions` | Short, calm guidance inside/below the frame; see §3. |
| 5 | Camera preview | `CameraPreview` | Live feed from `camera` plugin; single controller owned by `ImageInputService`, medium/720p-class preset, disposed on inactive, exit, or accepted frame; re-init on resumed only while still on Scan. |
| 6 | Action row | `CaptureActions` | Gallery (secondary), Shutter (primary), Retry (secondary). All ≥48 dp; shutter ≥72 dp. |

Layout follows `DESIGN_SYSTEM.md`: 16 dp page padding, 4 dp grid, high-contrast text on a translucent scrim, light/dark schemes, scalable text, reduced-motion support.

## 3. Framing instructions

Display one short line at a time, in the active language:

- EN: “Frame one object or animal. Hold steady.”
- EN (safety): “Look from a safe distance. Ask a grown-up first.”
- TA: Tamil equivalents from `strings_ta.dart`.

Rules:

- Say **hold steady**, never “come closer”, “touch it”, “pick it up”, or “move nearer”.
- Do not ask the child to approach an animal, an unfamiliar object, or anything sharp, hot, electrical, or otherwise unsafe.
- Do not use urgency, countdowns, or “catch it!” language.
- If the catalogue item is flagged `adultSupervise` (from `HOME_EXPLORATION.md`), the instruction changes to “Ask a grown-up before you look closer.” and the recognition gate applies.
- Instructions are plain `Text` with a semantics label, not baked into the preview image.

## 4. Actions

| Action | Trigger | Result |
|---|---|---|
| **Capture** | Large shutter tap | Check camera permission first, then freeze one frame and show the result card. One press only; no burst, no auto-capture, no second capture while processing. |
| **Retry** | Retry button on result card or live view | Discard the temporary frame/file and return to live preview. No penalty, no count. |
| **Gallery** | Gallery button | Open `image_picker` gallery fallback; works when camera is unavailable or denied. Cancellation is a silent no-op. |
| **Close** | App-bar `X`, Android back, browser back | Discard temporary files and pop `/explore/scan` to Explore in one tap; no blocking confirmation. |

### Result card (after capture)

Shows the captured image plus:

- **Use this** → resize the image locally in a background isolate, release the camera controller before inference, then send only the 224×224 RGB bytes to `RecognitionRepository.recognise(...)`. A stale result after exit/tab switch is discarded silently.
- **Try again** → discard the temporary frame/file and return to live preview.
- **Gallery** → choose a different photo; cancelling the picker leaves the current result unchanged.
- **Close** → discard temporary files and exit immediately.

The result card never shows a score bar, confidence number as praise, badge, or celebration. Confidence is only used internally to decide whether a suggested name may be shown; safety always comes from `ObjectLabel.supervision`. See `RECOGNITION_UNCERTAINTY.md`.

## 5. Permission and hardware states

All states are friendly, one-screen cards with a clear next action and a working Close button. No repeated nagging, no dead end.

| State | Message (EN) | Actions |
|---|---|---|
| **First use / not determined** | “We'll use the camera to look at an object. A grown-up can allow it.” | “Allow camera” (initialises controller), “Use gallery instead”, Close |
| **Denied** | “Camera is off. Ask a grown-up to turn it on, or choose a photo from the gallery.” | “Use gallery instead”, “Back to Explore”, Close |
| **Restricted** | “Camera isn't available here. Choose a photo instead.” | “Use gallery instead”, Close |
| **No camera on device** | “This device has no camera. Choose a photo instead.” | “Use gallery instead”, Close |
| **Controller error** | “The camera couldn't start. Try again or use a photo.” | “Try again”, “Use gallery instead”, Close |
| **Gallery access off** | “Photos are off. Ask a grown-up, or look from the catalogue instead.” | “Pick from catalogue”, Close |
| **Cancelled gallery pick** | No message; the user chose to stop. | Return to the previous state with no error. |
| **Blurry picture** | “That picture is a little blurry. Try again or use a photo.” | “Try again”, “Use gallery instead”, “Browse catalogue”, Close |
| **Unsupported / corrupt / too-small picture** | “This picture can't be used. Try another photo or choose from the catalogue.” | “Try again”, “Use gallery instead”, “Browse catalogue”, Close |

Tamil equivalents live in `strings_ta.dart`; never hardcode Tamil strings in the widget. Opening OS settings would need an extra package, so the denied state instructs a grown-up instead of launching settings.

## 6. Permission-aware image input pipeline

`ImageInputService` owns all camera and gallery access; `RecognitionState` only holds UI status. No screen or widget calls `camera` / `image_picker` directly.

### Camera capture sequence

1. Check `CameraController.hasPermission` before initialising; request permission once if undetermined.
2. Initialise the controller only after permission is granted, using `ResolutionPreset.medium` (720p-class); map denied/restricted to the cards in §5.
3. Dispose the controller on `pause`/`inactive` and re-initialise on `resume`, preserving the last resolved permission outcome without re-prompting.
4. On shutter tap, guard against re-entry (`isCapturing`), call `takePicture()`, and freeze exactly one frame. No burst, 4K, or second preview stream exists.
5. If capture is cancelled, throws, or returns no file, drop it and return to live preview; write no record and show no error count.
6. Release the captured frame when the user taps Retry, Try again, or Close.
7. Release the controller before starting inference on **Use this**, and on Close / Back / browser back / tab switch away from Explore / app `detached` / permission loss / controller error. `releaseCamera()` is idempotent and cancels listeners, streams, object URLs, and stale request tokens.
8. Language switching while still on Scan does **not** release or reinitialise the controller; only route, tab, permission, app-lifecycle, or accepted-frame events do. See `PERFORMANCE_OPTIMISATION.md` §8.

### Optional gallery selection

- Use `image_picker` with `ImageSource.gallery` only; use `ImageSource.camera` only through the controlled camera path above so permission handling stays consistent.
- Request a 2048 px longest-edge cap where supported; if a platform ignores it, decode in the background isolate and return only bounded buffers. No full-resolution image is passed to UI/state.
- A `null` return from the picker means cancellation: no error card, no retry counter, no state mutation.
- Gallery permission denial shows the **Gallery access off** card above; **Pick from catalogue** remains available.
- On Web, no filesystem permission is requested; the picked `XFile` is read as bytes only.

### Local resize for inference

- `ImageResizeService` decodes in a background isolate using the pure-Dart `image` package: one decode, one EXIF orientation pass, one 224×224 contain resize, then a separate ≤512-edge preview. Never upload or send the original anywhere. Decode failure, unsupported container, or decoded edge `< 64 px` maps to `image.unsupported` in `ERROR_HANDLING.md`.
- Return only `inferenceBytes` (150,528 RGB `uint8`), `previewBytes`, and dimensions; discard the decoded source and encoded original. No base64, temp resize file, or full-size buffer reaches widgets/state.
- Before inference, compute luminance Laplacian variance on the 224×224 buffer; `< 60` maps to `image.blurry` (calibrated against the six bundled reference images and out-of-focus samples). No blurry image reaches the model or Web heuristic, and no label is guessed.
- Produce **inference bytes in memory**, normalised to the input shape declared by the bundled `model.catalogue.v1` card (default: `224×224`, RGB, aspect-preserving "contain" with neutral padding so no part of the object is cropped).
- Preserve EXIF orientation where available before resizing; the original orientation must not leak into inference. All other metadata, especially GPS/location, timestamps, and device make/model, is discarded in memory and never copied to a record or thumbnail.
- Do not run face detection, face embedding, person recognition, or any biometric step. A face in frame gets no special processing; output is filtered through the six-label allow-list in `RECOGNITION_MODEL.md`, and every other class becomes `unknown` (`CHILD_PRIVACY_SAFETY.md`).
- Keep a separate downscaled preview (max edge `512`) for the result card; do not reuse inference bytes as the album thumbnail.
- If a temporary resized file is ever written, it is owned by `ImageInputService` and deleted in the same `finally` block that clears the source temp file.

### Temporary photo lifecycle

| Stage | Owner action |
|---|---|
| Capture / pick | Write native captures to `getTemporaryDirectory()/curiocam/tmp/` as `tmp.{uuidv7}`. Web keeps bytes in memory only. |
| Result card | Temp file remains referenced by `RecognitionState.tempPhotoPath`; no drift row and no permanent album path exists yet. |
| Use this | Release the camera controller first; keep the still preview only until inference resolves, then delete the temp file on success, failure, or stale-token exit. |
| Retry / Try again / Close / dispose | Delete the temp file and revoke any Web object URL; clear state references. |
| Save discovery | Default `photoRetention = never`: save with `photoAssetId = null` and delete the temp file. If parent opt-in is active, copy once to a ≤512 px local thumbnail via `ImageStorageService`; a copy failure still saves the record without a photo. Then delete the temp file. See `COLLECTIBLE_ALBUM.md`. |
| App restart | Sweep `curiocam/tmp/` for files older than 24 hours and remove them. |

Cleanup is idempotent: deleting an already-missing temp file is not an error. No temporary photo ever becomes a `DiscoveryRecord` without the explicit **Save discovery** action from `STORY_DISCOVERY.md`.

## 7. Recognition outcomes from the camera

- **Known everyday object / non-supervised animal** → show `RecognitionResultCard` with EN/Tamil label and “See its story”; only the explicit **Save discovery** action creates a `DiscoveryRecord` with `source = recognition`.
- **Supervised label or low confidence** → show the grown-up gate from `HOME_EXPLORATION.md`: “Let's check this with a grown-up.” with **Ask a grown-up** / **Choose from catalogue**. No reward, streak, badge, or praise.
- **Unknown (`labelId == null`)** → “I'm not sure yet. Try another object or choose from the catalogue.” No “wrong” label, no score, no penalty.
- Every outcome keeps Close reachable and preserves the selected `LanguageMode`.

## 8. Accessibility and motion

- Shutter ≥72 dp with `Semantics(button: true, label: 'Take photo')` and tooltip; Gallery/Retry ≥48 dp with labels.
- Framing overlay is decorative: `excludeSemantics: true` unless it carries the instruction text (which is a separate labelled `Text`).
- Preview semantics: “Camera preview. Point at one object with a grown-up.”
- Text scales to 2.0 without clipping; instructions wrap rather than ellipsise.
- High-contrast scrim behind white/dark text in both themes; contrast verified per `DESIGN_SYSTEM.md`.
- No continuous scanning line, pulsing frame, auto-focus animation loop, screen flash, or shutter sound required.
- Press feedback is a ≤100 ms opacity change; reduced-motion setting zeroes it.
- Android back and browser back both exit the route.

## 9. Files and dependencies

Additive only:

```text
lib/screens/explore/scan_screen.dart
lib/widgets/camera/camera_frame_overlay.dart
lib/widgets/camera/capture_instructions.dart
lib/widgets/camera/capture_actions.dart
lib/widgets/camera/permission_state_card.dart
lib/widgets/camera/capture_result_card.dart
lib/services/media/image_input_service.dart   # permission checks, capture/pick orchestration, temp lifecycle
lib/services/media/image_resize_service.dart  # local decode + resize to model input
lib/services/media/image_storage_service.dart # extended: temp → permanent only on Save
lib/state/recognition_state.dart        # extended with camera status + temp reference
lib/l10n/strings_en.dart                # camera + permission copy
lib/l10n/strings_ta.dart                # Tamil equivalents
```

No new paid service or dependency. Already-selected packages cover this screen: `camera ^0.12.2`, `image_picker ^1.2.4`, `image ^4.13.1`, `uuid ^4.7.0`. No cloud vision API, no Firebase ML Kit, no model download at runtime.

## 10. Acceptance criteria

1. `/explore/scan` shows a live preview, rounded framing guide, one-line framing instruction, and Capture / Retry / Gallery actions.
2. Camera permission is checked before controller initialisation; denied/restricted states never re-prompt and always offer gallery or catalogue fallback.
3. A cancelled capture or cancelled gallery pick is a silent no-op: no error card, no state mutation, no attempt counter.
4. Inference receives locally resized bytes matching `model.catalogue.v1` input (default 224×224 RGB, contain + neutral padding); the original is never transmitted.
5. Temporary photos live only under `curiocam/tmp/` (or in memory on Web). They are deleted on Retry / Try again / Close / dispose, and swept after 24 hours on restart. A permanent thumbnail is copied on Save only when parent opt-in is active; otherwise `photoAssetId` stays null.
6. Close is always visible and exits in one tap; Android/browser back do the same.
7. All permission and hardware states show friendly copy, a working next action, and never a dead end or repeated prompt.
8. No instruction tells a child to approach, touch, pick up, or move closer to an animal or unsafe object.
9. Supervised/low-confidence/unknown results route through the grown-up gate and produce no streak, points, badge, or reward.
10. Targets ≥48 dp (shutter ≥72 dp), Tamil text renders and scales to 2.0, semantics labels present, no looping/auto/flash animation.
11. Widget/unit tests cover live view, capture → result → retry, denied-permission state, cancelled gallery pick, local resize output, temp-file cleanup, gallery fallback, and one-tap exit.
12. No face/location data is read or stored, no metadata leaves the decoded buffer, and no image path exists that uploads, shares, or embeds the capture (`CHILD_PRIVACY_SAFETY.md`).
13. Blurry, unsupported, corrupt, and too-small images are rejected before inference with Retry / Gallery / Catalogue, temp cleanup, and no fabricated label (`ERROR_HANDLING.md`).
14. Decode/resize uses a single-decode background-isolate pipeline and returns only 150,528 inference bytes plus a distinct ≤512 px preview; gallery input is capped at 2048 px where supported and camera uses a 720p-class preset (`PERFORMANCE_OPTIMISATION.md`).
15. The controller is released on `Use this`, Close/Back/browser back, tab switch away from Explore, app pause/inactive/detached, permission loss, error, and dispose; exactly one controller exists and language switching never reinitialises it.
16. A stale inference result after camera release is ignored silently and never reopens the camera, mutates state, or shows an error.
17. `test/widgets/story/language_switch_camera_test.dart` proves that an EN/Tamil/EN switch while `/explore/scan` is live does not call `initState`, `dispose`, or `releaseCamera`; only route/tab/lifecycle/accepted-frame events do.

Still pending before implementation: plan approval, the CurioCam remote URL, and the missing Flutter/JDK/Android SDK/Python toolchain.
