# CurioCam - Home and Exploration

Spec only. **No Flutter/Dart code has been written.** This document defines the welcoming home experience and safe exploration rules. It complements `IMPLEMENTATION_PLAN.md`, `ARCHITECTURE.md`, and `DESIGN_SYSTEM.md` without changing the four top-level folders or the single-copy `setup/` agent layout.

## 1. Navigation placement

The bottom navigation has **three** destinations: **Explore, Album, Parent**, superseding the earlier four-item bar.

- The **Explore** tab opens on the **Home** screen (`lib/screens/home/home_screen.dart`).
- Tapping the prominent **Explore** button moves within the Explore tab to the catalogue grid (everyday objects / animals) or offers a scan choice.
- Tapping a recent discovery pushes `StoryScreen`.
- Tapping the album shortcut switches to the **Album** tab, where the **History** segment opens the chronological record from `DISCOVERY_HISTORY.md`; no separate Home history tile is added.
- Scan is reached from the Explore chooser, not from a fourth tab.

No fourth tab is added; Home is the welcoming entry state of Explore.

## 2. Home screen layout (top to bottom)

| Order | Element | Widget | Behaviour |
|---|---|---|---|
| 1 | Greeting | `WelcomeHeader` | Friendly, non-competitive line: “Hello, curious explorer!” with Tamil equivalent. No name needed; no streak text. |
| 2 | Adult-supervision note | `SafetyNote` | Persistently visible banner: “Explore with a grown-up” / Tamil equivalent, with a shield/hand icon and a semantics label. |
| 3 | Primary action | `ExploreButton` | Large primary pill, ≥56 dp high, label “Explore” / Tamil equivalent. Navigates to exploration chooser. |
| 4 | Recent discoveries | `RecentDiscoveryList` | Up to 3 latest `DiscoveryRecord`s, newest first, each a `RecentDiscoveryTile`. |
| 5 | Album shortcut | `AlbumShortcut` | Secondary card: “Family album” with album icon and arrow; switches to Albums tab. |

Specs for contrast, touch targets, typography, Tamil font, motion, and semantics come from `DESIGN_SYSTEM.md`.

### Empty state

When no discoveries exist, `RecentDiscoveryList` shows a friendly illustration and the message:

- EN: “Nothing here yet. Explore with a grown-up!”
- TA: Tamil equivalent from `strings_ta.dart`.

No placeholder numbers, no “0 of 6”, no progress bar, no reward prompt.

## 3. Explore button behaviour

Tapping **Explore** opens a simple, calm chooser (bottom sheet or same-tab screen) with three large options:

1. **Everyday objects** — opens catalogue grid filtered to `object`.
2. **Animals** — opens catalogue grid filtered to `animal`.
3. **Scan something** — opens `RecognitionScreen` (camera/gallery pick).

Each option is a ≥48 dp target with icon, EN/Tamil label, and semantics label. No preselected default, no “daily challenge”, no countdown.

## 4. Recent discoveries

- Source: `DiscoveryRepository.latestByLabel(limit: 3)` through `HomeState` — one tile per label using its newest confirmed record, so repeats never clutter Home.
- Each tile shows the item’s illustration (by stable `illus.*` ID), `nameEn`, `nameTa`, and a neutral relative time such as “Today” or “Yesterday”.
- Tapping opens the item’s bilingual story with `origin = home`, which marks one idempotent story revisit in that week's parent summary.
- **No counts, totals, streaks, “days in a row”, badges, or progress indicators** appear on the home screen.
- Album records are confirmed only; confidence is transient, not stored or rendered. `source` is `recognition` or `manual`.
- Home stays deduplicated by label; every repeated save is shown in Album → History, not here.

## 5. Safe exploration rules

### Adult-supervision messaging

- The `SafetyNote` banner is always present on Home and on `RecognitionScreen`.
- Copy: “Explore with a grown-up” plus Tamil equivalent; icon reinforces meaning without relying on colour.
- The chooser and scan result repeat the note when a supervised item is involved.
- This note is bundled guidance, not a model safety verdict, account check, or uploaded signal. No image, location, or face data is collected by the note; see `CHILD_PRIVACY_SAFETY.md`.

### Catalogue safety metadata (additive to `ObjectLabel`)

Extend the `ObjectLabel` model from `ARCHITECTURE.md` with:

| Field | Type | Notes |
|---|---|---|
| `supervision` | `SupervisionLevel` | `everyday` or `adultSupervise` |
| `adultNoteEn` | `String?` | Short safety note shown only for supervised items |
| `adultNoteTa` | `String?` | Tamil equivalent |

Animals and any sharp, hot, electrical, or otherwise unknown item are marked `adultSupervise`. The seeded catalogue ships with these flags; no network lookup is involved.

### Recognition safety gate

When `RecognitionResult.labelId` resolves to a supervised label, or confidence is below the configured threshold:

1. Show a calm card: “Let’s check this with a grown-up.”
2. Provide **Ask a grown-up** (acknowledge and stop) and **Choose from catalogue** (manual fallback).
3. Do **not** create a reward, streak increment, badge, celebration animation, or “brave explorer” praise.
4. If the child/grown-up confirms via manual pick, a `DiscoveryRecord` is created with `source = manual` and the supervised note attached — still no reward.
5. Unknown results (`labelId == null`) use the same gate; they never count as a discovery until confirmed.

### Explicitly forbidden on Home and exploration

- Streak counters, “X days in a row”, daily goals, calendars with filled days.
- Points, coins, stars, badges, levels, unlocks, leaderboards.
- Reward animations, confetti, celebratory sounds, “you earned…” copy.
- Any message that praises handling a risky object, or pressures a child to touch/approach it.
- Timed challenges or countdowns.

## 6. State and file additions

Additive within the architecture already defined:

```text
lib/screens/home/home_screen.dart
lib/widgets/home/welcome_header.dart
lib/widgets/home/safety_note.dart
lib/widgets/home/explore_button.dart
lib/widgets/home/recent_discovery_list.dart
lib/widgets/home/recent_discovery_tile.dart
lib/widgets/home/album_shortcut.dart
lib/state/home_state.dart
lib/app/theme/dimens.dart          # add home spacing tokens if needed
lib/l10n/strings_en.dart           # add home + safety copy
lib/l10n/strings_ta.dart           # add Tamil home + safety copy
```

`HomeState` is a `ChangeNotifier` that watches `AlbumState`/`DiscoveryRepository` for recent records and exposes `recentDiscoveries`, `isLoading`, and navigation intents. Screens remain free of repository calls.

## 7. Copy key (to be added to l10n files)

| Key | English | Tamil |
|---|---|---|
| `home.greeting` | Hello, curious explorer! | Tamil equivalent |
| `home.safety` | Explore with a grown-up | ஒரு பெரியவருடன் ஆராயுங்கள் |
| `home.explore` | Explore | Tamil equivalent |
| `home.album` | Family album | Tamil equivalent |
| `home.empty` | Nothing here yet. Explore with a grown-up! | Tamil equivalent |
| `home.today` | Today | Tamil equivalent |
| `home.yesterday` | Yesterday | Tamil equivalent |
| `safety.check` | Let’s check this with a grown-up. | Tamil equivalent |
| `safety.askGrownUp` | Ask a grown-up | Tamil equivalent |
| `safety.chooseManual` | Choose from catalogue | Tamil equivalent |

Tamil strings are authored in `strings_ta.dart`; the table above marks where a translation must be supplied rather than inventing one silently.

## 8. Acceptance criteria

1. Home shows greeting, persistent adult-supervision note, prominent Explore button, up to 3 recent discoveries, and album shortcut.
2. Explore button opens the calm chooser; each choice navigates correctly and uses ≥48 dp targets.
3. Recent discoveries come from real `DiscoveryRecord`s; empty state shows no counts or progress.
4. Supervised or low-confidence recognition shows the grown-up gate and produces **no** streak, points, badge, or celebratory feedback.
5. No UI string contains `streak`, `points`, `coins`, `badge`, `level`, `daily goal`, `score`, or `leaderboard` on Home/exploration screens.
6. Layout passes at `textScaler = 2.0`, in light and dark themes, with Tamil font rendered and semantics labels present.
7. No animated loop or celebration animation exists on Home, the chooser, or the safety gate; reduced-motion setting zeroes transitions.
8. Widget tests cover Home layout, empty state, Explore navigation, and the supervised-recognition safety gate.
9. Home recent tiles stay one-per-label while Album → History shows every confirmed repeat per `DISCOVERY_HISTORY.md`; no fourth tab or Home history shortcut is added.

Still pending before implementation: plan approval, the CurioCam remote URL, and the missing Flutter/JDK/Android SDK/Python toolchain.
