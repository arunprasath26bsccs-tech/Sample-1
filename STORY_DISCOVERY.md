# CurioCam - Story and Discovery Interface

Spec only. **No Flutter/Dart code has been written.** This document defines the discovery result screen shown after recognition and the bilingual illustrated story reader. It complements `IMPLEMENTATION_PLAN.md`, `ARCHITECTURE.md`, `DESIGN_SYSTEM.md`, `HOME_EXPLORATION.md`, `NAVIGATION.md`, `CAMERA_INTERFACE.md`, `COLLECTIBLE_ALBUM.md`, `DISCOVERY_HISTORY.md`, `WEEKLY_PARENT_SUMMARIES.md`, and `READ_ALOUD.md`.

A `ReadAloudBar` sits under each story page and the fun fact; it is off by default, stops on exit/language change, and never hides text. See `READ_ALOUD.md`.

If the `labelId` has no `BilingualStory` or fewer than two pages, show the neutral `story.missing` recovery card with Retry / Browse catalogue / Back and **no Save bar**; never invent placeholder sentences or borrow another label's story (`ERROR_HANDLING.md`). A missing illustration uses a neutral placeholder while text stays readable.

## 1. Route and entry modes

Route: `/explore/story/:labelId`, e.g. `/explore/story/label.object.cup.v1`. Screen file remains `lib/screens/story/story_screen.dart` as defined in `ARCHITECTURE.md`.

| Entry mode | How it arrives | Save behaviour |
|---|---|---|
| **Recognition result** | Camera/gallery result → `RecognitionResultCard` → “See its story” | Shows **Save discovery / Try again** confirmation bar before any `DiscoveryRecord` is written |
| **Catalogue / recent discovery** | Explore grid or Home recent tile | Story is read-only; confirmation is handled before saving elsewhere, no retry needed because nothing was guessed |
| **Confirmed revisit** | Album aggregate tile or History row via `StoryOpenIntent` | Read-only; no Save/Try again bar, no new `DiscoveryRecord`, no revisit counter |

All modes use the same layout; the confirmation bar appears only in the recognition-entry mode. A history revisit uses the exact row `discoveryId` and may open with `initialSection = fact`.

Any open with a confirmed `discoveryId` calls `WeeklySummaryRepository.markStoryOpened(weekId, storyId, origin)` for the current ISO week. `album`, `albumHistory`, and `home` origins also add one idempotent `revisitedStoryIds` entry; no frequency, duration, or learning claim is recorded. See `WEEKLY_PARENT_SUMMARIES.md`.

## 2. Screen layout (top to bottom)

| Order | Element | Widget | Behaviour |
|---|---|---|---|
| 1 | App bar | `StoryAppBar` | Back + Close, both ≥48 dp; title “Discovery”; Close returns to `/explore` in one tap |
| 2 | Language switch | `LanguageSwitch` | Compact EN / தமிழ் control (≥48 dp, common widget); updates `AppState.languageMode` in place without moving the page |
| 3 | Suggested name | `SuggestedNameHeader` | “I think this is a **Cup**” with Tamil name beneath; never states certainty as fact |
| 4 | Illustration | `StoryIllustration` | Friendly art by stable `illus.{slug}.story-{nn}.v1` ID via `AssetManifestService` |
| 5 | Story text | `StoryPageView` | One page at a time from `BilingualStory.pageIds`; neutral page dots, not a progress bar |
| 6 | Fun fact | `FunFactCard` | Exactly **one** validated fact (or calm fallback) in tertiary container, with icon, EN/Tamil text, and collapsed grown-up source disclosure |
| 7 | Confirmation bar | `SaveCollectibleBar` | Recognition mode only: **Save discovery** and **Try again** |

Specs for colour, type, touch targets, Tamil font, text scaling, motion, and semantics come from `DESIGN_SYSTEM.md`.

### Suggested name copy

- Recognition entry: EN “I think this is a **Cup**.” / Tamil equivalent with `nameTa`.
- Confirmed revisit: EN “**Cup**” / Tamil `nameTa` with no “I think” prefix, because the discovery was already confirmed.
- If `RecognitionResult.labelId == null` (unknown), the header says “I'm not sure yet.” and no save button appears; the grown-up gate from `HOME_EXPLORATION.md` applies.
- Confidence is never displayed as a score bar, percentage, stars, or praise. It is used only internally to decide whether a suggested name may be shown; safety always comes from `ObjectLabel.supervision`.
- The stable `LabelId` is used in data and routes, never shown as UI clutter.

## 3. Illustrated story

- Content: `BilingualStory` with exactly two `StoryPage`s, each carrying `textEn`, `textTa`, and an `illustrationId`.
- One page is visible at a time, with **Back / Next** buttons ≥48 dp and small neutral page dots showing position only.
- Page dots are not a progress bar, streak, or completion meter; they carry semantics like “Page 1 of 2”.
- Illustration sits above the text; no text is baked into the image.
- Next on the last page changes to **Done** only in catalogue mode, returning to Explore; in recognition mode the confirmation bar remains the primary action.

## 4. One fun fact

- Show exactly one eligible `FunFact` per screen, selected by `FunFactEngine` as the first `sourceValidation = verified` fact in stable order; see `FUN_FACT_ENGINE.md`.
- If no eligible fact exists, show the calm fallback card, not an error, wrong-answer state, or empty space.
- Card uses `tertiaryContainer` / `onTertiaryContainer` from `DESIGN_SYSTEM.md`.
- Text is resolved through `BilingualText` from the active `LanguageMode`.
- A collapsed **Source for grown-ups** disclosure shows publisher, title, URL, access date, and claim note without a network call or browser launch.
- No “fact 1 of 2” counter, no unlock for the second fact, no reward for reading it.

## 5. Language switch

- Compact segmented control with **English** and **தமிழ்** labels, plus a semantics label in the active language; implemented as the shared `lib/widgets/common/language_switch.dart` from `ILLUSTRATION_LANGUAGE_SWITCHING.md`.
- Toggling sets `AppState.languageMode` to `en` or `ta` and persists it under `curiocam.language_mode` (`NAVIGATION.md`).
- Pressing either segment is an explicit choice and clears a dual mode; Parent can restore `en-ta` / `ta-en` later.
- Changing language updates the suggested name, story pages, illustration accessibility labels, fun fact, and confirmation buttons immediately, without navigation or reload.
- `pageIndex`, scroll offset, `discoveryId`, illustration ID, selected fact, `sourceExpanded` state, and focus stay unchanged.
- Language is never passed as a route argument and survives exit/re-entry per `NAVIGATION.md`.

## 6. Confirm or retry before saving a collectible

Shown only after a recognition suggestion with a known, non-supervised label.

| Action | Behaviour |
|---|---|
| **Save discovery** | Creates a `DiscoveryRecord` with `source = recognition`, `labelId`, `languageMode`, `confirmedAt`, `localDate`, `weekId`, and `photoAssetId = null` by default. Parent opt-in may attach a ≤512 px local thumbnail. Shows a neutral message “Saved to family album.” Save button then disables; no celebration, badge, or streak increment. See `COLLECTIBLE_ALBUM.md`. |
| **Try again** | Returns to `/explore/scan` (live preview or last capture) so the child can retake. No penalty, no count of attempts, no “wrong” label. |
| **Ask a grown-up / Choose from catalogue** | Used instead of Save when the label is `adultSupervise` or confidence is low, per `HOME_EXPLORATION.md`. No reward on either path. |

Rules:

- No `DiscoveryRecord` is written until **Save discovery** is tapped; merely viewing the story does not save a collectible.
- Save is idempotent for a single result: tapping twice cannot create two records.
- Retry never generates a record and never affects any counter.
- Saving a supervised item after adult confirmation uses `source = manual` and attaches the adult note; still no reward.

## 7. Exit behaviour

- **Close** pops to `/explore` in one tap; **Back** returns to the previous route in the Explore navigator.
- For a confirmed revisit from `/album/history`, **Back** switches to Album and restores `/album/history` with its filter and scroll offset; **Close** still returns to `/explore`.
- Android system back and browser back behave the same.
- Exiting with an unsaved recognition result discards it silently; no “are you sure?” dialog and no warning about lost streak (none exists).
- Exiting after saving returns to Explore with the new recent discovery visible.
- Exiting a history revisit creates no record and no “you explored again” message.

## 8. Accessibility and motion

- Save / Try again / Back / Close / Next are all ≥48 dp with `Semantics(button: true, label: ...)` and tooltips.
- Illustration has an active-language semantics label; decorative page dots are grouped and labelled, not announced individually as buttons.
- Story text uses `bodyLarge` 18 sp minimum and scales to 2.0 without clipping.
- Tamil uses bundled Noto Sans Tamil and remains selectable.
- Page turn is a 150–200 ms fade only; reduced-motion setting zeroes it. No page-curl, bounce, confetti, or “collected!” animation.

## 9. Files and dependencies

Additive only:

```text
lib/screens/story/story_screen.dart              # extended for recognition-entry mode
lib/widgets/story/suggested_name_header.dart
lib/widgets/story/story_illustration.dart
lib/widgets/common/language_switch.dart
lib/widgets/story/save_collectible_bar.dart
lib/widgets/story/story_page_view.dart           # already in DESIGN_SYSTEM.md
lib/widgets/story/fun_fact_card.dart             # delegates to FUN_FACT_ENGINE.md
lib/state/story_state.dart                       # extended with confirmation/retry status + StoryOpenIntent
lib/models/navigation/story_open_intent.dart
lib/l10n/strings_en.dart                         # suggested-name + save/retry copy
lib/l10n/strings_ta.dart                         # Tamil equivalents
```

No new dependency is required. Existing selections cover catalog data, `AssetManifestService`, `DiscoveryRepository`, and `AppState` language persistence.

## 10. Acceptance criteria

1. Recognition result screen shows suggested EN/Tamil object name, illustration, story, and exactly one validated fun fact or calm fallback.
2. Unknown or supervised/low-confidence results never show Save; they route through the grown-up gate.
3. No `DiscoveryRecord` is written until **Save discovery** is tapped; double-tap cannot duplicate it, and no photo is retained unless parent opt-in was active before save.
4. **Try again** returns to the camera flow with no penalty, counter, or “wrong” feedback.
5. EN/Tamil switch updates all visible text and illustration labels immediately, persists across navigation and restart, and preserves page, offset, discovery link, illustration, fact, disclosure state, and focus.
6. Close/Back/system back exit in one tap with no blocking dialog and no streak or reward message.
7. No score, points, badge, streak, leaderboard, unlock, or celebration animation appears anywhere on this screen.
8. Targets ≥48 dp, Tamil font renders and scales to 2.0, semantics labels present, page transition respects reduced motion.
9. Widget tests cover recognition-entry confirmation, retry, supervised gate, language switch persistence, and one-tap exit.
10. The grown-up source disclosure is collapsed by default, makes no network request, and the fallback state has no error or reward copy.
11. A confirmed revisit uses the neutral name header, opens at `initialSection = story | fact`, writes no record, and returns to `/album/history` on Back per `DISCOVERY_HISTORY.md`.

Still pending before implementation: plan approval, the CurioCam remote URL, the missing Flutter/JDK/Android SDK/Python toolchain, and fluent Tamil review sign-off.
