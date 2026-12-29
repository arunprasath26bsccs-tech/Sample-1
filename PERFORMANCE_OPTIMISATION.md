# CurioCam - Performance Optimisation

Spec only. **No Flutter/Dart code has been written.** This document defines how CurioCam stays responsive on modest Android devices while keeping every image, model file, illustration, query, and error path offline and honest. It complements `IMPLEMENTATION_PLAN.md`, `ARCHITECTURE.md`, `NAVIGATION.md`, `CAMERA_INTERFACE.md`, `RECOGNITION_MODEL.md`, `RECOGNITION_UNCERTAINTY.md`, `DESIGN_SYSTEM.md`, `ILLUSTRATION_LANGUAGE_SWITCHING.md`, `COLLECTIBLE_ALBUM.md`, `DISCOVERY_HISTORY.md`, `WEEKLY_PARENT_SUMMARIES.md`, `ERROR_HANDLING.md`, `CHILD_PRIVACY_SAFETY.md`, `READ_ALOUD.md`, and `AUTOMATED_TESTING.md`.

## 1. Core invariants

1. **Correctness beats speed.** A timeout, cancellation, low confidence, tensor mismatch, model-load failure, or query failure never produces a guessed label, borrowed story, invented fact, cached result, zero count, or success message.
2. A performance optimisation may change **where** or **when** work runs, never the label policy, confidence thresholds, allow-list, supervision source, l10n, accessibility, privacy, or no-fabrication contracts.
3. The app is offline-first: all assets, model bytes, catalogue data, and local records are bundled or stored on-device. No runtime asset/model download, CDN, analytics, remote config, or cloud fallback exists.
4. The main isolate renders UI only. Decode, resize, blur check, model load, inference, and non-trivial database work run asynchronously off the build path.
5. At most **one** capture/resize/inference pipeline is active. Extra taps while busy are ignored; results are never queued into a backlog.
6. No child-facing speed meter, timer, countdown, attempt counter, score, streak, badge, reward, ranking, or “faster next time” copy is introduced. “Checking…” is a calm status, not a timer.
7. Performance measurements are collected only in debug/profile builds, held in memory, and never persisted, logged, uploaded, analysed, or shown to a child.
8. Camera resources are owned by `ImageInputService` and released on every exit path; no controller, image stream, or full-resolution buffer is retained by Album, Parent, or global state.
9. Every target below is an **acceptance budget to verify after the toolchain/device is available**, not a claim that it has already been measured.

## 2. Target device profile and budgets

Assumption to confirm: a “modest Android device” means Android 8 / API 24+, 720×1280 display, ≥2 GB RAM, an A53-class 8-core CPU or equivalent, and a 720p-class camera preview. The Web target is the same UI on a Chromium browser with the cached app shell available offline.

| Area | Budget / target | Verification |
|---|---|---|
| First interactive shell | ≤ 3 s cold start on the reference profile; Home renders from compiled catalogue without waiting for Drift, model, or images | Profile trace with real `flutter run`/release build output pasted |
| UI responsiveness | No main-isolate task > 16 ms; no janky frame > 32 ms during navigation, resize, inference, or history scroll | `SchedulerBinding.addTimingsCallback` debug trace / DevTools timeline |
| Decode + resize | One decode, one orientation pass, one 224×224 contain resize; inference buffer exactly `224 * 224 * 3 = 150,528` bytes; preview max edge ≤ 512 px | `image_resize_test.dart` with peak-memory and buffer-length assertions |
| Gallery input | Request max 2048 px longest edge where `image_picker` supports it; never require the child to choose a smaller photo | Pick-test with a large image; no full-size buffer returned from resize |
| Camera input | `ResolutionPreset.medium` (720p-class) for v1; no 1080p/4K capture for a 224 px model input | Controller configuration test + preview trace |
| Inference | Warm p95 ≤ 2 s mid-range, ≤ 3 s reference modest device; cold load + first inference ≤ 4 s; no hard timeout that guesses | Profile run on the six bundled reference images, real output pasted |
| Local queries | p95 ≤ 150 ms with 1,000 saved records for album, history, and weekly summary; query plan uses indexes, not a full scan | `query_plan_test.dart` + fixture timing on device |
| Bundled assets | Total app-bundled assets ≤ 10 MB; non-model assets ≤ 3.5 MB; model remains the verified 5,434,493-byte artifact | `asset_budget_test.dart` fails when a cap or declared exception is exceeded |
| Camera release | Every exit path releases the active controller before leaving the route/tab/app; exactly one controller exists at any time | `camera_release_test.dart` with lifecycle fake and no active-stream assertion |
| Offline | Core flows produce identical results with network enabled and disabled; no HTTP request occurs | Static scan + OS/browser offline acceptance run |

If the chosen device cannot meet a budget without weakening recognition accuracy, privacy, accessibility, or honest failure behaviour, keep the honest behaviour and record the shortfall; do not tune thresholds or fabricate results to pass.

## 3. Responsive UI contract

- `build()` methods stay pure: no file I/O, image decode, database read, model load, `await`, or synchronous `SharedPreferences` access.
- `RecognitionState`, `AlbumState`, and `ParentState` start async work and notify once when a prepared, immutable state is ready. Widgets receive status/result/error objects and callbacks only.
- Use `ListView.builder` / `SliverList` for History and any long list. Only visible tiles are built; no offscreen image decode and no eager construction of every `DiscoveryHistoryEntry` widget.
- Album and catalogue data are tiny and compiled in; they render immediately from `CatalogState` while Drift opens asynchronously in the background.
- A calm “Checking this picture…” label may appear during inference, but it has no spinner percentage, elapsed time, progress bar, or completion reward. Close/Back stays active and discards the pending token.
- While a pipeline is busy, the shutter is guarded by `isCapturing` / `isRecognising`; the rest of the UI remains tappable. No modal trap, auto-retry loop, or repeated nagging is added.
- A stale result is identified by its capture request ID. If the child leaves Scan, switches tabs, changes permission, or the app is backgrounded before inference completes, the result is discarded and no state mutation occurs.
- Language switching never reinitialises the camera or reloads a different asset; only text/semantics rebuild in place per `ILLUSTRATION_LANGUAGE_SWITCHING.md`.
- Debug timing wrappers live in `lib/services/performance/performance_probe.dart` and are excluded from release telemetry. They do not create analytics events or child-visible metrics.

## 4. Image input and resizing

### 4.1 Ownership

- `ImageInputService` owns camera permission, the single `CameraController`, capture/pick orchestration, temporary files, and `releaseCamera()`.
- `ImageResizeService` is pure: it accepts bytes and a request ID and returns an immutable resized result. It never touches permissions, navigation, Drift, or network APIs.
- Screens and widgets never hold a controller, raw capture path, or full-resolution byte buffer.

### 4.2 Bounded single-decode pipeline

```text
capture / bounded gallery pick
  → ImageInputService decodes in a background isolate
  → honour EXIF orientation once, in memory
  → aspect-preserving contain resize to 224×224 with neutral grey padding
  → compute Laplacian variance on that 224×224 buffer
  → copy a separate ≤512-edge preview for the result card
  → discard decoded source and encoded original
  → return inferenceBytes (150,528) + previewBytes + dimensions
  → User taps “Use this” → release camera → inference isolate
```

- Decode failure, unsupported container, decoded edge `< 64 px`, or blur variance `< 60` fails closed per `ERROR_HANDLING.md`; no inference, label, or preview card is produced.
- Inference bytes are RGB NHWC `uint8`. There is no base64 step, no temporary resized file, no re-encode to disk, no random crop, no stretch, and no normalisation except model metadata.
- The preview is generated from the decoded source at ≤512 px longest edge and is a distinct buffer. It is not the inference buffer, not an album thumbnail, and is never persisted until the explicit save flow with parent opt-in.
- Preallocate/reuse the 224×224 output buffer and the 1,000-score output buffer within one request where the API allows; do not retain them across unrelated screens.
- On Web, bytes stay in memory and object URLs are revoked on exit; on Android, originals stay only under `curiocam/tmp/` and are deleted on Retry / Try again / Close / `Use this` / dispose and swept after 24 hours on restart.
- No face detection, person embedding, biometric step, GPS/EXIF copy, or metadata extraction is added for speed or accuracy.

### 4.3 Input bounds

- Gallery picks request a 2048 px longest-edge cap where supported by `image_picker ^1.2.4`; this reduces peak decode memory without changing the 224×224 contract.
- Camera capture uses `ResolutionPreset.medium`; a 720p-class frame is already much larger than the model input. No 4K or burst path exists.
- If a platform ignores the cap or returns a larger image, `ImageResizeService` still decodes it in the background isolate and returns only the bounded buffers; it never passes the decoded source back to the UI.

## 5. Inference optimisation

- `LocalInferenceService` loads `model.catalogue.v1` lazily in a single recognition isolate; app startup and Home never wait for the 5.43 MB model.
- The interpreter and immutable label map are kept warm for the app session and reused for subsequent captures. Warming loads weights/code only — it never caches a previous label, confidence value, or story.
- Tensor shape/type/label-count assertions run once at load and are rechecked before the first inference of that interpreter instance. A mismatch returns `unknown` via `RecognitionRepository` and never throws into the UI.
- Inference runs on CPU with 1–2 threads, matching the existing `RECOGNITION_MODEL.md` decision. No GPU delegate, NNAPI/Play Services path, runtime delegate swap, or remote fallback in v1.
- The isolate receives only the 150,528-byte inference buffer and request ID. It writes into a reused output buffer, decodes scores with metadata quantisation params, applies the allow-list and thresholds in `RECOGNITION_MODEL.md`, and returns only the small `RecognitionResult`.
- One in-flight inference is allowed. A second shutter/`Use this` tap while one is running is ignored; no queue, no automatic retry, and no escalating copy.
- If the request token becomes stale (exit, tab switch, background, permission change, or dispose), the result is discarded even if inference succeeds. No error card is shown for a user-initiated exit.
- Resource failure (isolate crash, missing/corrupt model, tensor mismatch, inference exception) maps to the `recognition.*` rows in `ERROR_HANDLING.md`: public `unknown`, `labelId = null`, calm Retry / Catalogue / grown-up actions, no guessed result.
- On Web, `HeuristicMatchService` uses the bundled ≤224 px reference bytes in the same background pattern; it never fetches the TFLite model or any remote resource.

## 6. Asset sizes and loading

| Asset group | Budget | Rule |
|---|---|---|
| `model.catalogue.v1` | 5,434,493 bytes, SHA-256 unchanged | Never recompressed, re-quantised, fetched, or swapped at runtime |
| Illustrations (19) | ≤ 80 KB each, ≤ 2 MB total | PNG or WebP at `@2x`/`@3x` only; card ≤ 420 px, story/empty ≤ 960 px longest edge |
| Reference images (12) | ≤ 60 KB each, ≤ 500 KB total | ≤ 224×224, inference-only, never rendered to children |
| Noto Sans Tamil | ≤ 1 MB | One bundled Regular TTF + OFL notice; no remote font or glyph image |
| All non-model assets | ≤ 3.5 MB | Totals measured from the built bundle, not from source directory estimates |

- `AssetManifestService` remains the only resolver from stable ID to bundled path. Screens and widgets contain no raw path or size literal.
- `asset_budget_test.dart` fails on an over-budget asset, a missing licence, an unregistered path, an uncapped `@4x` asset, or an undeclared exception. An exception requires a recorded visual/legal reason and approval; it is not silent.
- No audio assets are bundled; read-aloud uses installed device voices per `READ_ALOUD.md`.
- Image decoding is demand-driven: only the visible card/story illustration is decoded. Language switching reuses the same illustration ID and does not decode a second locale asset.
- Web service workers may cache only the built app shell and registered static assets. They never cache camera frames, gallery images, thumbnails, discovery rows, or summary exports.

## 7. Local query optimisation

### 7.1 Indexes

Drift migrations declare these indexes on first install; any later change is a versioned migration, never an in-place schema edit.

| Table | Index | Serves |
|---|---|---|
| `discovery_records` | `(confirmed_at DESC, id DESC)` | History order and latest-record lookup |
| `discovery_records` | `(label_id, confirmed_at DESC, id DESC)` | Category/label filters, `latestByLabel`, per-label counts |
| `discovery_records` | `(week_id)` | Weekly summary `watchByWeek(weekId)` |
| `discovery_records` | `(local_date)` | Date heading/group lookup without scanning all rows |
| `collection_entries` | primary key `label_id` | Album groups and idempotent count upserts |
| `weekly_summaries` | primary key `id` | Deterministic `week.*` row merge |

Photo rows are accessed by their stored `photoAssetId` from the record being deleted; no broad photo table scan is added.

### 7.2 Query rules

- `DiscoveryRepository.watchHistory(filter)` issues one indexed query with explicit columns and `ORDER BY confirmed_at DESC, id DESC`. For `object`/`animal` filters it passes the compiled label-ID list into `WHERE label_id IN (...)`, then maps each row through one in-memory `Map<labelId, ObjectLabel>`; no per-row catalogue query and no N+1 pattern.
- `AlbumRepository` reads `collection_entries` for the aggregate view. The reconciliation `GROUP BY label_id` runs once on startup/after writes, not on every rebuild, and repairs counts transactionally.
- `WeeklySummaryRepository` reads only `WHERE week_id = :weekId`, computes `DISTINCT label_id` for unique discoveries, and merges the existing story-ID sets in the same transaction. It never scans all weeks or pre-creates empty weeks.
- Streams are scoped to the visible feature: Album does not watch History, Parent does not watch the camera, and no global notifier rebuilds every screen after one local write.
- Failed reads still produce `UiErrorState` and never an empty state or zero count (`ERROR_HANDLING.md`). Faster failure is not silent failure.
- Writes remain one Drift transaction with the same provisional `discoveryId` on retry; no parallel write path is introduced for speed.

## 8. Camera release on leaving Explore

### 8.1 Single-owner lifecycle

`ImageInputService` creates at most one `CameraController`. `RecognitionState` calls `releaseCamera()` through the service; screens never call plugin APIs directly.

| Trigger | Required action |
|---|---|
| Close (`X`), Android back, browser back | Delete temp/pending frame, cancel request token, release controller, pop to Explore |
| Tab switch away from Explore | Release controller and stop image stream before the tab changes; keep no preview alive in Album/Parent |
| App `pause`, `inactive`, or `detached` | Release controller and image stream; do not continue preview or inference in background |
| `Use this` accepted | Freeze one still preview, release camera **before** starting inference |
| Retry / Try again | Release any old controller, discard temp file, then reinitialise once for live preview |
| Permission denied / restricted / controller error / no camera | Release partially created controller; show the exact card from `CAMERA_INTERFACE.md` |
| Language switch while still on Scan | No release or reinitialisation; text/semantics only |
| Resume while still on Scan with prior permission grant | Reinitialise once only if the controller is absent; never re-prompt |
| Route disposed | Idempotent cleanup of controller, listeners, object URLs, temp files, and state references |

- `releaseCamera()` is idempotent: calling it twice, or after a controller error, is a no-op, not an exception.
- Rapid taps are guarded by `isInitialising` / `isCapturing`; no second controller is created while one is pending.
- On Web, any object URL created for the preview is revoked on the same trigger; on Android, the 24-hour temp sweep remains the restart safety net, not the primary cleanup.
- A stale inference result after release is ignored silently; it never reopens the camera or changes the result card.

## 9. Offline verification

Core flows must pass with the network disabled. Parent source links and OS share sheets are explicit handoffs after gating; the app itself makes no request before or after them.

1. **Static offline scan:** production source/manifests contain no HTTP client, remote config, cloud vision, model/voice download, analytics, CDN font/image, or location/face/biometric package. URL constants are only curated `FactSource` entries.
2. **Android offline run:** with network disabled at OS/proxy level, cold-launch, open Home/catalogue, Scan with permission, recognise the six bundled references, confirm a story, save, open Album/History, generate and export a weekly summary, then delete local data. Results and counts match the online run exactly.
3. **Model offline check:** model checksum matches `RECOGNITION_MODEL.md`; no fetch occurs during load or inference; the result is never replaced by a remote/guessed answer when offline.
4. **Web offline check:** serve the built app locally, load once, switch browser/network to offline, reload the cached shell, and repeat catalogue/story/heuristic/album/summary flows. No third-party script, font, image, or model request appears.
5. **Read-aloud offline check:** only installed voices are queried; with no offline Tamil voice the neutral note appears, Tamil text stays readable, and no download or English substitute occurs.
6. **Failure offline check:** every camera/image/model/story/font/database failure row in `ERROR_HANDLING.md` still fails closed with Retry / Gallery / Catalogue and no network attempt when offline.
7. **Performance evidence:** paste real analyze/test/profile output and measured budgets. If the Flutter/JDK/Android toolchain or a reference device is unavailable, write “not verified yet”; never invent a timing, screenshot, or device result.
8. Screenshots remain real captures only from `flutter run -d chrome --web-port=8080` with Chrome focused and maximized; never fabricate or reuse an image.

## 10. Files and tests

Additive or extended within the existing architecture; no new dependency is added for performance.

```text
PERFORMANCE_OPTIMISATION.md
lib/services/performance/performance_probe.dart       # debug/profile only
lib/services/media/image_input_service.dart           # extended: single controller + releaseCamera()
lib/services/media/image_resize_service.dart          # extended: single-decode bounded resize
lib/services/recognition/local_inference_service.dart # extended: warm isolate + reused buffers
lib/repositories/discovery_repository.dart            # indexes + projected history query
lib/repositories/album_repository.dart                # indexed aggregate/reconciliation
lib/repositories/weekly_summary_repository.dart       # indexed week query
test/performance/image_resize_test.dart
test/performance/inference_isolate_test.dart
test/performance/asset_budget_test.dart
test/performance/query_plan_test.dart
test/performance/responsive_ui_test.dart
test/performance/camera_release_test.dart
test/performance/offline_acceptance_test.dart
```

## 11. Acceptance criteria

1. First interactive shell, frame timing, resize, inference, query, asset, and camera-release budgets in §2 are measured on the reference profile and real output is pasted; unmeasured targets stay marked “not verified yet”.
2. Image input uses one decode, one EXIF orientation pass, one 224×224 contain resize, and a separate ≤512 px preview; inference receives exactly 150,528 RGB `uint8` bytes.
3. Gallery input is capped where supported, camera uses a 720p-class preset, no full-resolution buffer is returned to UI/state, and temporary files/object URLs are removed on every exit path.
4. Model load and inference run off the UI isolate with one in-flight request; stale results are discarded; no automatic retry, queue, cached label, delegate swap, or remote fallback exists.
5. Warm/cold inference targets are met without changing confidence thresholds, allow-listed classes, supervision source, or any child-facing success/score copy.
6. All bundled assets satisfy the size caps or have an approved recorded exception; every asset still resolves by stable ID through `AssetManifestService` with a valid licence.
7. Drift hot-path indexes exist, query plans show no full-table scan for history/summary filters, album/history/summary meet the 1,000-record budget, and failed reads still show recovery cards rather than empty states.
8. History/long lists build only visible tiles; no build-time I/O, image decode, model load, or synchronous database call exists.
9. Camera controller is released on Close/Back/browser back/tab switch/app background/`Use this`/error/dispose; exactly one controller exists; language switching does not reinitialise it.
10. Core Android and Web flows work with the network disabled and match online results; no HTTP, runtime model/asset/font download, analytics, telemetry, or child-image upload occurs.
11. Performance data is debug/profile-only, memory-only, and never displayed as a score, timer, streak, reward, or learning claim.
12. Every optimisation preserves `CHILD_PRIVACY_SAFETY.md`, `ERROR_HANDLING.md`, accessibility, Tamil shaping, 48 dp targets, reduced motion, and the playful-discovery-over-drills rule.
13. The deterministic fakes/fixtures in `AUTOMATED_TESTING.md` cover resize buffer bounds, stale-result discard, camera-release paths, offline failure behaviour, and widget responsiveness without turning timings into child-facing scores or claimed device results.

Still pending before implementation: plan approval, the CurioCam remote URL, the missing Flutter/JDK/Android SDK/Python toolchain, a reference modest device for measurement, exact plugin version resolution, and fluent Tamil review sign-off.
