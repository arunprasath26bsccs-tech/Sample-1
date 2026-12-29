# CurioCam - Bilingual Storytelling

Spec only. **No Flutter/Dart code has been written.** This document defines how illustrated stories connect to confirmed discoveries, the consistent age-appropriate story structure, and the Tamil translation review gate. It complements `DISCOVERY_CATALOGUE.md`, `STORY_DISCOVERY.md`, `RECOGNITION_UNCERTAINTY.md`, `COLLECTIBLE_ALBUM.md`, `DISCOVERY_HISTORY.md`, `WEEKLY_PARENT_SUMMARIES.md`, `READ_ALOUD.md`, and `AUTOMATED_TESTING.md`.

Optional read-aloud speaks the exact rendered `SpeakableBlock.text` with a matching `en`/`ta` device voice. In dual-language modes each language block has its own control; there is no automatic cross-language playback. Switching mode stops any active speech but preserves all place state.

## 1. Confirmed-discovery linkage

A story is linked through stable IDs only:

```text
DiscoveryRecord.labelId → ObjectLabel.storyId → BilingualStory.pageIds → StoryPage.illustrationId
```

- A **confirmed discovery** is a `DiscoveryRecord` created only by the explicit Save action in `STORY_DISCOVERY.md` or a manual catalogue pick after adult confirmation.
- `DiscoveryRecord` stores `labelId`; it does not duplicate `storyId`. The catalogue resolves the story.
- `StoryState.openFor(labelId, {discoveryId})`:
  - `discoveryId != null` → confirmed entry; opening pages updates `WeeklySummary.storyIdsRead`, and `album` / `albumHistory` / `home` origins also update `revisitedStoryIds`.
  - `discoveryId == null` → catalogue/preview entry; story can be read but does not count as a confirmed discovery read.
- Recent discovery tiles from Home always pass their `discoveryId`.
- History rows pass their exact `discoveryId` plus `initialSection = story | fact` through `StoryOpenIntent`; a revisit never writes a new record or a revisit counter (`DISCOVERY_HISTORY.md`).
- `WeeklySummary.storyIdsRead` and, for revisit origins, `revisitedStoryIds` each gain at most one `StoryId` per ISO week per story, even if the story/fact is reopened many times; no frequency or duration is stored.
- Recognition previews before Save pass `null`; saving promotes the same session to a confirmed link without duplicating the story.
- Page dots, current page index, and language mode are session state only and are never persisted as progress or completion.

## 2. Consistent story structure

Every story uses the same four beats across exactly two pages. `contentKind = fiction`.

| Beat | Page | Purpose | Never contains |
|---|---|---|---|
| `beat.setting` | 01 | Introduce the object/animal in a familiar place | Verifiable factual claims |
| `beat.wish` | 01 | A gentle, playful want or small wonder | Danger, fear, urgency |
| `beat.help` | 02 | A friendly hand or calm companion appears | Reward, praise, scoring |
| `beat.end` | 02 | Quiet, happy resolution | “The end – you win”, unlock, badge |

Structure rules:

- Two pages per story; one illustration per page plus one card illustration per label.
- 1–2 short sentences per page in each language.
- English target: 25–40 words per story, sentences ≤10 words where natural.
- Tamil target: comparable length and clause count; no literary or overly formal register.
- Same illustration IDs in both languages; no locale-specific art.
- The separate `FunFactCard` remains outside the story beats and is `contentKind = fact`.

## 3. Age-appropriate language

Target age: **3–6 years**, with adult nearby.

Allowed:

- Familiar everyday words: cup, ball, key, cat, dog, bird, hand, shelf, door, leaf, nest.
- Gentle personification (“Little Cup whispered”) as fiction.
- Repeated, predictable phrasing and calm endings.
- Short questions that invite curiosity without demanding an answer.

Forbidden:

- Scary, threatening, or urgent language.
- Instructions to approach, touch, pick up, or feed an animal or unfamiliar object.
- Any factual claim inside fiction; claims belong in `FunFact`.
- Scores, rewards, streaks, “good job”, “brave explorer”, or completion pressure.
- Complex subordinate clauses, idioms that do not translate cleanly, or wordplay that depends only on English.

## 4. Translation parity

`BilingualTextService` renders the active `LanguageMode` (`en`, `ta`, `en-ta`, `ta-en`) from `AppState`; language is never a route argument.

Parity rules:

1. Page count, page order, illustration IDs, and beat IDs are identical across EN and Tamil.
2. Each Tamil page carries the same beats as its English counterpart: no added, omitted, or reordered meaning.
3. Translate meaning, not word order; prefer natural Tamil phrasing over literal calques.
4. Names use the reviewed Tamil forms from `DISCOVERY_CATALOGUE.md` (கோப்பை, பந்து, சாவி, பூனை, நாய், பறவை), not English transliterations.
5. Tamil remains selectable and scalable with Noto Sans Tamil; never baked into illustrations.
6. Changing language updates suggested name, story pages, fun fact, illustration accessibility labels, and semantics labels without leaving the page. `pageIndex`, scroll offset, `discoveryId`, illustration ID, fact selection, and source-disclosure state stay unchanged; see `ILLUSTRATION_LANGUAGE_SWITCHING.md`.
7. A `StoryParityTest` fails if page counts, beat IDs, or illustration IDs differ between languages.

## 5. Tamil review gate

**Current status: `fluentReviewPending` for all twelve Tamil story pages.** The Tamil copy in `DISCOVERY_CATALOGUE.md` is drafted and script-checked, but it has **not** been reviewed or approved by a fluent speaker. I will not mark it approved without an actual reviewer.

| Field | Value |
|---|---|
| `reviewStatus` | `draft` → `fluentReviewPending` → `fluentApproved` / `needsRevision` |
| `reviewer` | Name or handle of fluent Tamil speaker |
| `reviewedAt` | UTC timestamp |
| `notes` | Parity notes, suggested edits, approval statement |
| Release rule | No story ships with `reviewStatus != fluentApproved` |

Reviewer checklist:

1. Read both languages page by page; confirm the same four beats are present.
2. Check that Tamil sounds natural to a child, not literal or overly formal.
3. Confirm no meaning was added, dropped, or softened.
4. Confirm no safety or factual claim appears in fiction.
5. Confirm Tamil names and l10n strings are consistent.
6. Sign off in `CHANGELOG.md` with reviewer name and date.

If a reviewer supplies corrections, update `DISCOVERY_CATALOGUE.md` first, then set `fluentApproved`; never edit only the l10n file.

## 6. Files

Additive only:

```text
BILINGUAL_STORYTELLING.md
ILLUSTRATION_LANGUAGE_SWITCHING.md
lib/models/catalog/story_review.dart
lib/widgets/story/illustrated_story_page.dart
lib/state/story_state.dart                # extended with discoveryId + session state
test/models/story_parity_test.dart
test/widgets/story/bilingual_story_test.dart
test/widgets/story/language_switch_place_test.dart
test/widgets/story/language_switch_persistence_test.dart
test/widgets/story/language_switch_camera_test.dart
test/widgets/story/text_stays_readable_test.dart
test/services/text/bilingual_text_service_test.dart
```

Canonical language-switch place/persistence/camera/readability cases are in `AUTOMATED_TESTING.md` §7.

`CatalogRepository` continues to own read-only catalogue data. No new dependency is required.

## 7. Acceptance criteria

1. A confirmed `DiscoveryRecord.labelId` resolves to exactly one story with two pages and shared illustration IDs.
2. Preview stories before Save do not create or count as confirmed discovery records.
3. Opening a story from a confirmed discovery updates that week's `storyIdsRead` once per story; Album/History/Home origins also update `revisitedStoryIds` once per story without a frequency counter.
4. Every story follows the four-beat structure; no story page contains a verifiable fact.
5. EN and Tamil have identical page counts, beat IDs, and illustrations; meaning is preserved across languages.
6. Language switching is immediate, persists, and preserves page position, scroll offset, discovery link, illustration ID, fact selection, and source-disclosure state.
7. All Tamil page reviews are recorded as `fluentApproved` with reviewer/date before release.
8. Text scaling to 2.0, ≥48 dp targets, semantics labels, and reduced-motion page fades follow `DESIGN_SYSTEM.md`.
9. No score, reward, streak, or completion pressure appears in any story surface.
10. History revisits reuse the same two pages and fact card with the row's `discoveryId`; repeated opens add no new record and no view counter.
11. Language-switch widget tests in `AUTOMATED_TESTING.md` §7 prove route/page/scroll/discovery/illustration/fact/disclosure/focus preservation, same shared language preference, camera non-reinitialisation, speech stop, and readable Tamil text under `fluentReviewPending`.

Still pending before implementation: plan approval, the CurioCam remote URL, the missing Flutter/JDK/Android SDK/Python toolchain, and a fluent Tamil reviewer sign-off.
