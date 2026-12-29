# CurioCam - Error Handling and Recovery

Spec only. **No Flutter/Dart code has been written.** This document defines how CurioCam handles camera denial, poor or unsupported images, model and heuristic failures, missing stories/assets/fonts, and local database errors. Every failure must offer an honest retry or a route back to the catalogue, and **no failure may fabricate a recognition result, label, story, fact, count, or success state**. It complements `CAMERA_INTERFACE.md`, `RECOGNITION_MODEL.md`, `RECOGNITION_UNCERTAINTY.md`, `STORY_DISCOVERY.md`, `ILLUSTRATION_LANGUAGE_SWITCHING.md`, `DESIGN_SYSTEM.md`, `ARCHITECTURE.md`, `COLLECTIBLE_ALBUM.md`, `DISCOVERY_HISTORY.md`, `WEEKLY_PARENT_SUMMARIES.md`, `CHILD_PRIVACY_SAFETY.md`, `IMPLEMENTATION_PLAN.md`, `PERFORMANCE_OPTIMISATION.md`, and `AUTOMATED_TESTING.md`.

## 1. Non-negotiable invariants

1. **Never fabricate.** An error, low confidence, ambiguity, non-allow-listed output, missing model, failed decode, or failed database call never produces a label, name, story, fact, confidence value, safety verdict, count, or “saved” message.
2. **Fail closed to `unknown`.** Every recognition failure returns `RecognitionResult(labelId: null, source: ...)` with public state `unknown`. No default item, previous result, cached guess, “closest match”, or generated content is substituted.
3. A failed image is never sent to another recogniser, a remote service, or a second “best guess” path. If local checks fail, the child gets Retry / Gallery / Catalogue.
4. Missing story content never borrows another label's story or invents placeholder sentences. Missing facts use the calm fallback in `FUN_FACT_ENGINE.md`; missing stories do not.
5. A database read failure never renders a genuine empty state or zero count. A database write failure never renders success or changes counts.
6. No stack trace, exception text, raw file path, model filename, device identifier, or technical code is shown to a child.
7. No error count, attempt counter, lockout, punishment, buzzer, shake, streak loss, or “try harder” pressure exists.
8. Every error card has at least two safe exits: **Try again** (where retry is meaningful) and **Browse catalogue**; permission errors use **Gallery** instead of a retry prompt. Close/Back is always reachable.
9. The adult-supervision note, active `LanguageMode`, and current tab stay unchanged by an error. Switching tabs never silently clears or invents a result.
10. No network request, upload, analytics event, or remote fallback occurs on any error path.
11. Performance pressure never changes an outcome: cancelled/stale requests are silent, slow inference is still allowed to finish honestly, and isolate/load/resource failures map to the existing `unknown`/recovery paths. No timeout “best guess”, delegate swap, cached label, or remote fallback is added (`PERFORMANCE_OPTIMISATION.md`).

## 2. Error model

### 2.1 `UiErrorState`

| Field | Type | Notes |
|---|---|---|
| `code` | `UiErrorCode` | Stable internal enum; never displayed |
| `messageKey` | `String` | l10n key with the exact child/parent-facing sentence |
| `origin` | `ErrorOrigin` | `camera`, `gallery`, `recognition`, `story`, `font`, `database`, `preferences` |
| `recoveryActions` | `List<RecoveryAction>` | Ordered; first is visually primary |
| `technicalReason` | `String?` | In-memory only for tests/developer diagnostics; never logged, persisted, or rendered |

`RecoveryAction`: `retry`, `useGallery`, `browseCatalogue`, `askGrownUp`, `continueAnyway`, `goBack`, `close`.

`ErrorPresentationService` maps typed internal failures to `UiErrorState` and strips exception details. Feature notifiers (`RecognitionState`, `StoryState`, `AlbumState`, `ParentState`, `AppState`) hold `UiErrorState? error` and expose `retry()`, `useGallery()`, and `browseCatalogue()` intents. Widgets receive the prepared state and callbacks only.

### 2.2 Standard recovery card

`RecoveryCard` is a pure widget with:

- a neutral illustration/icon (never a red/green verdict, skull, warning triangle, or “wrong” mark);
- one concrete sentence from l10n;
- primary and secondary actions as ≥48 dp buttons with icon **and** text;
- a combined `Semantics` label and a one-shot live-region announcement;
- **Browse catalogue** and Close/Back always present;
- no countdown, badge, score, percentage, or progress marker.

The `error` colour from `DESIGN_SYSTEM.md` is reserved for parent destructive confirmation, not child failure cards. Child failure cards use `secondaryContainer` with unchanged text contrast.

```text
failure detected
  → ErrorPresentationService maps to UiErrorState
  → feature state sets error, clears temp/pending result where safe
  → RecoveryCard renders message + actions
  ├─ Retry → re-run only the failed operation, with the same pending ID
  ├─ Gallery / Catalogue → discard temp image and pending result, navigate safely
  └─ Close/Back → return to prior safe surface, discard temp image
```

Retry is **user-initiated only**; there is no automatic retry loop. A second failure shows the same calm card again with no counter or escalating copy.

## 3. Camera and image input

Existing permission states in `CAMERA_INTERFACE.md` §5 remain authoritative. They are summarised here with their recovery actions and the additions for image quality.

| Failure | Internal code | Child-facing message (EN) | Actions | Data effect |
|---|---|---|---|---|
| Camera permission denied | `camera.denied` | “Camera is off. Ask a grown-up to turn it on, or choose a photo from the gallery.” | Use gallery, Browse catalogue, Close | No controller init, no prompt loop, no record |
| Camera restricted / unavailable | `camera.restricted`, `camera.unavailable` | “Camera isn't available here. Choose a photo instead.” | Use gallery, Browse catalogue, Close | No record |
| Controller failed to start | `camera.controllerError` | “The camera couldn't start. Try again or use a photo.” | Retry, Use gallery, Browse catalogue, Close | Dispose controller; no record |
| Gallery permission denied | `gallery.denied` | “Photos are off. Ask a grown-up, or look from the catalogue instead.” | Browse catalogue, Close | No picker re-prompt |
| Capture / gallery cancelled | `input.cancelled` | No card (silent no-op) | Return to previous state | Temp file absent; no state mutation |
| Blurry image | `image.blurry` | “That picture is a little blurry. Try again or use a photo.” | Retry, Use gallery, Browse catalogue, Close | Temp deleted; no inference, no label |
| Unsupported / corrupt / too-small image | `image.unsupported` | “This picture can't be used. Try another photo or choose from the catalogue.” | Retry, Use gallery, Browse catalogue, Close | Temp deleted; no inference, no label |
| Decode failed | `image.decodeFailed` | “This picture can't be used. Try another photo or choose from the catalogue.” | Retry, Use gallery, Browse catalogue, Close | Temp deleted; no inference, no label |

### 3.1 Blur and format checks

Before inference, `ImageInputService` decodes locally with the pure-Dart `image` package, honours EXIF orientation in memory, and runs deterministic checks:

1. Decode failure, unsupported container, or decoded edge `< 64 px` → `image.unsupported`.
2. Downscale to the model's 224×224 RGB buffer and compute a luminance Laplacian variance. Initial threshold: `< 60` → `image.blurry`. The threshold is calibrated in M3 against the six bundled reference images plus intentionally out-of-focus samples; any change requires updating `preprocess_test.dart`.
3. A blurry or unsupported image never reaches `RecognitionRepository`, never reaches the Web heuristic, and never produces a partial or “best guess” label.
4. The result-card preview is a separate ≤512 px buffer; a failed check yields no preview card.

## 4. Recognition failures

Public state stays `unknown`; the internal reason only selects honest copy. Existing label policy in `RECOGNITION_MODEL.md` and `RECOGNITION_UNCERTAINTY.md` remains unchanged.

| Failure | Internal code | Child-facing message (EN) | Actions | Result |
|---|---|---|---|---|
| Low confidence | `recognition.lowConfidence` | “I'm not sure yet. Try again, choose from the catalogue, or ask a grown-up.” | Try again, Catalogue, Ask a grown-up, Close | `labelId = null` |
| Ambiguous top two | `recognition.ambiguous` | Same as above | Same | `labelId = null` |
| Non-allow-listed class / face-person-like output | `recognition.notAllowed` | Same as above | Same | `labelId = null`; never named |
| `label.object.key.v1` | `recognition.notModelable` | Same as above | Catalogue, Ask a grown-up, Close | Manual-only; never guessed |
| Model file missing/corrupt | `recognition.modelLoadFailed` | “I couldn't check this photo. Try again or choose from the catalogue.” | Try again, Catalogue, Ask a grown-up, Close | `labelId = null`; no download |
| Tensor contract mismatch | `recognition.tensorMismatch` | Same as above | Same | `labelId = null`; fail closed |
| Inference exception | `recognition.inferenceFailed` | Same as above | Same | `labelId = null`; no remote fallback |
| Label map missing/duplicated | `recognition.labelMapMissing` | Same as above | Same | `labelId = null`; build/test also fails |
| Web heuristic failed | `recognition.heuristicFailed` | Same as above | Same | `labelId = null`; no server call |
| Recognition isolate/resource failure | `recognition.inferenceFailed` | Same as above | Same | `labelId = null`; no delegate swap, retry loop, or guess |
| Result became stale after exit/tab switch/background | none | No card; silent discard | None | No state mutation, no camera reopen, no error count |

Rules:

- No failure ever sets `labelId`, `storyId`, `factId`, a confidence value, or `supervision`. The grown-up note remains visible from bundled catalogue data only when a label was actually confirmed.
- Tensor assertions happen before inference. On mismatch, the repository returns `labelId = null`; exception text is swallowed by `ErrorPresentationService` and never shown.
- A failed recognition never reuses the previous successful `RecognitionResult`; each attempt has a fresh capture reference.
- Confidence thresholds are suggestion filters, not safety answers. A high score on a non-allow-listed class is still `unknown`.
- There is no fixed recognition timeout that returns a label. A genuinely slow result may finish; a cancelled/stale request is discarded silently even if the isolate later succeeds. Model warm-up and buffer reuse do not warm a previous label.

## 5. Missing stories, illustrations, and facts

| Failure | Internal code | Child-facing message (EN) | Actions | Data effect |
|---|---|---|---|---|
| Unknown/invalid `labelId` deep link | `story.labelMissing` | “I can't find that one. Browse the catalogue.” | Browse catalogue, Close | No record, no story |
| No `BilingualStory` for label | `story.missing` | “This story isn't here yet. Try again or browse the catalogue.” | Retry, Browse catalogue, Back/Close | No Save bar, no invented text |
| Fewer than two story pages | `story.pageMissing` | “This story isn't here yet. Try again or browse the catalogue.” | Retry, Browse catalogue, Back/Close | No partial story presented as complete |
| Illustration asset missing | `asset.illustrationMissing` | No blocking card; neutral placeholder art | Continue (text still readable) | Story/fact text unchanged |
| No verified fact | `fact.unverified` | Calm fallback card from `FUN_FACT_ENGINE.md` | None special | Not an error; no fake source |
| Parent source missing | `source.missing` | Hide **Open source** in Parent | None special | Selectable text remains if present |

Rules:

- A missing story disables **Save discovery**; viewing a broken placeholder must not create a `DiscoveryRecord`.
- A confirmed revisit from Album/History whose story is missing shows the same card; the existing record is not deleted and no new record is created.
- No story text is generated, translated on the fly, borrowed from another label, or rendered as a blank page.
- `AssetManifestService` resolves all IDs at build/test time. A runtime missing illustration is represented by `AccessibleImage`'s neutral placeholder per `ILLUSTRATION_LANGUAGE_SWITCHING.md`, never a broken-image icon or crash.

## 6. Missing fonts and text coverage

| Failure | Internal code | Child-facing message (EN) | Actions | Result |
|---|---|---|---|---|
| Bundled Tamil font asset missing/unloadable | `font.missing` | “Tamil text may look different on this device. You can still read it.” | Continue, Browse catalogue | Use `fontFamilyFallback` chain; text stays selectable and scalable |
| Glyph coverage check fails | `font.coverageMissing` | Same as above | Continue, Browse catalogue | Never replace Tamil with English or image text; keep Unicode text visible |

- `AppTheme` resolves the font family through `FontFallbackService` at startup. Widgets never import the service or hardcode a path.
- The neutral note appears once per session, not on every text run. No download/install prompt is shown.
- Build/test enforces that `Source-Code/assets/fonts/NotoSansTamil-Regular.ttf` and `OFL.txt` are registered and loadable (`asset_manifest_test.dart`, `tamil_text_shaping_test.dart`). Runtime fallback is only for a corrupted install; it must not mask a missing bundled font in CI.
- Tamil text is never rendered as an image and never switched to English because a font failed.

## 7. Database and preference errors

| Failure | Internal code | Child/parent-facing message (EN) | Actions | Data effect |
|---|---|---|---|---|
| DB open/migration failed at startup | `database.openFailed` | “Saved discoveries aren't available right now. Try again or browse the catalogue.” | Retry, Browse catalogue | Compiled catalogue still works; no fake empty state |
| Read failed (album/history/summary) | `database.readFailed` | “Saved discoveries aren't available right now. Try again or browse the catalogue.” | Retry, Browse catalogue | No zero counts, no “Nothing here yet” |
| Write failed on Save | `database.writeFailed` | “Couldn't save this one. Try again or browse the catalogue.” | Retry, Back to story, Browse catalogue | Transaction rolled back; no success; no count change |
| Corrupt/unreadable local data | `database.corrupt` | “Saved discoveries aren't available right now. Try again or browse the catalogue.” | Retry, Browse catalogue | Parent deletion remains available after gate; no remote call |
| Linked photo file missing | `media.fileMissing` | No child card; placeholder if ever rendered | None | Ignore idempotently; deletion tolerates missing file |
| Preference save failed | `preferences.writeFailed` | “This choice isn't saved yet. Try again.” | Retry, Close | In-memory value applies for session; no crash |

Rules:

- Retry after `database.writeFailed` reuses the same provisional `discoveryId` and payload. Retry is an **upsert**, so a second attempt cannot duplicate the record.
- Thumbnail files created during a failed save are deleted in the same rollback; a successful record with `photoAssetId = null` is preferable to a partial save.
- Weekly summaries are not upserted from failed reads. A failed read must not write an empty `week.*` row or zero out `uniqueLabelIds`, `categoryIds`, or revisit sets.
- Album, History, and Parent show a distinct `database.readFailed` card, not their normal empty states. Empty states are only for successful reads with zero rows.
- No app-initiated backup, cloud recovery, or remote deletion is attempted.

## 8. Accessibility and tone

- Message copy is concrete and calm: it names the next action, never blames the child, and never says “wrong”, “failed”, “try harder”, “unsafe”, or “danger”.
- Permission cards add a grown-up line only where relevant; they never claim to verify who tapped.
- Buttons are ≥48 dp with combined semantics labels; live-region announcements fire once per new error, not per rebuild.
- 2.0 text scaling, Tamil shaping, bundled art, and reduced motion follow `DESIGN_SYSTEM.md`.
- Safety note and language mode persist through every error card.

## 9. Files and copy keys

Additive only:

```text
ERROR_HANDLING.md
lib/models/common/ui_error.dart
lib/services/error/error_presentation_service.dart
lib/services/assets/font_fallback_service.dart
lib/widgets/common/recovery_card.dart
lib/l10n/strings_en.dart
lib/l10n/strings_ta.dart                         # fluentReviewPending
test/services/error/error_presentation_service_test.dart
test/widgets/common/recovery_card_test.dart
test/no_fabrication_test.dart
test/services/recognition/recognition_failure_paths_test.dart
test/widgets/recognition/unknown_label_test.dart
test/services/assets/font_fallback_test.dart
test/repositories/database_failure_test.dart
test/widgets/story/missing_story_test.dart
```

| Key | English |
|---|---|
| `error.retry` | Try again |
| `error.browseCatalogue` | Browse catalogue |
| `error.useGallery` | Use gallery instead |
| `error.close` | Close |
| `error.cameraDenied` | Camera is off. Ask a grown-up to turn it on, or choose a photo from the gallery. |
| `error.cameraUnavailable` | Camera isn't available here. Choose a photo instead. |
| `error.cameraController` | The camera couldn't start. Try again or use a photo. |
| `error.galleryDenied` | Photos are off. Ask a grown-up, or look from the catalogue instead. |
| `error.imageBlurry` | That picture is a little blurry. Try again or use a photo. |
| `error.imageUnsupported` | This picture can't be used. Try another photo or choose from the catalogue. |
| `error.recognitionFailed` | I couldn't check this photo. Try again or choose from the catalogue. |
| `error.storyMissing` | This story isn't here yet. Try again or browse the catalogue. |
| `error.labelMissing` | I can't find that one. Browse the catalogue. |
| `error.fontMissing` | Tamil text may look different on this device. You can still read it. |
| `error.databaseRead` | Saved discoveries aren't available right now. Try again or browse the catalogue. |
| `error.databaseWrite` | Couldn't save this one. Try again or browse the catalogue. |
| `error.preferencesWrite` | This choice isn't saved yet. Try again. |

Tamil strings are drafted with status `fluentReviewPending`; release is blocked until fluent sign-off.

## 10. Acceptance criteria

1. Camera denied/restricted/unavailable/controller-error states show the exact recovery copy, never nag, and always offer Gallery or Catalogue plus Close.
2. Cancelled capture or cancelled gallery pick is silent; no error card, no counter, no state mutation.
3. Blurry, unsupported, corrupt, and too-small images are rejected locally before inference; temp files are deleted and no label appears.
4. Model load, tensor mismatch, inference, label-map, and Web heuristic failures all return public `unknown` with `labelId = null`; no remote fallback, cached result, default item, or invented label exists.
5. Low-confidence, ambiguous, non-allow-listed, and key images never fabricate a name, story, fact, or confidence value.
6. Missing story/page shows the neutral card with no Save action; no text or art from another label is substituted. Missing fact remains the calm fallback, not an error.
7. Missing illustration shows a neutral placeholder while all text stays readable. Missing font shows one neutral note, uses the fallback chain, and never hides, translates, or rasterises Tamil text.
8. Database read failure shows a distinct error card rather than an empty state or zero counts; failed summary reads never upsert an empty week.
9. Database write failure rolls back, deletes any partial thumbnail, shows no success, and retry upserts the same provisional `discoveryId` without duplicating.
10. No stack trace, path, filename, device ID, technical code, analytics event, network call, or log is produced by any error path (`CHILD_PRIVACY_SAFETY.md`).
11. No error introduces a score, streak, timer, badge, reward, or competition mechanic.
12. All recovery cards have ≥48 dp labelled actions, 2.0 scaling, safe contrast, one-shot semantics announcements, and preserved language mode/safety note.
13. Tests cover every row in §3–§7, plus a dedicated no-fabrication suite asserting `labelId == null`, no written row, and no share/upload call on each failure.
14. Isolate/resource failures and stale/cancelled results add no label, error count, automatic retry, camera reopen, network call, or success state; offline failure behaviour matches online failure behaviour (`PERFORMANCE_OPTIMISATION.md`).
15. `AUTOMATED_TESTING.md` §6 canonical unknown-source cases assert `labelId == null`, no story/fact/confidence/count/success, no saved row, and no network/upload call for low confidence, ambiguity, non-allow-listed/person-like/key outputs, model/tensor/isolate/web-heuristic failures, and invalid deep links.

Still pending before implementation: plan approval, the CurioCam remote URL, the missing Flutter/JDK/Android SDK/Python toolchain, exact plugin version resolution, and fluent Tamil review sign-off.
