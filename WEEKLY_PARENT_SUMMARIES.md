# CurioCam - Weekly Parent Summaries

Spec only. **No Flutter/Dart code has been written.** This document defines locally generated weekly summaries that report unique discoveries, categories explored, and stories revisited from real saved records. It complements `ARCHITECTURE.md`, `COLLECTIBLE_ALBUM.md`, `DISCOVERY_HISTORY.md`, `BILINGUAL_STORYTELLING.md`, `STORY_DISCOVERY.md`, `NAVIGATION.md`, `DESIGN_SYSTEM.md`, `READ_ALOUD.md`, `CHILD_PRIVACY_SAFETY.md`, `PERFORMANCE_OPTIMISATION.md`, and `AUTOMATED_TESTING.md`.

## 1. Core invariant

A weekly summary is a **descriptive record of activity saved on this device**. It is not an assessment, score, or claim about a child's intelligence, learning ability, memory, progress, or development.

- Every visible fact comes from a real local `DiscoveryRecord` or a real local story-open intent.
- Nothing is sampled, estimated, carried over from another week, or inferred from catalogue availability.
- Repeats do not inflate “unique discoveries”.
- Story revisits are recorded as unique set membership only; no frequency, duration, or last-opened time is shown.
- The date range is always explained in device-local dates.
- No network, cloud service, or account is involved.
- Tamil copy is drafted and remains `fluentReviewPending` until a fluent reviewer signs off.

## 2. Week definition and date range

- Weeks are ISO weeks: **Monday to Sunday**, in the device's local timezone.
- `WeekBucketService.weekIdForLocalDate(localDate)` derives `week.{iso-year}-W{iso-week}` from the `localDate` saved at confirmation time. The ISO week is zero-padded to two digits (`W01`–`W53`) so IDs are stable and lexically sortable; the ISO year may differ from the calendar year. UTC `confirmedAt` is used only for ordering inside the album/history, not for week display.
- The summary stores `periodStartLocalDate` and `periodEndLocalDate` as `YYYY-MM-DD` strings.
- The detail screen and export show, for example:

  > Monday 16 December 2026 – Sunday 22 December 2026 (device local dates).

- Beneath the range:

  > Counted from discoveries saved on this device within these dates.

- If a timezone changes after a save, the stored `localDate` and stored `weekId` remain unchanged. The summary never re-buckets old records.

## 3. Data model

### 3.1 `WeeklySummary`

| Field | Type | Notes |
|---|---|---|
| `id` | `WeekId` | `week.{iso-year}-W{iso-week}`, deterministic |
| `periodStartLocalDate` | `String` | Monday, `YYYY-MM-DD` |
| `periodEndLocalDate` | `String` | Sunday, inclusive, `YYYY-MM-DD` |
| `discoveryIds` | `List<DiscoveryId>` | All confirmed records in the week; used for reconciliation only |
| `uniqueLabelIds` | `List<LabelId>` | Distinct labels from `discoveryIds`; drives “Unique discoveries” |
| `categoryIds` | `List<DiscoveryCategory>` | Distinct categories of `uniqueLabelIds`; fixed order `object`, `animal` |
| `storyIdsRead` | `Set<StoryId>` | Unique stories opened that week from any origin |
| `revisitedStoryIds` | `Set<StoryId>` | Subset opened from `album`, `albumHistory`, or `home` |
| `photoCount` | `int` | Opted-in local thumbnails saved that week; never a learning signal |
| `generatedAt` | `DateTime` | UTC row write time |
| `version` | `int` | Bump when summary format changes |

Removed: `suggestedLabelId`. There is no “next discovery” prompt in the parent summary.

No `score`, `rank`, `streak`, `points`, `level`, `mastery`, `percentile`, or `ability` field exists anywhere in the model layer.

### 3.2 Source of truth

| Surface | Source | Effect |
|---|---|---|
| Unique discoveries | `DiscoveryRecord` rows whose stored `weekId` matches | Distinct `labelId` set; count is `uniqueLabelIds.length` |
| Categories explored | `ObjectLabel.category` for each unique label | Distinct category set |
| Revisited stories | `StoryOpenIntent.origin` at actual story open | Idempotent `revisitedStoryIds` insert |
| Date range | Stored local week dates | Displayed verbatim |
| Photos | `PhotoAsset` rows linked to the week's records | Count only, no image rendered |

A stored record with `source = manual` or `source = recognition` is treated the same; both are confirmed saves. Recognition previews, unknown results, retries, and cancelled saves never appear.

## 4. Generation rules

```text
ParentState.refreshSummary(weekId)
  → SummaryBuilderService.build(weekId)
  → DiscoveryRepository.watchByWeek(weekId)
  → uniqueLabelIds = distinct(labelId)
  → categoryIds = distinct(ObjectLabel.category for each unique label)
  → merge existing storyIdsRead / revisitedStoryIds sets from the same week row
  → upsert one week.{...} row
  → WeeklySummaryCard / WeeklySummaryDetail
```

Rules:

1. The row ID is deterministic; rebuilding the same week updates the same row and never creates a duplicate.
2. Discovery fields are recomputed from records only. Story sets are **merged**, never cleared by a rebuild, because they come from separate real open events.
3. `WeeklySummaryRepository.markStoryOpened(weekId, storyId, origin)` adds to `storyIdsRead`; it also adds to `revisitedStoryIds` when `origin` is `album`, `albumHistory`, or `home`.
4. A fact-only revisit (`initialSection = fact`) counts once as a story revisit; no separate fact-view set or count exists.
5. Opening a story repeatedly adds no second entry. No timestamp, duration, or frequency is stored.
6. A week with no saves and no story opens still produces a deterministic empty row when opened; no placeholder records are invented.
7. Only weeks with a stored row appear in the Parent week list; the app does not pre-create 52 empty weeks. A failed read never upserts an empty `week.*` row or zeroes stored sets; it shows the `error.databaseRead` recovery card (`ERROR_HANDLING.md`).
8. All work runs in local Drift storage through repositories. No HTTP client, analytics SDK, or remote service is used. `watchByWeek` uses the `week_id` index, `DISTINCT label_id` for unique discoveries, and one transaction to merge existing story-ID sets; the app never scans all weeks or pre-creates empty rows (`PERFORMANCE_OPTIMISATION.md` §7).

## 5. Parent UI

### 5.1 Entry points

- `/parent` shows a **This week** card with the date range and three small neutral lines: unique discoveries, categories explored, stories revisited.
- A simple list of stored weeks appears below, newest first by `periodStartLocalDate`; no comparison arrows, no “better than last week”, no calendar heatmap.
- `/parent/summary/:weekId` shows the full detail. The week ID is a stable content ID, never a language argument.
- The compact EN / தமிழ் switch from `ILLUSTRATION_LANGUAGE_SWITCHING.md` rebuilds all summary text in place and preserves scroll position.
- **Share summary** is available only in this parent area and requires the adult gate from `PARENT_AREA.md`; it shares the exact on-screen wording or PNG and nothing else.

### 5.2 Detail layout

| Order | Element | Widget | Content |
|---|---|---|---|
| 1 | App bar | `SummaryAppBar` | Title “Weekly summary”; Back to `/parent` |
| 2 | Date range | `SummaryDateRange` | Full Monday–Sunday local range and counting explanation |
| 3 | Notice | `SummaryNotice` | “This record shows saved discoveries and stories opened on this device. It is not a test.” |
| 4 | Unique discoveries | `UniqueDiscoveriesList` | Bundled card art + active-language names for each `uniqueLabelId` |
| 5 | Categories explored | `CategoriesExploredRow` | “Everyday objects”, “Animals” for present categories only |
| 6 | Stories revisited | `RevisitedStoriesList` | Active-language story names from `revisitedStoryIds` |
| 7 | Photo record | `SummaryPhotoLine` | Optional neutral line; no thumbnail or praise |
| 8 | Export | `SummaryExportButton` | Local text/PNG only |

Copy examples:

- `summary.unique` — “Unique discoveries: Cup, Ball, Cat.”
- `summary.categories` — “Categories explored: Everyday objects, Animals.”
- `summary.revisited` — “Stories revisited: Cup, Cat.”
- `summary.empty` — “No saved discoveries this week.”
- `summary.noRevisits` — “No stories revisited this week.”
- `summary.notice` — “This record shows saved discoveries and stories opened on this device. It is not a test.”

Tamil equivalents live in `strings_ta.dart` with status `fluentReviewPending`.

### 5.3 Presentation rules

- Counts are plain statements about stored records, never “2 of 3 found”, percentages, bars, stars, levels, or completion.
- Weekly summaries have no read-aloud in v1; all summary text stays visible and screen-reader accessible, and export words are unchanged (`READ_ALOUD.md`).
- Category order is stable (`object` then `animal`) and never implies a missing category.
- Names resolve through `ObjectLabel` and `BilingualStory`; no display text is stored on a discovery record.
- Lists use bundled card illustrations by stable ID; no user photo is rendered even when opt-in is active.
- Empty sections use one neutral sentence and no locked slots or “try again” prompt.
- ≥48 dp targets, active-language semantics, 2.0 text scaling, bundled Noto Sans Tamil, and reduced-motion transitions follow `DESIGN_SYSTEM.md`.
- Export text and PNG use the same wording as the screen; no extra summary language is added during export.

## 6. No assessment language

Forbidden in UI copy, export text, test fixtures, and golden files:

- Intelligence claims: “smart”, “brighter”, “gifted”, “clever”, “intelligent”.
- Learning/memory claims: “learned”, “learning”, “remembered”, “retained”, “mastered”, “understands”, “knows”.
- Ability/progress claims: “ability”, “skill”, “improved”, “progress”, “on track”, “behind”, “milestone”, “level”, “percentile”, “IQ”.
- Competitive mechanics: “score”, “rank”, “leaderboard”, “points”, “streak”, “badge”, “winner”.
- Pressure: “keep going”, “explore more”, “try harder”, “catch up”, “next goal”.

Allowed neutral verbs: **saved**, **found**, **explored**, **opened**, **revisited**, **recorded**.

A widget test scans rendered text and export text against this forbidden list. The only permitted occurrence of “test” is the negation in `summary.notice` (“It is not a test.”).

## 7. Privacy and offline behaviour

- The summary contains IDs, names already in the bundled catalogue, dates, and small counts. It contains no photo, EXIF data, free-text child tag, location, or device identifier.
- `photoCount` is a count of opted-in local thumbnails only; default is `0` and no image is shown.
- No data leaves the device. Export writes a local text or PNG file only when the parent taps Export.
- Regenerating a summary never downloads a model, asset, or content update; offline summary/export results match online results in the verification matrix (`PERFORMANCE_OPTIMISATION.md`).
- Deleting a discovery updates future regenerated summaries; deleting the week row removes its story sets.

## 8. Files and copy keys

Additive only:

```text
WEEKLY_PARENT_SUMMARIES.md
lib/services/summary/weekly_summary_service.dart
lib/repositories/weekly_summary_repository.dart        # build + markStoryOpened
lib/state/parent_state.dart                            # current + stored weeks
lib/screens/parent/parent_screen.dart
lib/screens/parent/weekly_summary_detail_screen.dart
lib/widgets/parent/summary_date_range.dart
lib/widgets/parent/summary_notice.dart
lib/widgets/parent/unique_discoveries_list.dart
lib/widgets/parent/categories_explored_row.dart
lib/widgets/parent/revisited_stories_list.dart
lib/widgets/parent/summary_photo_line.dart
lib/widgets/parent/summary_export_button.dart
lib/widgets/parent/share_summary_button.dart     # gated by PARENT_AREA.md
lib/l10n/strings_en.dart
lib/l10n/strings_ta.dart                               # fluentReviewPending
test/services/time/week_bucket_service_test.dart
test/services/summary/weekly_summary_service_test.dart
test/repositories/weekly_summary_repository_test.dart
test/widgets/parent/weekly_summary_detail_test.dart
test/widgets/parent/summary_language_test.dart
test/widgets/parent/summary_copy_policy_test.dart
test/services/summary/summary_export_test.dart
```

| Key | English |
|---|---|
| `summary.title` | Weekly summary |
| `summary.thisWeek` | This week |
| `summary.dateRange` | {start} – {end} (device local dates) |
| `summary.countBasis` | Counted from discoveries saved on this device within these dates. |
| `summary.notice` | This record shows saved discoveries and stories opened on this device. It is not a test. |
| `summary.unique` | Unique discoveries: {names} |
| `summary.categories` | Categories explored: {categories} |
| `summary.revisited` | Stories revisited: {names} |
| `summary.empty` | No saved discoveries this week. |
| `summary.noRevisits` | No stories revisited this week. |
| `summary.export` | Export summary |

No new dependency is required. Drift, existing `WeekBucketService`, `BilingualTextService`, and Flutter rendering cover this surface.

## 9. Acceptance criteria

1. Summary fields are derived only from that week's real `DiscoveryRecord` rows and real story-open intents; no catalogue-only item appears.
2. Unique discoveries count distinct `labelId`s; repeated saves for the same label never increase it.
3. Categories explored are distinct categories of the unique labels, in fixed `object` then `animal` order.
4. Revisited stories come only from `StoryOpenIntent.origin` in `album`, `albumHistory`, or `home`; explore/recognition opens do not appear as revisits.
5. Story sets are idempotent; repeated opens and fact-only revisits add no duplicate, frequency, duration, or timestamp.
6. Date range shows the stored Monday–Sunday local dates plus the counting explanation; timezone changes do not re-bucket saved records.
7. Regenerating a week updates one deterministic `week.*` row and preserves real story-open sets.
8. No network call, analytics event, cloud sync, or remote asset load occurs during generation, display, or export.
9. UI and export contain no assessment language from §6 and no `suggestedLabelId` or “next discovery” prompt.
10. Empty weeks show neutral empty sentences, not “0 of 6”, locked slots, goals, or comparative feedback.
11. EN/Tamil switching updates all summary text and semantics in place without changing week, scroll offset, or section state.
12. ≥48 dp targets, 2.0 text scaling, Tamil shaping/wrapping, bundled art, and reduced motion all pass.
13. Tests cover week bucketing, repeats, unique counts, categories, revisit origins, idempotent sets, empty weeks, date range, export copy, and forbidden-language scanning.
14. Export and share payloads contain no photo, EXIF, location, child tag, device identifier, or assessment language; sharing requires explicit parental consent plus the adult gate and never happens from a child surface (`CHILD_PRIVACY_SAFETY.md`).
15. Week queries use the indexed `week_id` path and meet the local-query budget with 1,000 saved records; failed reads still show the recovery card and never upsert an empty week (`PERFORMANCE_OPTIMISATION.md`).
16. `AUTOMATED_TESTING.md` §9 proves the exact ten Monday–Sunday boundaries, ISO-year crossover, no timezone re-bucketing, deterministic upserts, idempotent story sets, no empty-week masquerade, and exact on-screen/export date-range copy.

Still pending before implementation: plan approval, the CurioCam remote URL, the missing Flutter/JDK/Android SDK/Python toolchain, and fluent Tamil review sign-off.
