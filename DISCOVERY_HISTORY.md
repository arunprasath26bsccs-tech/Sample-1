# CurioCam - Discovery History

Spec only. **No Flutter/Dart code has been written.** This document defines a chronological history of confirmed discoveries, category filters, and read-only revisits of stories and facts. It complements `COLLECTIBLE_ALBUM.md`, `ARCHITECTURE.md`, `NAVIGATION.md`, `STORY_DISCOVERY.md`, `BILINGUAL_STORYTELLING.md`, `HOME_EXPLORATION.md`, `DESIGN_SYSTEM.md`, `WEEKLY_PARENT_SUMMARIES.md`, `PERFORMANCE_OPTIMISATION.md`, and `AUTOMATED_TESTING.md`.

## 1. Core invariant

History is a **plain chronological record of what was already confirmed**, not an activity feed.

- One `DiscoveryRecord` equals one row in history. Repeats are kept; they are never deduplicated.
- Order is newest first by `confirmedAt`, with `id` as a deterministic tie-break.
- History is reached from the **Album** tab, not from a fourth bottom destination.
- History rows are read-only: they never create another discovery, score, reward, or revisit counter.
- All text, date headings, filters, and semantics labels are bilingual through `BilingualTextService`.
- Photos are never rendered in history. Even an opted-in `photoAssetId` stays out of this view.
- Tamil copy is authored as a draft and remains `fluentReviewPending` until a fluent reviewer signs off.

## 2. Placement and routes

`AlbumsScreen` contains two views selected by a segmented control:

| View | Route | Content |
|---|---|---|
| **Album** | `/album` | Per-label `CollectionEntry` groups from `COLLECTIBLE_ALBUM.md` |
| **History** | `/album/history` | Chronological `DiscoveryRecord` list with category filters |

- The bottom bar stays **Explore, Album, Parent**.
- The Home album shortcut opens `/album`; history is one tap away via the **History** segment. No separate Home history tile is added.
- History deep links default to the `all` filter and show the full chronological list.
- `Back` from `/album/history` returns to `/album`; browser/Android back behaves the same.
- Tapping the already-selected **History** segment does not clear the filter or scroll position.

The view switch and filter are **not** route arguments or deep-link parameters. Language is never a route argument either.

## 3. Data model

### 3.1 Repository query

`DiscoveryRepository.watchHistory({HistoryCategoryFilter filter})` reads from `discovery_records` and joins each row to its bundled `ObjectLabel` by `labelId`.

```text
WHERE label.category matches filter (when filter != all)
ORDER BY confirmed_at DESC, id DESC
```

- `confirmedAt` is the stored UTC timestamp of the original explicit save.
- `localDate` is the date saved at confirmation time and is used for display headings. It is not recomputed from UTC later, so a timezone change cannot move a row into a different date section.
- UUIDv7 IDs are monotonic; `id DESC` gives a stable order when two records have the same `confirmedAt`.
- No new table is required. History is a view over the existing `DiscoveryRecord` rows.
- Indexes `(confirmed_at DESC, id DESC)` and `(label_id, confirmed_at DESC, id DESC)` serve the order and category filters. `object`/`animal` filters pass the compiled label IDs into one indexed `WHERE label_id IN (...)` query, then map rows through one in-memory `Map<labelId, ObjectLabel>`; no per-row catalogue query or N+1 lookup exists (`PERFORMANCE_OPTIMISATION.md` §7). Explicit columns are projected, and `ListView.builder` builds only visible tiles.

### 3.2 `DiscoveryHistoryEntry` (view model)

| Field | Source | Notes |
|---|---|---|
| `discoveryId` | `DiscoveryRecord.id` | The exact confirmed save being shown |
| `labelId` | `DiscoveryRecord.labelId` | Always supported and non-null |
| `source` | `DiscoveryRecord.source` | `recognition` or `manual`; shown only to parents if at all |
| `confirmedAt` | `DiscoveryRecord.confirmedAt` | Sort key; UTC |
| `localDate` | `DiscoveryRecord.localDate` | Date heading; `YYYY-MM-DD` |
| `category` | `ObjectLabel.category` | `object` or `animal` |
| `nameEn`, `nameTa` | `ObjectLabel` | Active-language name resolved at render time |
| `cardIllustrationId` | `ObjectLabel.illustrationIds` | `illus.{slug}.card.v1` |
| `isRepeat` | Derived | `true` when an earlier record for the same label exists |
| `storyId` | `ObjectLabel.storyId` | Used for the revisit intent |

`isRepeat` is computed in the repository projection, not stored and not displayed as a number. A repeated row remains a separate tile with its own `discoveryId`.

## 4. Screen layout

Top to bottom on `/album/history`:

| Order | Element | Widget | Behaviour |
|---|---|---|---|
| 1 | App bar | `HistoryAppBar` | Title “History”; Back to `/album`; no add button |
| 2 | View switch | `HistoryViewSwitch` | **Album / History**, ≥48 dp, selected state uses container + label + semantics |
| 3 | Adult-supervision note | `SafetyNote` | Persistent “Explore with a grown-up” from `HOME_EXPLORATION.md` |
| 4 | Language switch | `LanguageSwitch` | Shared EN / தமிழ் control; rebuilds text in place |
| 5 | Category filter | `HistoryFilterBar` | **All / Everyday objects / Animals** |
| 6 | Date sections | `HistoryDateHeader` | Full local date, newest section first |
| 7 | Entries | `HistoryEntryTile` | One tile per confirmed record, newest first |
| 8 | Empty state | `HistoryEmptyState` | Shown when the list is empty after filtering |

The adult-supervision note is never hidden behind a tab, filter, or disclosure.

### 4.1 Date headings

- Heading format: full local date such as “21 December 2026”; no “Today”, “Yesterday”, or “X days ago” in history.
- Sections are ordered by their newest contained record, descending.
- Within a section, tiles are ordered by `confirmedAt DESC, id DESC`.
- A date heading is a plain `Semantics.header`, not a button and not a progress marker.
- At text scaler 2.0 the heading wraps normally; no ellipsis or fixed height.

### 4.2 Entry tile

`HistoryEntryTile` shows:

- Bundled card illustration by stable `illus.{slug}.card.v1` ID.
- EN/Tamil name from the active `LanguageMode`.
- The local date from `localDate`; no time-of-day display.
- A neutral **Found before** label when `isRepeat` is true.
- Two ≥48 dp actions: **Open story** and **See fact**.

The nested illustration uses `excludeSemantics: true`; the tile's combined semantics label carries the description in the active language, for example:

> Cup. Found before. 21 December 2026. Open story. See fact.

No confidence, photo, caption, child tag, score, or ranking appears on the tile. A repeat is shown by an additional row and the neutral “Found before” label only.

## 5. Category filters

| Filter | Value | Shows |
|---|---|---|
| `all` | default | Every confirmed record |
| `object` | Everyday objects | Records whose `ObjectLabel.category == object` |
| `animal` | Animals | Records whose `ObjectLabel.category == animal` |

- Chips are ≥48 dp, have EN/Tamil labels and semantics, and indicate selection with container, label weight, **and** a check mark; colour alone is never the signal.
- Filter state lives in `AlbumState.historyCategoryFilter` as a plain enum.
- Applying a different filter is an explicit content change and may scroll to the top.
- Switching language, switching tabs, reopening the app from the background, or returning from a story must not change the filter or scroll offset. `PageStorageKey('album.history.list')` preserves the offset.
- Deep links open `all`; no filter is encoded in the URL.

### 5.1 Filtered empty state

When records exist but none match the selected filter:

- Illustration: reuse `illus.album.empty.v1`.
- EN object case: “No objects here yet. Choose another filter or explore with a grown-up.”
- EN animal case: “No animals here yet. Choose another filter or explore with a grown-up.”
- Tamil drafts remain `fluentReviewPending` in `strings_ta.dart`.
- Action: **Show all**, ≥48 dp, sets the filter to `all`.
- No “0 results”, locked cards, grey placeholders, or prompt to find more items.

When there are no records at all, reuse the album empty copy from `COLLECTIBLE_ALBUM.md`: “Nothing here yet. Explore with a grown-up!” with one **Explore** action. A database read failure must use the `error.databaseRead` recovery card instead; it never claims there are zero records (`ERROR_HANDLING.md`).

## 6. Revisiting stories and facts

History does not add a new reader. It reuses `StoryScreen` through a read-only intent.

```text
HistoryEntryTile action
  → NavigationState.openStory(StoryOpenIntent)
  → switch to Explore tab
  → push /explore/story/:labelId
```

`StoryOpenIntent` carries:

| Field | Value |
|---|---|
| `labelId` | From the history row |
| `discoveryId` | The row's exact `DiscoveryId` |
| `initialSection` | `story` or `fact` |
| `origin` | `albumHistory` |
| `returnRoute` | `/album/history` for Back |

Behaviour:

- **Open story** opens page 1 of the existing bilingual story.
- **See fact** opens the same screen and scrolls to the existing `FunFactCard`; the grown-up source disclosure stays collapsed until tapped.
- The header for a confirmed revisit is the neutral name (e.g. “Cup”), not “I think this is a Cup.” Recognition uncertainty language is reserved for unconfirmed results.
- No **Save discovery**, **Try again**, or adult gate appears in a revisit.
- Opening a story or fact from history never writes a `DiscoveryRecord`.
- `WeeklySummary.storyIdsRead` adds at most one `StoryId` per ISO week per story, and the `albumHistory` origin also adds one idempotent entry to `revisitedStoryIds`. No frequency, duration, or separate fact-view count is stored or shown; see `WEEKLY_PARENT_SUMMARIES.md`.
- **Back** pops the story and returns to `/album/history` with the filter and scroll offset intact. **Close** pops to `/explore` in one tap, as on every story surface.
- Language switching inside the story follows `ILLUSTRATION_LANGUAGE_SWITCHING.md` and keeps `initialSection`, page index, and discovery link unchanged.

The fact card remains the single validated fact selected by `FUN_FACT_ENGINE.md`, with the parent source reference available locally. There is no “fact 1 of 2”, no unlock, and no reward for reopening it.

## 7. No engagement pressure

History is deliberately not a feed. The following are forbidden on `/album/history` and on story/fact revisits launched from it:

- Streaks, daily goals, calendars with filled days, “come back tomorrow”, or child-facing engagement reminders/notifications. Neutral, parent-controlled, opt-in local reminders are defined separately in `PARENT_AREA.md`.
- Points, coins, stars, badges, levels, unlocks, leaderboards, or rankings of children.
- “Most found”, “favourite”, “new”, “trending”, or comparison with previous weeks.
- Time-spent counters, session length, fastest discovery, or any timer/countdown.
- Infinite scroll, auto-loading, auto-play, or an endless “more” prompt.
- Celebration animation, sound, praise, or a “collected!” message when a repeat is saved or reopened.
- Any prompt implying a child should explore more often or spend longer in the app.

The Parent weekly summary remains a neutral local record; it explains the Monday–Sunday local date range and shows unique discoveries, categories explored, and revisited stories for that week only, with no assessment language, week-over-week arrows, targets, or comparative ranking.

## 8. Privacy and accessibility

- History renders bundled illustrations only. It never displays `photoAssetId`, even when parent opt-in is active.
- No photo thumbnail, full image, EXIF data, cloud URL, or screenshot is loaded by this screen.
- All interactive targets are ≥48 dp, with `Semantics(button: true, label: ...)` and tooltips where applicable.
- Date headers use `Semantics(header: true)`; selected filters use `Semantics(selected: true)` plus a visible check mark.
- EN/Tamil switching updates names, dates, filters, action labels, empty copy, and semantics in place without changing filter, scroll offset, or route.
- Text uses bundled Noto Sans Tamil, remains selectable, and passes the shaping/wrapping matrix in `ILLUSTRATION_LANGUAGE_SWITCHING.md`.
- Transitions are ≤200 ms fades; reduced motion zeroes them. No looping or idle animation.

## 9. Files and copy keys

Additive only:

```text
DISCOVERY_HISTORY.md
lib/models/album/discovery_history_entry.dart
lib/models/navigation/story_open_intent.dart
lib/repositories/discovery_repository.dart          # extended with watchHistory
lib/state/album_state.dart                          # extended with history filter/entries
lib/screens/album/history_screen.dart
lib/widgets/album/history_view_switch.dart
lib/widgets/album/history_filter_bar.dart
lib/widgets/album/history_date_header.dart
lib/widgets/album/history_entry_tile.dart
lib/widgets/album/history_empty_state.dart
lib/app/router.dart                                 # /album/history
lib/l10n/strings_en.dart                            # history copy
lib/l10n/strings_ta.dart                            # Tamil drafts, fluentReviewPending
test/repositories/discovery_history_repository_test.dart
test/repositories/discovery_repository_test.dart       # canonical indexed history/order cases
test/state/album_state_history_test.dart
test/widgets/album/history_screen_test.dart
test/widgets/album/history_revisit_test.dart
test/widgets/album/history_language_switch_test.dart
```

| Key | English |
|---|---|
| `album.view.album` | Album |
| `album.view.history` | History |
| `history.title` | History |
| `history.filter.all` | All |
| `history.filter.objects` | Everyday objects |
| `history.filter.animals` | Animals |
| `history.repeat` | Found before |
| `history.openStory` | Open story |
| `history.seeFact` | See fact |
| `history.empty.all` | Nothing here yet. Explore with a grown-up! |
| `history.empty.objects` | No objects here yet. Choose another filter or explore with a grown-up. |
| `history.empty.animals` | No animals here yet. Choose another filter or explore with a grown-up. |
| `history.showAll` | Show all |
| `history.semantics.entry` | {name}. {repeatLabel} {date}. Open story. See fact. |

No new dependency is required. Drift, `uuid` v7, existing l10n, and Flutter navigation/state primitives cover this surface.

## 10. Acceptance criteria

1. `/album/history` lists every confirmed `DiscoveryRecord` newest first by `confirmedAt`, with `id` tie-break and full local date headings.
2. Repeats appear as separate rows with the neutral **Found before** label; no deduplication, ranking, or count-based reward.
3. Filters are All / Everyday objects / Animals, apply by `ObjectLabel.category`, and never appear in a route or deep link.
4. Filter and scroll offset survive language switching, tab switching, background/resume, and return from a story.
5. **Open story** and **See fact** reuse the existing bilingual story surface with the exact row's `discoveryId`; neither writes a new record.
6. A confirmed revisit uses the neutral name header, not recognition uncertainty copy, and shows no Save/Try again bar.
7. Back from a history revisit returns to `/album/history`; Close returns to `/explore` in one tap.
8. `storyIdsRead` and `revisitedStoryIds` each gain at most one story per ISO week; no fact-view, frequency, or duration counter exists anywhere.
9. History renders bundled card art only and never loads a photo, even when parent photo opt-in is active.
10. Empty and filtered-empty states use neutral copy and a single next action; no “0 results”, locked slots, goals, or progress.
11. Semantics labels, ≥48 dp targets, 2.0 text scaling, Tamil shaping/wrapping, and reduced-motion rules all pass.
12. No streak, points, badge, timer, leaderboard, notification, infinite feed, “most found”, or screen-time prompt appears on any history surface.
13. Tests cover ordering, filters, repeats, empty states, revisit intents, no-record creation, back/close routing, and language place preservation.
14. History uses indexed, projected queries with no full-table scan or N+1 catalogue lookup; only visible tiles and their bundled card art are built/decoded (`PERFORMANCE_OPTIMISATION.md`).
15. `AUTOMATED_TESTING.md` §8 history cases prove separate rows for genuine repeats with neutral **Found before**, exact `discoveryId` revisit intents, no new record, and preserved filter/scroll/route across language switches.

Still pending before implementation: plan approval, the CurioCam remote URL, the missing Flutter/JDK/Android SDK/Python toolchain, and fluent Tamil review sign-off.
