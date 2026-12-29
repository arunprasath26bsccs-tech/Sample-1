# CurioCam - Flutter / Dart Implementation Plan (revised)

Status: **Awaiting approval.** This file replaces the earlier draft. No Flutter app code, staging, commits, or pushes have been performed.

## Goal

**Statement:** Children explore everyday objects and animals through curiosity, image recognition, bilingual English and Tamil stories, fun facts, collective albums, and weekly parent summaries. Playful discovery is prioritised over vocabulary drills, scores, or competitive learning.

**Outcome:** Opening CurioCam shows a small, playful offline catalogue. A child can point the camera or pick a photo to recognise one of the catalogued items, open its English/Tamil story with fun facts, and save it to a shared family album. A parent can open a locally generated weekly summary with the date range, unique discoveries, categories explored, and stories revisited from actual saved records, change language preferences, opt into neutral local reminders, and delete local data. External links and sharing require a simple adult gate that is explicitly not authentication; sharing also needs fresh, informed parental consent for the exact on-screen summary. Images are processed on-device with no upload, no accounts, no tracking, no location, and no face identification. Optional English/Tamil read-aloud uses only device voices and never replaces readable text. Failures degrade honestly to retry or catalogue browsing; no recognition result, story, fact, count, or success is ever fabricated. Everything works without a network connection. Image resizing, inference, asset loading, and local queries stay responsive on modest Android devices; camera resources are released on every exit path, and offline behaviour is verified before release (`PERFORMANCE_OPTIMISATION.md`). Automated unit and widget tests cover label mapping, confidence thresholds, unknown labels, language switching, album deduplication, weekly date boundaries, and privacy-related local data deletion (`AUTOMATED_TESTING.md`).

**Non-goals:** quizzes, flashcard drills, points, streaks, leaderboards, timers, ads, login/accounts, child profiles, tracking/analytics, location collection, face identification, uploading child images, external sharing from child surfaces, server sync, fabricated recognition results, guessed labels, invented story text, and any competitive mechanic. See `CHILD_PRIVACY_SAFETY.md` and `ERROR_HANDLING.md`.

## Priority order

| Priority | Scope | Depends on |
|---|---|---|
| P0 | Small offline catalogue of 6 curated items with English + Tamil names | - |
| P1 | Catalogue-scoped offline image recognition | P0 |
| P2 | Bilingual English + Tamil stories and fun facts with optional device-voice read-aloud | P0 |
| P3 | Local family album (Objects / Animals, repeat counts, chronological history with category filters, no photos by default) | P1, P2 |
| P4 | Local weekly parent summaries plus parent-controlled area: preferences, optional local reminders, local data deletion, adult-gated links, and consent-gated summary sharing | P3 |
| P5 | Error handling/recovery, performance budgets, automated unit/widget test suite, accessibility polish, verification, release readiness | All |

Recognition is deliberately **catalogue-scoped**, not general-purpose image understanding. It only identifies the six bundled items and otherwise returns "not in catalogue" with a manual pick fallback.

## Screens and bottom navigation

| Screen | Purpose |
|---|---|
| `DiscoverScreen` | Grid of the small offline catalogue; filter by Everyday objects / Animals; card tap opens the story. |
| `RecognitionScreen` | Camera or gallery pick, on-device match against the catalogue, result card, manual fallback. |
| `StoryScreen` | Bilingual English/Tamil story reader with inline fun facts and optional device-voice `ReadAloudBar`; recognition mode uses an explicit **Save discovery** action, while confirmed revisits are read-only. |
| `AlbumsScreen` | Local family album grouped by Objects / Animals with repeat counts and dates; History view lists every confirmed record chronologically with category filters and read-only story/fact revisits; no photos by default. |
| `ParentScreen` | Parent-controlled area: language/theme/reduced-motion preferences, weekly parent summary, optional local reminders, local data deletion, adult gate for external links, and adult gate plus explicit parental consent for summary sharing. |

Bottom navigation: **Explore**, **Album**, **Parent**. Scan is reached from the Explore chooser; `StoryScreen` is pushed from Explore/Scan, from an Album tile via `latestDiscoveryId`, or from a History row with its exact `discoveryId` and `initialSection`.

## Data model and local persistence (offline-first)

```dart
enum DiscoveryCategory { object, animal }
enum LanguageMode { en, ta, enTa, taEn }

class DiscoveryItem {
  final String id;
  final DiscoveryCategory category;
  final String nameEn;
  final String nameTa;          // Tamil script, e.g. "கண்ணாடி"
  final String referenceImage;  // bundled thumbnail
  final int colorSeed;
  final List<StoryPage> pages;
  final List<FunFact> funFacts;
}

class StoryPage {
  final String id;
  final String textEn;
  final String textTa;
  final String imageAsset;
  final String? audioAsset;
}

class FunFact {
  final String id;
  final String textEn;
  final String textTa;
}

class RecognitionResult {
  final String? labelId;   // null => unknown; internal only
  final double confidence; // never rendered as a score
  final String source;     // tflite | heuristic | manual
}

class DiscoveryRecord {
  final String id;         // disc.{uuidv7}
  final String labelId;    // supported; non-null when saved
  final String source;     // recognition | manual
  final DateTime confirmedAt; // UTC
  final String localDate;  // YYYY-MM-DD in device timezone
  final String languageMode;
  final String? photoAssetId; // null by default
  final String weekId;
}

class CollectionEntry {
  final String labelId;
  final int count;
  final String firstLocalDate;
  final String lastLocalDate;
  final String latestDiscoveryId;
}

class DiscoveryHistoryEntry {       // view model, not persisted
  final String discoveryId;
  final String labelId;
  final String source;
  final DateTime confirmedAt;
  final String localDate;
  final String category;
  final String nameEn;
  final String nameTa;
  final String cardIllustrationId;
  final bool isRepeat;
  final String storyId;
}

class StoryOpenIntent {              // transient navigation intent
  final String labelId;
  final String? discoveryId;
  final String initialSection;       // story | fact
  final String origin;               // explore | recognition | album | albumHistory | home
  final String? returnRoute;         // /album/history for history revisits
}

class WeeklySummary {
  final String id;                    // week.{iso-year}-W{iso-week}
  final String periodStartLocalDate;  // Monday, YYYY-MM-DD
  final String periodEndLocalDate;    // Sunday, inclusive
  final List<String> discoveryIds;    // confirmation only, not shown as a score
  final List<String> uniqueLabelIds;  // distinct labels in the week
  final List<String> categoryIds;     // distinct object/animal categories
  final Set<String> storyIdsRead;     // unique opens, any origin
  final Set<String> revisitedStoryIds;// album/history/home opens only
  final int photoCount;               // opted-in thumbnails only
}
```

- **Catalogue:** compiled-in Dart catalog with six starter items - three everyday objects (cup, ball, key) and three animals (cat, dog, bird). Each has exactly two bilingual story pages and 2 source-validated fun facts.
- **Persistence:** Drift stores `DiscoveryRecord` and `CollectionEntry` rows locally. `shared_preferences` stores only language/theme/reduced-motion/photo-retention/reminder/read-aloud settings. Optional metadata-stripped ≤512 px thumbnails use `path_provider` on Android with parent opt-in; Web keeps no permanent photo. No HTTP client, analytics, location, face data, device ID, or account state is used anywhere in the app (`CHILD_PRIVACY_SAFETY.md`).
- **Assets:** images, Tamil font, audio placeholders, and the recognition model live under `Source-Code/assets/` and are registered in `Source-Code/pubspec.yaml`. The repository-root `assets/screenshots/` remains for documentation screenshots only.

## Theme, Tamil support, and accessibility

- Material 3 via `useMaterial3: true`, with light and dark schemes and `ThemeMode.system` plus a parent override.
- Child-friendly warm colours, large rounded cards, minimum 48x48 dp tap targets.
- Tamil text uses a bundled **Noto Sans Tamil** font (OFL) with a system fallback; Tamil is left-to-right, so no RTL layout is needed.
- `strings_en.dart` and `strings_ta.dart` hold all UI copy. Language modes: EN, Tamil, EN then Tamil, Tamil then EN.
- Semantic labels on all interactive widgets; text scales with system font size.

## `lib/` folder-by-folder structure

```text
Source-Code/
  assets/
    fonts/NotoSansTamil-Regular.ttf + OFL.txt
    illustrations/         # 19 CC0 card/story/empty PNGs + LICENSES.md
    models/catalogue_v1.tflite
    reference/             # thumbnails used by the web heuristic matcher
    # No audio assets: read-aloud uses installed device voices only (READ_ALOUD.md)
  lib/
    main.dart
    app/
      app.dart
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
      performance/performance_probe.dart       # debug/profile only, never telemetry
      recognition/local_inference_service.dart
      recognition/heuristic_match_service.dart
      media/image_input_service.dart            # single camera controller + releaseCamera()
      media/image_resize_service.dart           # single-decode bounded resize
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
      discovery_repository.dart
      album_repository.dart
      weekly_summary_repository.dart
      settings_repository.dart
    state/
      app_state.dart
      home_state.dart
      catalog_state.dart
      recognition_state.dart
      story_state.dart
      album_state.dart
      parent_state.dart
      adult_gate_state.dart
      share_consent_state.dart
      read_aloud_state.dart
  test/
    fixtures/
      catalogue_fixture.dart
      recognition_scores.dart
      local_dates.dart
    fakes/
      fake_interpreter.dart
      fake_recognition_repository.dart
      fake_drift_database.dart
      fake_file_system.dart
      fake_settings.dart
      fake_clock.dart
      fake_tts.dart
      fake_navigator_observer.dart
    app_smoke_test.dart
    catalog_test.dart
    discovery_card_test.dart
    models/story_parity_test.dart
    services/recognition/label_mapping_test.dart
    services/recognition/model_contract_test.dart
    services/recognition/preprocess_test.dart
    services/recognition/recognition_matcher_test.dart
    services/recognition/confidence_policy_test.dart
    services/recognition/recognition_failure_paths_test.dart
    widgets/recognition/uncertainty_card_test.dart
    widgets/recognition/unknown_label_test.dart
    widgets/recognition/catalogue_picker_test.dart
    widgets/recognition/recognition_result_card_test.dart
    widgets/common/language_switch_test.dart
    widgets/common/accessible_image_test.dart
    widgets/story/bilingual_story_test.dart
    widgets/story/language_switch_place_test.dart
    widgets/story/language_switch_persistence_test.dart
    widgets/story/language_switch_camera_test.dart
    widgets/story/text_stays_readable_test.dart
    widgets/localization/tamil_text_shaping_test.dart
    widgets/localization/tamil_wrapping_test.dart
    services/text/bilingual_text_service_test.dart
    services/assets/asset_manifest_test.dart
    services/assets/asset_license_test.dart
    repositories/discovery_history_repository_test.dart
    state/album_state_history_test.dart
    widgets/album/history_screen_test.dart
    widgets/album/history_revisit_test.dart
    widgets/album/history_language_switch_test.dart
    repositories/discovery_repository_test.dart
    repositories/album_repository_test.dart
    services/album/count_reconciliation_test.dart
    services/media/photo_retention_test.dart
    widgets/album/album_screen_test.dart
    services/time/week_bucket_service_test.dart
    services/summary/weekly_summary_service_test.dart
    repositories/weekly_summary_repository_test.dart
    widgets/parent/weekly_summary_detail_test.dart
    summary_copy_policy_test.dart
    screens/parent/adult_gate_test.dart
    services/parent/adult_gate_service_test.dart
    services/parent/reminder_service_test.dart
    services/parent/data_deletion_service_test.dart
    screens/parent/parent_preferences_test.dart
    screens/parent/data_deletion_flow_test.dart
    widgets/parent/gated_action_test.dart
    services/parent/parental_consent_service_test.dart
    widgets/parent/share_consent_sheet_test.dart
    privacy/data_deletion_test.dart
    privacy/data_minimisation_test.dart
    privacy/network_policy_test.dart
    privacy/permission_manifest_test.dart
    privacy/photo_privacy_test.dart
    privacy/recognition_face_rejection_test.dart
    services/error/error_presentation_service_test.dart
    widgets/common/recovery_card_test.dart
    no_fabrication_test.dart
    services/assets/font_fallback_test.dart
    repositories/database_failure_test.dart
    widgets/story/missing_story_test.dart
    performance/image_resize_test.dart
    performance/inference_isolate_test.dart
    performance/asset_budget_test.dart
    performance/query_plan_test.dart
    performance/responsive_ui_test.dart
    performance/camera_release_test.dart
    performance/offline_acceptance_test.dart
    voice_resolver_test.dart
    read_aloud_service_test.dart
    read_aloud_state_test.dart
    read_aloud_bar_test.dart
    voice_unavailable_test.dart
```

## Milestones M1-M6 with acceptance criteria

| Milestone | Delivers | Acceptance criteria | Screenshot |
|---|---|---|---|
| **M1** | Foundation: `flutter create`, Material 3 light/dark shell, three destinations (Explore, Album, Parent), Tamil font + l10n scaffolding. | `flutter create . --project-name curiocam --org com.example --platforms=android,web` succeeds in `Source-Code/`. App launches on Web and Android with working light/dark toggle and three destinations. Tamil sample text renders with bundled font. `flutter analyze` = 0 errors; `flutter test` passes. | `01-navigation-shell.png` |
| **M2** | **Priority P0:** small offline catalogue. Six items, EN + Tamil names, category grid, card -> story placeholder. | Catalog contains exactly 6 items (3 objects, 3 animals) with `nameEn`, `nameTa`, bundled CC0 illustration, 2 source-validated fun facts and exactly two original bilingual story pages each. Grid and category filter work with networking disabled; no HTTP calls in source. Unit test asserts catalogue shape, bilingual completeness, and fact/story separation. | `02-offline-catalogue.png` |
| **M3** | **P1:** catalogue-scoped offline image recognition. Camera/gallery pick, result or "unknown", manual fallback. | On-device match uses bundled `model.catalogue.v1` via `flutter_litert` on Android; Web uses a pure-Dart heuristic over bundled reference thumbnails. A supported `labelId` is suggested only above 0.55 (everyday) / 0.65 (supervised) with a 0.10 top-two margin; otherwise `unknown`. Confidence is never shown and never decides safety. No network calls; warm inference target <= 2 s mid-range / <= 3 s on the modest reference profile and cold load + first inference <= 4 s, measured with real output before release; no timeout guesses (`PERFORMANCE_OPTIMISATION.md`). Tests: Android top-1 correct for >= 5/6 reference images and `unknown` for out-of-catalogue images; Web fallback >= 4/6. Blurry, unsupported/corrupt, model-load, tensor-mismatch, inference, label-map, and heuristic failures all return `labelId = null`/`unknown` with Retry / Gallery / Catalogue and no fabricated label, cached result, or network call (`ERROR_HANDLING.md`; canonical label-mapping, threshold-boundary, and unknown-label cases are in `AUTOMATED_TESTING.md` §§4–6). | `03-recognition.png` |
| **M4** | **P2:** bilingual English + Tamil stories and fun facts. | Every catalogue item has exactly two original pages and 2 source-validated fun facts in EN and Tamil. Modes EN / Tamil / EN-Tamil / Tamil-EN switch without losing page position, scroll, discovery link, illustration, fact, or source-disclosure state. Tamil glyphs render with bundled Noto Sans Tamil and pass shaping/wrapping tests; fluent-speaker sign-off recorded before release. Optional `flutter_tts` read-aloud is off by default, speaks the exact rendered text with matching offline `en`/`ta` device voices, provides Play/Pause/Stop (Pause hidden on Android API 24/25), stops on exit/language change, and shows a neutral note when no Tamil voice exists without substituting another voice. Text stays fully readable with audio off. No quiz, drill, score, or timer UI. Widget tests verify language switch changes text and preserves place, and that text remains visible under every read-aloud state. Missing story/page shows a neutral card with no Save and no borrowed/generated text; missing illustration uses a neutral placeholder; missing or coverage-failed Tamil font uses a fallback chain with one neutral note, keeping text selectable and never switching to English or image text (`ERROR_HANDLING.md`). Canonical language-switch persistence, camera, and text-readability widget cases are in `AUTOMATED_TESTING.md` §7. | `04-bilingual-story.png` |
| **M5** | **P3 + P4:** collective album, chronological history, and weekly parent summaries. | Explicit Save writes a `DiscoveryRecord` (`disc.{uuidv7}`, supported `labelId`, `source`, UTC `confirmedAt`, `localDate`, language mode, `weekId`) with `photoAssetId = null` by default; parent opt-in may attach a ≤512 px local thumbnail. Repeat saves append records and increment `CollectionEntry` count/dates/`latestDiscoveryId`. `AlbumsScreen` groups discovered entries under Objects / Animals with neutral counts, dates, a clear empty state, and story replay via `latestDiscoveryId`. `/album/history` lists every confirmed record newest first with All / Objects / Animals filters, date headings, a neutral “Found before” label on repeats, and read-only **Open story** / **See fact** revisits via `StoryOpenIntent`; no new record, score, ranking, or screen-time prompt. `ParentScreen` writes a deterministic `week.*` summary with the stored Monday–Sunday local date range and explanation, unique discovery labels, distinct categories explored, unique stories revisited from Album/History/Home opens, and `photoCount`; repeated saves and repeated story opens never inflate counts. No assessment language, suggestion, comparison, chart, or ranking appears; export is local text/PNG. Tests cover save idempotency, repeat counts, grouping, history ordering/filters/revisits, week bucketing, unique counts, categories, revisit origins, empty weeks, date range, export copy, forbidden-language scanning, and photo privacy. The parent area adds language/theme/reduced-motion preferences, off-by-default neutral local reminders, two-step local data deletion, and an adult gate for external source links and summary sharing; the gate copy says it is not a lock, tokens are single-use and target-bound with a two-minute expiry, and no child surface is gated. Sharing additionally requires explicit parental consent for the exact on-screen payload, bound to the same week and payload fingerprint; consent and gate tokens are memory-only, expire after two minutes, and block sharing on cancel, reuse, or payload change. Privacy tests confirm no upload/network client, no location/face/analytics/account data, `photoAssetId = null` by default, EXIF stripped from any local thumbnail, no child-facing share, and no photo in exports or share payloads. Database read failures show a distinct recovery card rather than an empty state or zero counts and never upsert an empty week; write failures roll back, remove partial thumbnails, show no success, and retry by upserting the same provisional `discoveryId` (`ERROR_HANDLING.md`). Canonical album-deduplication, weekly date-boundary, and local-deletion cases are in `AUTOMATED_TESTING.md` §§8–10. | `05-album-summary.png` |
| **M6** | **P5:** polish, accessibility, final verification, release readiness. | Semantics labels and 48 dp targets verified; Tamil text scaling checked; light/dark contrast checked. Final `flutter analyze` = 0 errors and `flutter test` all pass with real output pasted. Production-source/manifest/static scans pass for forbidden network/tracking/location/face/biometric packages and permissions; network-off run matches online run. Performance budgets, query-plan checks, asset-size caps, camera-release paths, and the Android/Web offline matrix pass with real output pasted (`PERFORMANCE_OPTIMISATION.md`). The no-fabrication suite passes across every camera/image/model/story/font/database failure row in `ERROR_HANDLING.md`. The automated unit/widget suite in `AUTOMATED_TESTING.md` passes with real `flutter test` output pasted. `flutter build apk --release` and `flutter build appbundle --release` succeed; artifacts copied to `apk/` but not committed unless asked. | `06-final-home.png` |

Each milestone ends with: run analyze/test -> capture ONE real screenshot into `assets/screenshots/NN-short-name.png` -> list changed files -> ask `Commit these files?`. Screenshots come only from `flutter run -d chrome --web-port=8080` with Chrome focused and maximized. If capture fails, write "screenshot not captured"; never fabricate or reuse an image.

## Verification per milestone

```powershell
cd Source-Code
flutter analyze        # must report 0 errors
flutter test           # must pass
flutter run -d chrome --web-port=8080
```

Paste the real command output into the checkpoint report. The current pre-implementation audit, including the actual `flutter analyze` / `flutter test` command failures and unresolved limitations, is recorded in `APPLICATION_AUDIT.md`. Physical-device attempts, actual command failures, and every untested Android case are recorded in `PHYSICAL_DEVICE_TESTING.md`. Network-off check: disable network before running M2-M5 to prove offline behaviour; the Android/Web matrix and performance timing evidence are defined in `PERFORMANCE_OPTIMISATION.md` and must use real output or be marked “not verified yet”. No keylogger content is ever invented; if no `.log` exists, the changelog says so.

## Checkpoint / commit map (per `PROMPT.md`)

| Checkpoint | Commits |
|---|---|
| Step 1 - audit | 2 |
| Step 2 - implementation plan | 2 |
| Step 3 - structure + first push | 2 |
| M1 ... M6 | 12 |
| Step 5 - final | 2 |
| **Total** | **20** |

No no-op commits will be added to reach 20; if a milestone is too large it will be split honestly. Every commit follows the two-commit `commit-progression-changelog-builder` workflow: primary commit with your message, then a separate `docs(changelog)` commit, then push after approval.

## Risks / open questions

1. **Recognition model:** the Apache-2.0 `efficientnet_lite0_int8_2.tflite` artifact is verified outside the repo with the checksum in `RECOGNITION_MODEL.md`; it is copied into `Source-Code/assets/models/` only after approval. Android uses it through `flutter_litert`; Web keeps the pure-Dart heuristic fallback. No runtime model download is permitted.
2. **Web vs Android:** camera plugins and TFLite support differ. The plan keeps a gallery-pick and heuristic fallback on Web so the feature still works offline; Android is the primary recognition target.
3. **"Collective" interpretation:** one shared on-device album with no child profiles or tags. Counts aggregate all confirmed discoveries on the device; cross-device sync would require a backend and is out of scope.
4. **Weekly summary week start:** fixed to ISO Monday–Sunday using the saved device-local `localDate`; the range is explained on screen and in export. No fixed IST override is used.
5. **Photo storage:** photos are not retained by default. With parent opt-in, only ≤512 px local thumbnails are written via `path_provider` on Android; no full image, EXIF, or Web file is stored. A size cap and delete action are part of M5.
6. **Tamil font licensing:** Noto Sans Tamil is OFL-licensed; include its licence notice in `Source-Code/assets/fonts/`.
7. **Prerequisites still missing on this machine:** Flutter SDK, usable Python 3, `adb`/Android SDK, and MSVC C++ Build Tools for the keylogger. They block M1 execution and release builds until installed.
8. **Remote URL still missing:** the new repo has no remote; nothing will be pushed until you provide the URL and approve.
9. **Scope guardrail:** every feature must be checked against "no drills, scores, or competition" before implementation.
10. **Parent-area dependency floors:** `url_launcher` 6.3.3 requires Dart `^3.11.0`/Flutter `>=3.41.0` and `flutter_local_notifications` 23.2.0 requires Dart `^3.12.0`/Flutter `>=3.44.0`, both above the current Dart `>=3.10.0` floor. `share_plus` 13.3.1 accepts Dart `>=3.10.0`. Pin compatible releases with `flutter pub get` or deliberately bump the floor; do not hand-edit unsatisfiable versions. See `PARENT_AREA.md` §10.
11. **Reminder interpretation:** "optional reminders" means parent-controlled, off-by-default, neutral local notices (take a break / review summary), not child engagement nudges. Child-facing "come back" reminders remain forbidden by `DISCOVERY_HISTORY.md` §7.
12. **Read-aloud:** `flutter_tts ^4.2.5` (MIT, Dart `>=3.4.0`) uses device voices only; no cloud/model/download package is allowed. Tamil voice availability varies by device, so the UI degrades neutrally. Android requires the TTS_SERVICE `<queries>` entry, and Pause is hidden on API 24/25. See `READ_ALOUD.md` §10.
13. **Privacy/consent:** all images stay on-device; no account, tracking, location, face identification, or upload is permitted. External sharing requires both fresh informed parental consent for the exact payload and the non-authenticating adult gate; no persistent sharing permission exists. See `CHILD_PRIVACY_SAFETY.md`.
14. **Error honesty:** every failure fails closed to `unknown` or a neutral recovery card; no guessed label, borrowed story, generated copy, empty-state masquerade, or success message is allowed. Blur threshold and DB-idempotent retry must be verified in M3/M5 before release (`ERROR_HANDLING.md`).
15. **Performance profile:** “modest Android device” is assumed to mean API 24+, 720×1280, ≥2 GB RAM, A53-class CPU, and 720p-class camera. Confirm or replace this profile before measuring; budgets are targets, not claimed results, and speed never overrides accuracy, privacy, accessibility, or honest failure (`PERFORMANCE_OPTIMISATION.md`).
16. **Automated testing:** the unit/widget contracts in `AUTOMATED_TESTING.md` are specified but not yet written or run. `flutter analyze` and `flutter test` output remains unverified until the Flutter SDK is installed; tests use fakes/fixtures, run offline, and never invent a label, confidence value, Tamil approval, screenshot, or device measurement.
