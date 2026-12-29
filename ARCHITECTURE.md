# CurioCam - Project Architecture

This document defines the layer boundaries and the stable identity model for the Flutter/Dart app. It complements `IMPLEMENTATION_PLAN.md`, `COLLECTIBLE_ALBUM.md`, `DISCOVERY_HISTORY.md`, `WEEKLY_PARENT_SUMMARIES.md`, `PARENT_AREA.md`, `READ_ALOUD.md`, `CHILD_PRIVACY_SAFETY.md`, `ERROR_HANDLING.md`, `PERFORMANCE_OPTIMISATION.md`, and `AUTOMATED_TESTING.md`. **No app code has been written.** The four required top-level folders (`Source-Code/`, `setup/`, `apk/`, `assets/`) and the single-copy `setup/` agent layout remain unchanged.

## 1. Layer boundaries

| Layer | Folder | Responsibility | May call | Must not |
|---|---|---|---|---|
| **Screens** | `lib/screens/<feature>/` | Compose widgets, handle routing, read/watch state, respond to user gestures | State layer, theme/l10n helpers | Import services or repositories directly; contain business rules |
| **Widgets** | `lib/widgets/<feature>/` | Reusable, pure UI pieces receiving all data via constructor | Models, theme, l10n | Import screens, services, repositories, or state |
| **Models** | `lib/models/` | Immutable data classes, enums, ID value types, JSON/DB mapping | Dart core only | Import Flutter UI, services, repositories, state |
| **Services** | `lib/services/` | Stateless technical capabilities: inference, image processing, text selection, week bucketing, asset lookup | Models, other services, Flutter plugins | Import repositories or state; make persistence decisions |
| **Repositories** | `lib/repositories/` | Own data access and mapping; expose async APIs to state | Services, models, drift DB, shared_preferences | Import screens/widgets/state; contain UI logic |
| **State** | `lib/state/` | `ChangeNotifier` holders; orchestrate repositories/services; expose UI-ready state | Repositories, services, models | Import screens/widgets; write directly to DB |
| **Assets** | `Source-Code/assets/` | Static images, illustrations, model, font, reference thumbnails | Referenced only by ID through `AssetManifestService` | Be referenced by raw path from screens/widgets |

Dependency direction is strictly **screens → state → repositories → services → models**. Widgets are consumed by screens and never reach downward. No layer imports upward.

## 2. Folder structure

```text
Source-Code/
  assets/
    models/catalogue_v1.tflite
    reference/cup_01_v1.jpg, ball_01_v1.jpg, ...
    illustrations/cup_card_v1.png, ..., album_empty_v1.png, LICENSES.md
    fonts/NotoSansTamil-Regular.ttf, OFL.txt
    # No audio assets: read-aloud uses installed device voices only (READ_ALOUD.md)
  lib/
    main.dart
    app/
      router.dart
      service_locator.dart
      theme/app_theme.dart
      l10n/strings_en.dart
      l10n/strings_ta.dart
    screens/
      home/home_screen.dart
      discover/discover_screen.dart
      recognition/recognition_screen.dart
      story/story_screen.dart
      album/album_screen.dart
      album/history_screen.dart
      parent/parent_screen.dart
      parent/weekly_summary_detail_screen.dart
      parent/parent_preferences_screen.dart
      parent/reminder_settings_screen.dart
      parent/data_deletion_screen.dart
      parent/adult_gate_screen.dart
    widgets/
      common/playful_button.dart
      common/bilingual_text.dart
      common/recovery_card.dart
      common/language_switch.dart
      common/accessible_image.dart
      common/bottom_nav.dart
      discover/discovery_card.dart
      discover/category_filter.dart
      recognition/recognition_result_card.dart
      story/story_page_view.dart
      story/fun_fact_card.dart
      album/album_group.dart
      album/album_entry_tile.dart
      album/album_empty_state.dart
      album/history_view_switch.dart
      album/history_filter_bar.dart
      album/history_date_header.dart
      album/history_entry_tile.dart
      album/history_empty_state.dart
      parent/weekly_summary_card.dart
      parent/summary_date_range.dart
      parent/summary_notice.dart
      parent/unique_discoveries_list.dart
      parent/categories_explored_row.dart
      parent/revisited_stories_list.dart
      parent/summary_photo_line.dart
      parent/summary_export_button.dart
      parent/adult_gate_dialog.dart
      parent/reminder_setting_row.dart
      parent/deletion_scope_list.dart
      parent/external_source_button.dart
      parent/share_summary_button.dart
      parent/share_consent_sheet.dart
      speech/read_aloud_bar.dart
      speech/voice_unavailable_note.dart
    models/
      common/ids.dart
      common/enums.dart
      common/ui_error.dart
      catalog/object_label.dart
      catalog/bilingual_story.dart
      catalog/story_page.dart
      catalog/fun_fact.dart
      catalog/illustration.dart
      records/discovery_record.dart
      records/collection_entry.dart
      records/discovery_history_entry.dart
      records/weekly_summary.dart
      media/photo_asset.dart
      navigation/story_open_intent.dart
      recognition/recognition_result.dart
      parent/adult_gate_token.dart
      parent/gated_action.dart
      parent/parental_consent.dart
      parent/reminder_settings.dart
      parent/deletion_scope.dart
      speech/speakable_block.dart
      speech/speech_language.dart
      speech/read_aloud_status.dart
      speech/voice_availability.dart
    services/
      assets/asset_manifest_service.dart
      assets/font_fallback_service.dart
      error/error_presentation_service.dart
      performance/performance_probe.dart          # debug/profile only, never telemetry
      recognition/local_inference_service.dart
      recognition/heuristic_match_service.dart
      media/image_input_service.dart              # single camera controller + releaseCamera()
      media/image_resize_service.dart             # single-decode bounded resize
      media/image_storage_service.dart
      media/photo_retention_service.dart
      album/count_reconciliation_service.dart
      text/bilingual_text_service.dart
      time/week_bucket_service.dart
      summary/weekly_summary_service.dart
      parent/adult_gate_service.dart
      parent/parental_consent_service.dart
      parent/reminder_service.dart
      parent/data_deletion_service.dart
      speech/read_aloud_service.dart
    repositories/
      catalog_repository.dart
      recognition_repository.dart
      discovery_repository.dart        # latestByLabel + watchHistory
      album_repository.dart
      weekly_summary_repository.dart
      settings_repository.dart         # shared_preferences: language, theme, motion, photo, reminders, read-aloud
    state/
      app_state.dart
      home_state.dart
      catalog_state.dart
      recognition_state.dart
      story_state.dart
      album_state.dart                 # groups + history filter/entries
      parent_state.dart
      adult_gate_state.dart
      share_consent_state.dart
      read_aloud_state.dart
  test/
    fixtures/                          # catalogue, recognition score vectors, local dates
    fakes/                             # interpreter, DB, files, settings, clock, TTS, navigator
    models/
    services/
    repositories/
    state/
    widgets/
    privacy/
    performance/
    app_smoke_test.dart
```

Test doubles are injected at the repository/service boundary: `FakeInterpreter`, `FakeDriftDatabase`, `FakeFileSystem`, `FakeSettings`, `FakeClock`, `FakeTts`, and `FakeNavigatorObserver` live under `test/fakes/`, while deterministic catalogue/score/date cases live under `test/fixtures/`. Widget tests pump real pure widgets with fake notifiers; they never open plugin channels, call the network, read a real child image, or fabricate a screenshot/golden. The canonical cases are specified in `AUTOMATED_TESTING.md`.

`Source-Code/assets/` is for app-bundled resources. The repository-root `assets/screenshots/` remains for documentation screenshots only.

## 3. Stable ID specification

### Rules

1. IDs are **opaque, immutable strings**; never derive them from a translated name, a file path, or a timestamp alone.
2. Content IDs are lowercase ASCII, dot-separated, hyphenated slugs, with an explicit `.vN` suffix.
3. Runtime record IDs are generated with `uuid.v7()` (monotonic, time-sortable) from `uuid: ^4.7.0`, prefixed by entity type.
4. IDs are never reused. A content change increments `vN`; a retired item is tombstoned, not deleted from the ID namespace.
5. Relationships are stored as **ID references**, not embedded display text.

### Content IDs (hand-authored, bundled)

| Entity | ID format | Example |
|---|---|---|
| Object label | `label.{category}.{slug}.v{n}` | `label.object.cup.v1`, `label.animal.cat.v1` |
| Bilingual story | `story.{slug}.v{n}` | `story.cup.v1` |
| Story page | `page.{slug}.{nn}.v{n}` | `page.cup.01.v1` |
| Fun fact | `fact.{slug}.{nn}.v{n}` | `fact.cup.01.v1` |
| Illustration | `illus.{slug}.{role}.v{n}` | `illus.cup.card.v1`, `illus.cup.story-01.v1` |
| Reference image (fallback matcher) | `ref.{slug}.{nn}.v{n}` | `ref.cup.01.v1` |
| Recognition model | `model.catalogue.v{n}` | `model.catalogue.v1` |

`category` is `object` or `animal`. `slug` is the lowercase ASCII English name (`cup`, `ball`, `key`, `cat`, `dog`, `bird`). Tamil text is a field, never part of an ID.

### Runtime IDs (generated locally)

| Entity | ID format | Example |
|---|---|---|
| Discovery record | `disc.{uuidv7}` | `disc.019fcd85-9fb3-7488-a625-f7a830c2dcf7` |
| Optional photo | `photo.{uuidv7}` | `photo.019fcd85-9fb4-7b12-9100-1a2b3c4d5e6f` |
| Weekly summary | `week.{iso-year}-W{iso-week}` | `week.2026-W52` |
| Summary export | `export.{weekId}.{uuidv7}` | `export.week.2026-W52.019fcd86-...` |

`week.*` IDs are **deterministic**: regenerating a summary for the same ISO week updates the same row instead of creating a duplicate. The ISO week is zero-padded to two digits (`W01`–`W53`); ISO week starts Monday in the device local timezone.

## 4. Domain entities

### ObjectLabel

| Field | Type | Notes |
|---|---|---|
| `id` | `LabelId` | `label.{category}.{slug}.v{n}` |
| `category` | `DiscoveryCategory` | `object` / `animal`; drives History filters |
| `supervision` | `SupervisionLevel` | `everyday` / `adultSupervise`; never derived from confidence |
| `adultNoteEn`, `adultNoteTa` | `String?` | Grown-up note for supervised labels |
| `nameEn` | `String` | e.g. `Cup` |
| `nameTa` | `String` | e.g. `கோப்பை` |
| `storyId` | `StoryId` | Reference to one bilingual story |
| `factIds` | `List<FactId>` | 2 facts per label |
| `illustrationIds` | `List<IllustrationId>` | card + story images |
| `referenceIds` | `List<ReferenceId>` | images used by heuristic matcher |
| `colorSeed` | `int` | Drives playful card colour |

### BilingualStory / StoryPage

| Field | Type | Notes |
|---|---|---|
| `BilingualStory.id` | `StoryId` | `story.{slug}.v{n}` |
| `BilingualStory.labelId` | `LabelId` | Owning object label |
| `BilingualStory.pageIds` | `List<PageId>` | Exactly two ordered pages |
| `StoryPage.id` | `PageId` | `page.{slug}.{nn}.v{n}` |
| `StoryPage.textEn` | `String` | English story text |
| `StoryPage.textTa` | `String` | Tamil story text |
| `StoryPage.illustrationId` | `IllustrationId` | Referenced asset |
| `StoryPage.audioId` | `String?` | Optional narration asset ID |

Language selection is a **render-time concern** handled by `BilingualTextService`; the story itself always carries both languages.

### FunFact

| Field | Type | Notes |
|---|---|---|
| `id` | `FactId` | `fact.{slug}.{nn}.v{n}` |
| `labelId` | `LabelId` | Parent object label |
| `textEn` | `String` | English fact |
| `textTa` | `String` | Tamil fact |

### Illustration

| Field | Type | Notes |
|---|---|---|
| `id` | `IllustrationId` | `illus.{slug}.{role}.v{n}` |
| `assetPath` | `String` | Bundled path, resolved once via `AssetManifestService` |
| `role` | `String` | `card`, `story-01`, ... |
| `width`, `height` | `int` | Intrinsic size for layout |
| `licence` | `String` | Licence identifier (e.g. `OFL`, self-authored) |

### DiscoveryRecord

| Field | Type | Notes |
|---|---|---|
| `id` | `DiscoveryId` | `disc.{uuidv7}`, created once per confirmed save |
| `labelId` | `LabelId` | Always non-null and supported; unknown is never saved |
| `source` | `DiscoverySource` | `recognition` or `manual` only |
| `confirmedAt` | `DateTime` | UTC timestamp of explicit confirmation |
| `localDate` | `String` | `YYYY-MM-DD` in device timezone at confirmation |
| `languageMode` | `LanguageMode` | `en`, `ta`, `en-ta`, `ta-en` at save time |
| `photoAssetId` | `String?` | `null` by default; only set with parent opt-in |
| `weekId` | `WeekId` | Derived via `WeekBucketService` for Parent summaries |

`confidence` and `childTag` are not persisted. See `COLLECTIBLE_ALBUM.md`.

### CollectionEntry

| Field | Type | Notes |
|---|---|---|
| `labelId` | `LabelId` | Primary key |
| `count` | `int` | Confirmed record count for this label |
| `firstLocalDate` | `String` | Oldest confirmed local date |
| `lastLocalDate` | `String` | Newest confirmed local date |
| `latestDiscoveryId` | `DiscoveryId` | Reopens the story from the album |
| `updatedAt` | `DateTime` | UTC write time |

### DiscoveryHistoryEntry (view model)

| Field | Type | Notes |
|---|---|---|
| `discoveryId` | `DiscoveryId` | Exact confirmed record shown |
| `labelId` | `LabelId` | Resolves the bundled `ObjectLabel` |
| `source` | `DiscoverySource` | `recognition` or `manual` |
| `confirmedAt`, `localDate` | `DateTime`, `String` | UTC sort key and saved local display date |
| `category` | `DiscoveryCategory` | From `ObjectLabel`; drives history filters |
| `nameEn`, `nameTa` | `String` | From `ObjectLabel`; rendered by active mode |
| `cardIllustrationId` | `IllustrationId` | Bundled card art only; never a user photo |
| `isRepeat` | `bool` | Derived from earlier records; no stored count |
| `storyId` | `StoryId` | Passed through `StoryOpenIntent` for revisits |

Defined in `DISCOVERY_HISTORY.md`. It is projected by `DiscoveryRepository.watchHistory` and is never persisted as a new row.

### WeeklySummary

| Field | Type | Notes |
|---|---|---|
| `id` | `WeekId` | `week.{iso-year}-W{iso-week}`, deterministic |
| `periodStartLocalDate`, `periodEndLocalDate` | `String` | Inclusive Monday/Sunday `YYYY-MM-DD` in device-local dates |
| `discoveryIds` | `List<DiscoveryId>` | All confirmed records in the week; reconciliation only |
| `uniqueLabelIds` | `List<LabelId>` | Distinct labels; drives “Unique discoveries” |
| `categoryIds` | `List<DiscoveryCategory>` | Distinct categories of the unique labels; order `object`, `animal` |
| `storyIdsRead` | `Set<StoryId>` | Unique stories opened that week from any origin |
| `revisitedStoryIds` | `Set<StoryId>` | Subset opened from `album`, `albumHistory`, or `home` |
| `photoCount` | `int` | Opted-in local thumbnails only; never a learning signal |
| `generatedAt` | `DateTime` | UTC |
| `version` | `int` | Bump when summary format changes |

No `score`, `rank`, `streak`, `points`, `suggestedLabelId`, `ability`, or `mastery` field exists anywhere in the model layer. See `WEEKLY_PARENT_SUMMARIES.md`.

### RecognitionResult (transient)

| Field | Type | Notes |
|---|---|---|
| `labelId` | `LabelId?` | `null` means “not in catalogue” |
| `confidence` | `double` | 0.0-1.0 |
| `source` | `RecognitionSource` | `tflite`, `heuristic`, `manual` |

This model is never persisted directly; repositories convert it into a `DiscoveryRecord`.

### StoryOpenIntent (transient)

| Field | Type | Notes |
|---|---|---|
| `labelId` | `LabelId` | Route path value |
| `discoveryId` | `DiscoveryId?` | Null only for catalogue preview |
| `initialSection` | `StorySection` | `story` or `fact`; no language value |
| `origin` | `StoryOrigin` | `explore`, `recognition`, `album`, `albumHistory`, `home`; revisit origins also feed `WeeklySummary.revisitedStoryIds` |
| `returnRoute` | `String?` | `/album/history` for history revisits; `null` otherwise |

Used by navigation state only. It never adds a discovery record or a revisit counter.

## 5. Layer contracts and data flow

### Catalog flow (read-only, bundled)

`CatalogRepository` builds labels/stories/facts/illustrations from compiled Dart catalog data plus `AssetManifestService`. `CatalogState` exposes them to `DiscoverScreen` and `StoryScreen`. No database and no network are involved.

### Recognition flow

`RecognitionScreen` → `RecognitionState.captureOrPick()` → `RecognitionRepository.recognise(imageBytes)` → `LocalInferenceService` (`flutter_litert`) or `HeuristicMatchService` (`image`) → `RecognitionResult` → state updates UI. On `unknown`, the UI offers a manual catalogue pick. Only after the user confirms does state call `DiscoveryRepository.add(...)` to persist a `DiscoveryRecord`.

### Albums flow

`AlbumRepository` reads `CollectionEntry` rows (reconciled from `DiscoveryRecord`) and groups by `ObjectLabel.category` → Objects / Animals. `AlbumState` exposes group lists and empty state. `AlbumsScreen` renders `AlbumGroup` / `AlbumEntryTile`; tapping an aggregate entry opens `/explore/story/:labelId` with `latestDiscoveryId`. The **History** view calls `DiscoveryRepository.watchHistory(filter)`, which projects one `DiscoveryHistoryEntry` per confirmed `DiscoveryRecord` ordered by `confirmedAt DESC, id DESC`. `HistoryEntryTile` actions emit `StoryOpenIntent` with `initialSection = story | fact`; Back restores `/album/history`. Photos are absent by default and never loaded in history per `COLLECTIBLE_ALBUM.md` and `DISCOVERY_HISTORY.md`. No per-child scores, ranking, or completion meters are computed.

### Parent summary flow

`ParentScreen` → `ParentState.refreshSummary(weekId)` → `WeeklySummaryRepository.build(weekId)` → `WeeklySummaryService` reads that week's `DiscoveryRecord`s via `DiscoveryRepository`, derives `uniqueLabelIds` and `categoryIds`, merges the existing `storyIdsRead` / `revisitedStoryIds` sets, and upserts one deterministic `week.*` row → `WeeklySummaryCard` / `WeeklySummaryDetailScreen` render the Monday–Sunday local range, unique discoveries, categories explored, and revisited stories with EN/Tamil copy. `StoryState.openFor` calls `WeeklySummaryRepository.markStoryOpened(weekId, storyId, origin)`; revisit origins add to `revisitedStoryIds` without a frequency counter. Export creates `export.*` ID and writes a local text/PNG file via `ImageStorageService`. No assessment language or next-discovery suggestion is produced. See `WEEKLY_PARENT_SUMMARIES.md`.

### Parent area flow

`ParentNavigator` hosts the read-only weekly summary and preference screens. Parent preferences write one persisted `LanguageMode` shared with the child toggle; `SettingsRepository` owns language, theme, reduced motion, photo retention, and optional reminders. Reminders are off by default and saved locally by `ReminderService` only after the `scheduleReminder` gate. External source links require a single-use, target-bound `AdultGateToken` from `AdultGateService` before `url_launcher`. Summary sharing requires **both** that gate token and a separate memory-only `ParentalConsent` from `ParentalConsentService`, bound to the same week target and the exact locally generated payload fingerprint; the caller re-checks action, target, payload, `used`, and the two-minute expiry before invoking `share_plus`. Data deletion lists its local scope, requires both the `deleteData` gate and a second explicit confirmation, then deletes Drift rows and local files through repositories. The gate is deliberate friction, never authentication or a persistent parent mode; consent is informed permission for one payload, not identity verification. See `PARENT_AREA.md` and `CHILD_PRIVACY_SAFETY.md`.

### Performance and camera lifecycle flow

`ImageInputService` is the sole owner of the camera controller and `releaseCamera()`. It captures/picks once, decodes and resizes in a background isolate through `ImageResizeService`, and returns only the 150,528-byte inference buffer plus a ≤512 px preview. On `Use this` it releases the controller **before** `RecognitionRepository` dispatches to the warm `LocalInferenceService` isolate; the isolate reuses the interpreter and output buffer, allows one in-flight request, and ignores stale request IDs. Close/Back/browser back, tab switch away from Explore, app pause/inactive/detached, permission loss, error, and dispose all call the same idempotent cleanup. Language switching does not reinitialise the camera. `PerformanceProbe` records debug/profile timings in memory only; it is not telemetry or a child metric. See `PERFORMANCE_OPTIMISATION.md`.

### Error and recovery flow

Typed failures from camera, image decode, inference, catalogue/story lookup, font loading, and Drift repositories are mapped by `ErrorPresentationService` into an immutable `UiErrorState` with a stable `UiErrorCode`, an l10n message key, and ordered `RecoveryAction`s. The relevant notifier exposes `error`, `retry()`, `useGallery()`, and `browseCatalogue()`; `RecoveryCard` is pure UI and receives callbacks only. Every failure clears the temp image/pending result where safe, never invents a label or count, and offers Retry/Gallery/Browse catalogue plus Close. Database write retry reuses the same provisional `discoveryId` as an upsert; failed reads never upsert an empty `week.*` row. See `ERROR_HANDLING.md`.

### Privacy and consent flow

Camera/gallery bytes move only `ImageInputService` → local resize → `RecognitionRepository` → bundled model/heuristic → allow-listed `LabelId` or `unknown`; no network client, face detector, or location reader is in the path. Save writes `photoAssetId = null` unless parent opt-in created a metadata-stripped ≤512 px local thumbnail. No child-facing surface can call `share_plus`. Parent sharing requires `ShareConsentState` + `AdultGateState` agreement before the OS handoff; `url_launcher` is used only for curated source links after the leaving notice and gate. See `CHILD_PRIVACY_SAFETY.md`.

### Read-aloud flow

A `SpeakableBlock` carries the exact rendered story-page or fact text plus its own `en`/`ta` language. `ReadAloudState` → `ReadAloudService` resolves an offline device voice (`en*` or `ta*`, rejecting Android `network_required` voices), then handles Play/Pause/Stop through a single app-wide `FlutterTts` instance with real completion callbacks. Tamil with no voice yields `voiceUnavailable` and a neutral note; no English substitution or download occurs. Speech stops on exit, tab switch, background, or `LanguageMode` change. Text is never hidden or gated by audio. Pause is hidden on Android API 24/25. See `READ_ALOUD.md`.

## 6. State ownership

State uses Flutter's built-in `ChangeNotifier` plus `InheritedNotifier`; **no extra state-management package is required** and Web remains fully supported. A small `ServiceLocator` in `app/service_locator.dart` is initialised in `main()` before `runApp()` and injects repositories/services into notifiers.

| Notifier | Exposes | Calls |
|---|---|---|
| `AppState` | root notifier, service references | `ServiceLocator` |
| `CatalogState` | labels, current category filter, loading state | `CatalogRepository` |
| `RecognitionState` | status, `RecognitionResult`, picked image, camera status, temp reference, request ID, `UiErrorState?` | `RecognitionRepository`, `ImageInputService.releaseCamera()` |
| `StoryState` | current `labelId`, page index, `LanguageMode`, `StoryOpenIntent` | `CatalogRepository`, `BilingualTextService`, `WeeklySummaryRepository` |
| `AlbumState` | grouped album entries, history filter + ordered entries, empty states | `AlbumRepository`, `DiscoveryRepository` |
| `ParentState` | current + stored `WeeklySummary` rows, theme mode, language mode, reminder settings, deletion status | `WeeklySummaryRepository`, `SettingsRepository`, `ReminderService`, `DataDeletionService` |
| `AdultGateState` | pending `GatedAction`, target, single-use `AdultGateToken`, gate status | `AdultGateService` |
| `ShareConsentState` | pending `ParentalConsent`, payload fingerprint, consent status | `ParentalConsentService` |
| `ReadAloudState` | `status`, `activeBlockId`, `speechLanguage`, `voiceAvailable`, `supportsPause` | `ReadAloudService` |

Screens listen with `Consumer`/`InheritedNotifier` equivalents built on `AnimatedBuilder`/`ValueListenableBuilder`; widgets remain stateless where possible. `RecognitionState`, `StoryState`, `AlbumState`, `ParentState`, and `AppState` each expose `UiErrorState? error`; no separate global error notifier is added. `technicalReason` is memory-only and never rendered, logged, or persisted.

## 7. Persistence and asset mapping

- **Compiled catalogue:** labels, stories, facts and ID relationships live in `lib/models/catalog/` and `lib/repositories/catalog_repository.dart` as Dart constants. They are read-only and ship offline.
- **Drift tables:** `discovery_records`, `collection_entries`, `weekly_summaries`, and optional `photo_assets`. History is a query view over `discovery_records`; there is no per-open history table. Story revisits are unique ID sets on `weekly_summaries`, not a frequency counter. Generated via `drift_dev` + `build_runner`. Failed reads render a distinct error card, never an empty state or zero counts; failed writes roll back and retry as an upsert of the same provisional `discoveryId` (`ERROR_HANDLING.md`). Versioned indexes cover history order, `(label_id, confirmed_at DESC, id DESC)`, `week_id`, `local_date`, and the primary keys; hot queries project explicit columns and use one in-memory catalogue map rather than N+1 lookups (`PERFORMANCE_OPTIMISATION.md`).
- **Settings:** `shared_preferences` stores `LanguageMode`, `ThemeMode`, reduced-motion/photo-retention flags, reminder settings, off-by-default read-aloud and slower-speech flags, and the last-opened label ID. `HistoryCategoryFilter` is session state and is not persisted or routed. `AdultGateToken` and `ParentalConsent` are memory-only, single-use, and never persisted; no audio, transcript, read-aloud metric, location, face data, device ID, or analytics event is stored.
- **Assets:** `AssetManifestService` owns the map from stable asset IDs to bundled paths, e.g.:

```dart
const assetManifest = {
  'model.catalogue.v1': 'assets/models/catalogue_v1.tflite',
  'illus.cup.card.v1': 'assets/illustrations/cup_card_v1.png',
  'ref.cup.01.v1': 'assets/reference/cup_01_v1.jpg',
};
```

Every asset path is registered in `pubspec.yaml`. Screens and widgets receive resolved IDs/paths from state; they never contain literal asset strings. Asset size caps, pixel caps, licence checks, and demand-driven decoding are enforced by `asset_budget_test.dart` and `AssetManifestService`; no runtime download exists (`PERFORMANCE_OPTIMISATION.md`).

## 8. Dependency impact

The previously selected dependency set is unchanged except for these additions:

| Package | Version | Purpose |
|---|---|---|
| `uuid` | `^4.7.0` | RFC 9562 v7 monotonic IDs for `disc.*`, `photo.*`, `export.*`; MIT, works on Web and Android |
| `drift_dev` | dev, compatible with `drift ^2.36.0` | Code generation for drift tables |
| `build_runner` | dev, latest compatible | Runs drift code generation |
| `url_launcher` | resolve with `pub get` | Parent-gated curated source links only; no app-side network fetch |
| `share_plus` | resolve with `pub get` | Parent-gated OS/Web share sheet for neutral summary text/PNG |
| `flutter_local_notifications` | resolve with `pub get` | Optional parent-controlled local reminders only; no push/cloud |
| `flutter_tts` | `^4.2.5` (confirm with `pub get`) | Off-by-default device-voice read-aloud for story/fact text; MIT, no cloud or model download |

`url_launcher` and `flutter_local_notifications` latest releases require a higher Dart/Flutter floor than `>=3.10.0`; pin compatible versions or bump the floor deliberately. `flutter_tts` 4.2.5 accepts Dart `>=3.4.0`, so it is compatible. See `PARENT_AREA.md` §10 and `READ_ALOUD.md` §10.

State management adds **no package**: `ChangeNotifier` + `InheritedNotifier` are Flutter SDK primitives. `flutter_riverpod` was evaluated but not selected, to keep the Web build dependency-free and avoid an extra state framework.

Forbidden by `CHILD_PRIVACY_SAFETY.md`: HTTP/network clients, analytics/crash-reporting SDKs, ads, tracking/cookie SDKs, geolocation plugins, contacts/microphone plugins, face/person detection, biometric/local-auth, cloud AI/vision, and model/voice download packages. `camera`, `image_picker`, `image`, `flutter_litert`, `drift`, `shared_preferences`, `path_provider`, `uuid`, `url_launcher`, `share_plus`, `flutter_local_notifications`, and `flutter_tts` are the only plugin categories in scope.

## 9. Architecture invariants (acceptance checks)

1. Every user-visible entity exposes an immutable `id`.
2. No screen or widget imports a service or repository.
3. No widget contains a raw asset path or a literal Tamil/English string; text comes from l10n files through `BilingualTextService`.
4. Recognition never writes to the database; only repositories persist records.
5. `week.*` IDs are deterministic for an ISO week; rebuilding a summary does not duplicate rows.
6. No model contains `score`, `points`, `rank`, `streak`, `leaderboard`, `ability`, `mastery`, or `suggestedLabelId`.
7. The single-copy `setup/` agent and keylogger layout is untouched; no root duplicate is introduced.
8. All bundled assets are reachable only through `AssetManifestService` IDs.
9. Every history row maps one-to-one to a confirmed `DiscoveryRecord`; repeats are separate rows and no per-open history table exists.
10. History category filters and language mode never appear in a route or deep link.
11. `StoryOpenIntent` never creates a discovery record, score, streak, or frequency counter; it only updates idempotent weekly story ID sets.
12. Weekly summaries derive unique discoveries and categories only from that week's confirmed records.
13. Weekly summaries explain their local Monday–Sunday date range and contain no intelligence, learning, ability, or progress claims.
14. Rebuilding a `week.*` row preserves actual story-open sets and never invents activity.
15. External links and sharing are unreachable without a single-use, target-bound, expiring `AdultGateToken`; the token is memory-only and never grants persistent parent mode.
16. Gate copy makes no security or authentication claim; child-facing Explore, Album, and story surfaces are never gated.
17. Parent language preference and the child toggle write one persisted `LanguageMode`; language is never a route argument.
18. Reminders are off by default and local-only; data deletion requires gate plus second confirmation and removes local rows/files idempotently. See `PARENT_AREA.md`.
19. Read-aloud is off by default, uses only offline device voices, and speaks the exact rendered text with a matching `en`/`ta` voice.
20. Missing Tamil voices are reported neutrally with text still readable; no English substitution, download prompt, or audio-gated content exists.
21. No audio, transcript, listening time, or read-aloud metric is persisted, and speech stops on exit, background, or language change. See `READ_ALOUD.md`.
22. No account, profile, location, face data, device ID, analytics, ad, tracker, or network client exists; all app data and images stay on-device.
23. Recognition is allow-list-only; any non-allow-listed or face/person-like output becomes `unknown` and is never stored or shown.
24. `photoAssetId` is `null` by default; retained thumbnails are ≤512 px, metadata-stripped, local-only, and deletable. No child image is uploaded or shared.
25. No child-facing surface calls `share_plus`. Sharing requires fresh `ParentalConsent` plus a target/payload-bound `AdultGateToken`; consent is memory-only and never persistent.
26. Shared payloads and exports contain no photo, EXIF, child tag, location, device identifier, or assessment language.
27. External links are curated, parent-only, preceded by a leaving notice, and never fetched by the app. Web loads no third-party assets and never requests geolocation.
28. Full local deletion removes rows/files idempotently, restores empty states, and makes no remote call. See `CHILD_PRIVACY_SAFETY.md`.
29. No failure fabricates a label, story, fact, confidence, count, or success; every recognition failure yields `labelId = null` and public `unknown`.
30. Failed image/model/story/font/database paths expose a `UiErrorState` with Retry/Gallery/Browse catalogue and Close, never an exception, stack trace, technical path, or automatic retry loop.
31. Blurry, unsupported, and corrupt images are rejected locally before inference; no remote or cached-guess fallback exists.
32. Missing story content never borrows another label's story; missing facts stay the calm fallback; missing fonts keep Tamil text visible and selectable.
33. Database read failures never render empty states or zero counts; write failures roll back, delete partial files, and retry by upserting the same provisional ID. See `ERROR_HANDLING.md`.
34. Decode, resize, blur check, model load, inference, and non-trivial database work never run inside `build()`; long lists build visible tiles only.
35. One decode/orientation/resize pass produces the exact 224×224 RGB buffer plus a separate ≤512 px preview; no full-resolution buffer or raw path escapes `ImageInputService`.
36. Model/interpreter and label map are loaded once in a background isolate and reused; one request is in flight, stale results are discarded, and no delegate, download, queue, or cached label is introduced.
37. Drift hot paths use versioned indexes and projected queries; no N+1 catalogue lookup or full-table scan exists for History, Album, or weekly summaries.
38. The camera controller is single-owned and released on Close/Back/browser back, tab switch away from Explore, app background, `Use this`, error, and dispose; language switching never reinitialises it.
39. Performance probes are debug/profile-only, memory-only, and never a score, timer, streak, reward, log, analytics event, or learning claim. See `PERFORMANCE_OPTIMISATION.md`.
40. Unit tests use injected fakes for interpreter, database, files, settings, clock, TTS, and navigation; widget tests pump real pure widgets with fake notifiers and never open a plugin channel or make a network request.
41. Label mapping, confidence thresholds, unknown/failure paths, language place preservation, album save-idempotency versus genuine repeats, ISO week buckets, and full local deletion scope have canonical deterministic test cases in `AUTOMATED_TESTING.md`.
42. Tests never redefine behavior: unknown paths assert `labelId == null`, no story/fact/confidence/count/success, no saved row, and no share/upload call; Tamil copy stays `fluentReviewPending` in tests.
43. No test fixture or assertion contains a score, drill, timer, streak, badge, reward, leaderboard, fabricated screenshot, or claimed device measurement.
