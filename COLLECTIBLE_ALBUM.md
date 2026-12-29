# CurioCam - Collectible Album

Spec only. **No Flutter/Dart code has been written.** This document defines what a confirmed discovery stores locally, how repeat discoveries are counted, how the illustrated family album is grouped, and how photos stay opt-in. It complements `ARCHITECTURE.md`, `STORY_DISCOVERY.md`, `RECOGNITION_UNCERTAINTY.md`, `CAMERA_INTERFACE.md`, `HOME_EXPLORATION.md`, `NAVIGATION.md`, `BILINGUAL_STORYTELLING.md`, `DISCOVERY_HISTORY.md`, `WEEKLY_PARENT_SUMMARIES.md`, `CHILD_PRIVACY_SAFETY.md`, `PERFORMANCE_OPTIMISATION.md`, and `AUTOMATED_TESTING.md`.

## 1. Core invariant

The album is a **local, collective family record of confirmed discoveries**. It stores IDs, dates, and counts. It does **not** store photos by default, and it does not score children.

- Only a supported `LabelId` with an explicit **Save discovery** or adult-confirmed catalogue pick becomes an album entry.
- Unknown, low-confidence, and supervised recognition previews never create entries.
- Each save creates a new `DiscoveryId`; repeat discoveries append new records and increment a per-label count.
- `photoAssetId` is `null` unless a grown-up opted in **before** the save.
- Counts are neutral (“Found 3 times”), not points, levels, badges, streaks, or completion percentages.
- The album is one shared local album per device; no child profiles, ranking, or cross-device sync.

## 2. Local data model

### 2.1 `DiscoveryRecord` — one confirmed event

| Field | Type | Notes |
|---|---|---|
| `id` | `DiscoveryId` | `disc.{uuidv7}`, created once per save intent |
| `labelId` | `LabelId` | Always non-null and supported; unknown never saved |
| `source` | `DiscoverySource` | `recognition` or `manual` only |
| `confirmedAt` | `DateTime` | UTC timestamp of explicit confirmation |
| `localDate` | `String` | `YYYY-MM-DD` in device timezone at confirmation |
| `languageMode` | `LanguageMode` | `en`, `ta`, `en-ta`, `ta-en` at save time |
| `photoAssetId` | `String?` | `null` by default; only set when parent opt-in was active |
| `weekId` | `WeekId` | Derived via `WeekBucketService` for Parent summaries |

Removed from the persisted record: `confidence`, `childTag`, and any caption/free text. Confidence is transient inference state; it is never a stored collectible field.

### 2.2 `CollectionEntry` — per-label aggregate

| Field | Type | Notes |
|---|---|---|
| `labelId` | `LabelId` | Primary key |
| `count` | `int` | Number of confirmed `DiscoveryRecord`s for this label |
| `firstLocalDate` | `String` | Oldest `localDate` |
| `lastLocalDate` | `String` | Newest `localDate` |
| `latestDiscoveryId` | `DiscoveryId` | Used to reopen the story from the album |
| `updatedAt` | `DateTime` | UTC write time |

Invariant: `count == SELECT COUNT(*) FROM discovery_records WHERE label_id = :labelId`. On startup, `AlbumRepository` reconciles mismatches from the record table and repairs them transactionally; no child-facing error is shown. The `(label_id, confirmed_at DESC, id DESC)` and `confirmed_at DESC, id DESC` indexes serve `latestByLabel` and grouped reconciliation without a full scan (`PERFORMANCE_OPTIMISATION.md` §7).

### 2.3 Optional `PhotoAsset`

| Field | Type | Notes |
|---|---|---|
| `id` | `PhotoId` | `photo.{uuidv7}` |
| `path` | `String` | App-documents path returned by `PhotoRetentionService`; not a bundled asset ID |
| `maxEdge` | `int` | 512 px thumbnail; never full-resolution |
| `createdAt` | `DateTime` | UTC |
| `byteSize` | `int` | For local storage management |

No EXIF payload, cloud URL, remote backup, or screenshot of the app is stored as a discovery photo.

## 3. Save flow

```text
Explicit Save / adult manual pick
  → generate disc.{uuidv7} once
  → insert DiscoveryRecord (photoAssetId = null)
  → upsert CollectionEntry (count + 1, dates, latestDiscoveryId)
  → delete temporary camera/gallery file
  → neutral confirmation: "Saved to family album."
```

Rules:

1. The record ID is generated once per save intent; a double-tap reuses it and the insert is idempotent. No duplicate row is created.
2. Manual supervised saves attach the adult note from `HOME_EXPLORATION.md` in the UI, but do not store a free-text child tag.
3. If parent opt-in is active, a ≤512 px local thumbnail may be copied before temp cleanup. A copy failure still saves the discovery with `photoAssetId = null`; the child sees the same neutral confirmation.
4. Recognition preview, “Try again”, “Choose from catalogue” without confirmation, and story reading never write a record.
5. All writes happen in one Drift transaction. A failed transaction rolls back both the record and the aggregate.

## 4. Photo privacy default

| Setting | Default | Effect |
|---|---|---|
| `photoRetention` | `never` | No photo copied; `photoAssetId` always null |
| `photoRetention` | `optedIn` | Parent enabled local thumbnails before saving; affects future saves only |

- The toggle lives in **Parent**, not on a child screen, and is off on first install. It is explicit parental consent for local retention only: the parent copy states the copy is ≤512 px, on this device, metadata-stripped, never uploaded or shared, and deletable later (`CHILD_PRIVACY_SAFETY.md` §7).
- Turning opt-in off does not delete existing photos; Parent sees a separate **Delete saved photos** action.
- Deleting one discovery or clearing the album also deletes any linked local thumbnail.
- Temporary files are still deleted on Retry / Try again / Close / dispose per `CAMERA_INTERFACE.md`; opt-in never keeps the original capture.
- Web keeps captures in memory only; no permanent photo file is written on Web in v1.
- No thumbnail is ever uploaded, shared, embedded in a weekly summary/export, or shown on a child-facing surface. Sharing payloads contain only neutral summary text/PNG (`CHILD_PRIVACY_SAFETY.md`).

## 5. Album screen

### 5.1 Structure

The **Album** tab opens `/album` directly. There is no separate `album.*` detail route; tapping an aggregate entry opens the existing story route with its latest confirmed `discoveryId`. A **History** segment opens `/album/history`, a chronological list of every confirmed record; see `DISCOVERY_HISTORY.md`.

Top to bottom:

| Order | Element | Behaviour |
|---|---|---|
| 1 | App bar | Title “Family album” with EN / தமிழ் switch; no add button |
| 2 | View switch | **Album / History**; History opens `/album/history` without leaving the tab |
| 3 | Group: Objects | Discovered `category = object` labels only |
| 4 | Group: Animals | Discovered `category = animal` labels only |
| 5 | Empty state | Shown only when `CollectionEntry` table is empty |

- Group headers are plain section labels, not progress meters. No “2 of 3 collected” or greyed-out locked slots.
- Within a group, entries sort by `lastLocalDate` descending, then stable catalogue order for ties.
- A category section is hidden when it has no entries; the empty state covers the zero-record case. A database read failure shows the distinct recovery card instead, never this empty state (`ERROR_HANDLING.md`).
- Album reads projected `collection_entries` columns only; reconciliation runs once at startup/after writes, not on every rebuild. Bundled card art is decoded only for visible tiles.
- The adult-supervision note from `HOME_EXPLORATION.md` remains visible in the album app bar area.

### 5.2 Entry tile

`AlbumEntryTile` shows:

- The label's bundled card illustration by stable `illus.{slug}.card.v1` ID.
- EN/Tamil name from the active `LanguageMode`.
- Neutral date/count line, e.g. “Found 3 times · First 12 Dec · Last 21 Dec”.
- A ≥48 dp tap target that opens `/explore/story/:labelId` with `discoveryId = latestDiscoveryId`.

Semantics label combines the visible content in the active language, e.g. “Cup. Found 3 times. Last found 21 December 2026. Open story.” The nested illustration uses `excludeSemantics: true` because the tile label already describes it.

Repeat discoveries increment the count and update `lastLocalDate`. There is no “New” badge, celebration, shake, sound, or praise. The story is the same content every time; it is not re-sequenced or unlocked.

### 5.3 Date display

- Dates are stored as UTC `confirmedAt` plus local `localDate`; displayed from `localDate`.
- English and Tamil month abbreviations come from `strings_en.dart` / `strings_ta.dart`; no new date package is added.
- No relative streak text (“3 days in a row”), calendar heatmap, or “today’s count” appears in the album.
- At text scaler 2.0 the date/count line wraps below the name; it is never ellipsised.

### 5.4 History view

- `/album/history` shows one row per `DiscoveryRecord`, newest first, so repeat discoveries remain visible as separate entries.
- Filters are All / Everyday objects / Animals and state lives in `AlbumState`, never in a route or deep link.
- History rows open the same bilingual story surface through `StoryOpenIntent`, with `initialSection = story` or `fact`; no new discovery is written.
- The full chronological contract, revisit rules, empty states, and no-engagement-pressure guardrails are defined in `DISCOVERY_HISTORY.md`.

## 6. Empty state

Shown when no `DiscoveryRecord` exists:

- Illustration: bundled neutral empty-album art (`illus.album.empty.v1`, CC0-1.0 original).
- EN: “Nothing here yet. Explore with a grown-up!”
- Tamil draft (`fluentReviewPending`): “இங்கே இன்னும் ஏதும் இல்லை. பெரியவருடன் சேர்ந்து ஆராயுங்கள்!”
- Primary action: **Explore** / “ஆராயுங்கள்”, ≥56 dp, returns to `/explore`.
- No “0 collected”, no progress bar, no locked grid, no score, and no reward copy.

## 7. Weekly summary relationship

Parent summaries derive unique discoveries and categories from that week's confirmed `DiscoveryRecord`s only. The album shows all-time per-label counts; the weekly summary shows that week's distinct labels. Repeated saves append records but do not inflate the weekly unique count.

Opening a story from an album aggregate tile, a history row, or a Home recent tile adds one idempotent entry to `WeeklySummary.storyIdsRead`; revisit origins also add to `revisitedStoryIds`. No frequency, duration, or learning claim is stored. The local Monday–Sunday date range, categories explored, revisited stories, and no-assessment copy are specified in `WEEKLY_PARENT_SUMMARIES.md`.

No weekly view renders photo thumbnails; `photoCount` is a plain count of opted-in local thumbnails only.

## 8. Files and copy keys

Additive only:

```text
COLLECTIBLE_ALBUM.md
DISCOVERY_HISTORY.md
lib/models/album/collection_entry.dart
lib/models/media/photo_asset.dart
lib/repositories/album_repository.dart
lib/services/album/count_reconciliation_service.dart
lib/services/media/photo_retention_service.dart
lib/state/album_state.dart
lib/screens/album/album_screen.dart
lib/widgets/album/album_group.dart
lib/widgets/album/album_entry_tile.dart
lib/widgets/album/album_empty_state.dart
lib/l10n/strings_en.dart                 # album + date/count copy
lib/l10n/strings_ta.dart                 # Tamil drafts
test/repositories/discovery_repository_test.dart
test/repositories/album_repository_test.dart
test/services/album/count_reconciliation_test.dart
test/services/media/photo_retention_test.dart
test/widgets/album/album_screen_test.dart
test/widgets/album/history_screen_test.dart
test/widgets/album/history_revisit_test.dart
```

Canonical save-idempotency and genuine-repeat cases are in `AUTOMATED_TESTING.md` §8: same provisional ID upserts one row; distinct IDs remain separate records with `isRepeat = true`.

| Key | English |
|---|---|
| `album.title` | Family album |
| `album.objects` | Objects |
| `album.animals` | Animals |
| `album.count` | Found {count} times |
| `album.dates` | First {first} · Last {last} |
| `album.empty` | Nothing here yet. Explore with a grown-up! |
| `album.explore` | Explore |
| `album.saved` | Saved to family album. |

No new dependency. Drift local storage, `uuid` v7, and existing l10n cover this surface.

## 9. Acceptance criteria

1. Only explicit confirmed discoveries create records; unknown or preview states never appear in the album.
2. Each save stores a non-null supported `labelId`, `disc.{uuidv7}`, UTC confirmation time, local date, source, and language mode.
3. `photoAssetId` is null by default; no capture, full image, EXIF, cloud URL, or screenshot is retained without parent opt-in.
4. Repeat discoveries append a new record and increment the per-label count without badges, levels, rewards, or progress meters.
5. The album groups discovered entries under Objects and Animals, sorts by last date, and opens the story with `latestDiscoveryId`.
6. A zero-record album shows the illustrated empty state with Explore action and no counts or locked slots.
7. Count reconciliation repairs drift from the record table and never invents a discovery.
8. Parent photo opt-in affects future saves only; deleting an entry/album removes any linked local thumbnail.
9. EN/Tamil switch preserves album scroll position and updates names, dates, counts, semantics, and empty-state copy in place.
10. The History view lists each confirmed record chronologically with category filters and read-only story/fact revisits per `DISCOVERY_HISTORY.md`.
11. Tests cover save idempotency, repeat counts, grouping, empty state, reconciliation, photo default/off/on, date display, history ordering/filters/revisits, and 2.0 text scaling.
12. No album, history, summary, export, or share payload contains a photo, EXIF, location, child tag, or device identifier; no child-facing album surface can share (`CHILD_PRIVACY_SAFETY.md`).
13. Aggregate reads use indexed `collection_entries` and one transaction for reconciliation; visible-card art only is decoded, and query plans show no full-table scan (`PERFORMANCE_OPTIMISATION.md`).
14. `AUTOMATED_TESTING.md` §8 proves both duplicate-save idempotency and retention of genuine repeat discoveries; reconciliation never invents a record, and failed writes never show success or change counts.

Still pending before implementation: plan approval, the CurioCam remote URL, the missing Flutter/JDK/Android SDK/Python toolchain, and fluent Tamil review sign-off.
