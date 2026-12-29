# CurioCam - Navigation

Spec only. **No Flutter/Dart code has been written.** This document defines the primary navigation, route map, easy-exit rules for camera and story, and language preservation. It complements `IMPLEMENTATION_PLAN.md`, `ARCHITECTURE.md`, `DESIGN_SYSTEM.md`, `HOME_EXPLORATION.md`, `COLLECTIBLE_ALBUM.md`, `DISCOVERY_HISTORY.md`, `WEEKLY_PARENT_SUMMARIES.md`, `PARENT_AREA.md`, `READ_ALOUD.md`, `CHILD_PRIVACY_SAFETY.md`, `ERROR_HANDLING.md`, `PERFORMANCE_OPTIMISATION.md`, and `AUTOMATED_TESTING.md`.

## 1. Primary destinations

This spec supersedes the four-item bottom bar described earlier. The bottom navigation has **three** destinations:

| # | Destination | Root screen | Purpose |
|---|---|---|---|
| 1 | **Explore** | `HomeScreen` | Welcoming home, catalogue grid, scan, and stories |
| 2 | **Album** | `AlbumsScreen` | Local family album grouped by Objects / Animals with repeat counts, plus chronological `/album/history` |
| 3 | **Parent** | `ParentScreen` | Language/theme/reduced-motion preferences, local weekly summary with date range, unique discoveries, categories, revisits, optional local reminders, local data deletion; adult gate for external links and consent-gated summary sharing |

**Scan is not a bottom tab.** It is reached from the Explore chooser defined in `HOME_EXPLORATION.md` (Everyday objects / Animals / Scan something). This keeps the bar simple while keeping the camera one tap away from Home.

`NavigationBar` uses 72 dp high destinations with 48 dp icons, semantics labels, and active labels from EN/Tamil l10n. Colour alone never marks the selected item.

## 2. Navigation structure

Use Flutter's built-in `Navigator` API with **one nested Navigator per tab** — no third-party routing package.

```text
main.dart
  └─ AppState (ChangeNotifier, holds LanguageMode + services)
      └─ NavigationBar (3 destinations)
          ├─ ExploreNavigator  → /explore → /explore/catalogue → /explore/scan → /explore/story/:id
          ├─ AlbumNavigator    → /album → /album/history
          │                     (aggregate tile or history row opens the story in ExploreNavigator)
          └─ ParentNavigator   → /parent → /parent/summary/:weekId
                                → /parent/preferences → /parent/reminders → /parent/delete-data
                                (adult gate and share-consent sheet are modals over the current route, not routes)
```

- Each tab keeps its own navigator key and its own back stack.
- Switching tabs preserves each tab's stack and scroll position via `PageStorageKey` / `IndexedStack`.
- System back (Android) and browser back (Web) pop within the current tab's navigator; they never silently switch tabs.
- Tapping the already-selected tab pops that tab to its root (standard Flutter behaviour).
- An album tile emits `openStory(labelId, discoveryId)`; a history row emits `openStory(labelId, discoveryId, initialSection, origin: albumHistory, returnRoute: /album/history)`. The app switches to Explore and pushes `/explore/story/:labelId` there. There is no `/album/entry/:albumId` route.
- Returning from a history-origin story restores `/album/history`, its category filter, and its scroll offset; `Close` always returns to `/explore`.

## 3. Route names and arguments

Route names are stable strings; content IDs come from `ARCHITECTURE.md`.

| Route | Arguments | Opens |
|---|---|---|
| `/explore` | none | `HomeScreen` (greeting, safety note, Explore button, recents, album shortcut) |
| `/explore/catalogue` | `category` = `object` \| `animal` | Catalogue grid filtered by category |
| `/explore/scan` | none | Camera/gallery pick screen |
| `/explore/story/:labelId` | Path `labelId`; optional `StoryOpenIntent` (`discoveryId`, `initialSection`, `origin`, `returnRoute`) | Bilingual story reader; album/history pass a confirmed `discoveryId` |
| `/album` | none | `AlbumsScreen` aggregate view grouped by Objects / Animals |
| `/album/history` | none; filter is **not** a route argument | Chronological confirmed-discovery history with category filters |
| `/parent` | none | `ParentScreen` (weekly summary card, stored weeks, links to preferences/reminders/deletion) |
| `/parent/summary/:weekId` | e.g. `week.2026-W52` | Weekly summary detail: local date range, unique discoveries, categories explored, revisited stories; language is never an argument |
| `/parent/preferences` | none | Language, theme, reduced motion, photo-retention opt-in, optional read-aloud and slower speech |
| `/parent/reminders` | none | Optional local reminders; enabling/saving requires the adult gate |
| `/parent/delete-data` | none | Local data deletion scope, gate, and second confirmation |
| *(modal over any route)* | `GatedAction`, `targetId` | `AdultGateScreen`; never a standalone deep link and never grants persistent parent mode |
| *(modal over Parent summary)* | `weekId`, `payloadId`, `payloadFingerprint` | `ShareConsentSheet`; exact on-screen summary preview, never a route; requires explicit confirmation before the gate and OS share sheet (`CHILD_PRIVACY_SAFETY.md`) |

Web deep links use hash routes such as `#/explore/story/label.object.cup.v1`. Language is **never** a route argument.

## 4. Easy exit from camera and story

### Camera / Scan

- A **Close** (`X`) button is always visible in the top app bar, minimum 48×48 dp, with semantics label “Close scan”.
- One tap returns to `/explore/catalogue` (or `/explore` if the chooser was used). No multi-step confirmation.
- Android system back and browser back perform the same pop and call `ImageInputService.releaseCamera()` before the route leaves.
- Switching from Explore to Album or Parent also releases the camera and discards temp/pending state; no preview lives in another tab. A language switch while still on Scan does not reinitialise the camera (`PERFORMANCE_OPTIMISATION.md` §8).
- If camera permission is denied, show an inline fallback (“Choose from gallery” / “Pick from catalogue”) instead of a dead end; the Close button remains available.
- After capture, show a single result card with **Use this** and **Try again**; both keep Close reachable. Discarding a photo never triggers a reward or streak message.

### Story

- Story screen has a top app bar with **Back** and **Close** buttons; both min 48 dp.
- **Back** returns to the prior route in the Explore navigator; **Close** pops to `/explore` in one tap.
- A story opened from `/album/history` uses `returnRoute`: **Back** switches to Album and restores `/album/history` with its filter and scroll offset; **Close** still goes to `/explore`.
- Android system back and browser back work identically.
- Page navigation inside the story uses next/back only; no gesture that traps the user, no “finish story” gate, no reward on completion.
- Tapping a recent discovery from Home pushes `/explore/story/:labelId`; exiting returns to Home, not to a forced quiz.

## 5. Language preservation

- `LanguageMode` (`en`, `ta`, `en-ta`, `ta-en`) lives in `AppState` and is persisted in `shared_preferences` under key `curiocam.language_mode`.
- Every `BilingualText`, `SafetyNote`, navigation label, and story/fact/caption reads the active mode from `AppState` via inherited notifier. **No screen passes language as a route argument or local variable that can be reset on navigation.**
- Home, Explore chooser, Story, Fun Fact, and Album also expose the compact **English / தமிழ்** control specified in `ILLUSTRATION_LANGUAGE_SWITCHING.md`; pressing a segment explicitly sets `en` or `ta` and clears a dual mode. Parent can restore `en-ta` / `ta-en`.
- A child-screen toggle never changes route, `pageIndex`, scroll offset, `discoveryId`, illustration ID, selected fact, `sourceExpanded` state, history category filter, or focus. Only text and semantics rebuild in place.
- Changing the mode in the Parent area immediately rebuilds all visible routes in all three navigators; no restart and no re-login.
- Deep links, app restarts, tab switches, camera exit, and story exit all preserve the selected language.
- The selected mode is reflected in the Parent screen's language control with a semantics label in the active language.

## 6. State and file additions

Additive within the architecture already defined:

```text
lib/app/router.dart                 # route names + onGenerateRoute, incl. /album/history
lib/models/navigation/story_open_intent.dart
lib/state/navigation_state.dart     # current tab index + navigator keys + StoryOpenIntent handling
lib/state/app_state.dart            # extended with LanguageMode persistence
lib/widgets/common/bottom_nav.dart  # 3 destinations from DESIGN_SYSTEM.md
```

`NavigationState` is a `ChangeNotifier` exposing `currentTab`, `navigatorKeys`, and `popToRoot(tab)`. Screens do not manipulate `Navigator` directly except through navigation intents exposed by state.

## 7. Acceptance criteria

1. Bottom navigation shows exactly **Explore, Album, Parent**; Scan is reachable from the Explore chooser.
2. Camera and story each have a one-tap exit plus system/browser back; no blocking confirmation or forced tutorial.
3. Tab switches preserve each tab's back stack and scroll position.
4. `LanguageMode` survives tab switches, camera/story exits, deep links, and app restarts; no route resets it to English.
5. Changing language in Parent updates Explore, Album, and Story text immediately.
6. The child EN/தமிழ் toggle preserves the place contract in `ILLUSTRATION_LANGUAGE_SWITCHING.md`: page, offset, discovery link, illustration, fact, disclosure state, and focus remain unchanged.
7. No new routing/state package is added; Flutter `Navigator`, `NavigationBar`, and `ChangeNotifier` only.
8. Navigation destinations and exit buttons have semantics labels and ≥48 dp targets; contrast and text scaling follow `DESIGN_SYSTEM.md`.
9. Widget tests cover: three-destination bar, Explore→Scan→exit, Explore→Story→close, language preservation across tab switches and restart, and place-preserving child toggles.
10. Aggregate album tiles open the story in the Explore navigator via `latestDiscoveryId`; no `album.*` detail route exists.
11. History rows open the story with their exact `discoveryId` and `initialSection`; Back restores `/album/history`, filter, and scroll offset.
12. `/album/history` has no filter or language route argument; tests cover deep-link default, three-facet navigation, and story return intents.
13. `/parent/summary/:weekId` carries only the deterministic `week.*` ID; language, date range, and filter state are never route arguments.
14. Parent area adds `/parent/preferences`, `/parent/reminders`, and `/parent/delete-data` inside `ParentNavigator`; the three-destination bar is unchanged.
15. The adult gate is a modal over the current route, never a deep link or persistent parent mode; external links and sharing are unreachable until a token matching that action and target succeeds.
16. Gate copy contains no security/authentication claim; child-facing Explore, Album, and story surfaces are never gated (`PARENT_AREA.md`).
17. Read-aloud adds no route. A `LanguageMode` change stops active speech but preserves page, offset, discovery link, illustration, and fact (`READ_ALOUD.md`).
18. Privacy adds no child-facing share route or control. `ShareConsentSheet` is a parent-only modal; sharing requires fresh consent plus a target/payload-bound gate token, and no deep link can bypass either (`CHILD_PRIVACY_SAFETY.md`).
19. Error recovery adds no route. `Retry` re-runs the failed operation; `Browse catalogue` switches to Explore and opens `/explore/catalogue` with any known category preserved; `Close`/Back returns to the prior safe surface and discards temp/pending state. No error may deep-link into a fabricated result (`ERROR_HANDLING.md`).
20. Leaving Explore via any tab/destination or app background releases the single camera controller before the transition; language switching preserves the preview without reinitialisation (`PERFORMANCE_OPTIMISATION.md`).
21. `AUTOMATED_TESTING.md` §7 widget cases assert no `Navigator.push/pop/replace` during language switching, while §8–§10 prove that album/history/deletion flows restore the defined routes and empty states without creating records.

Still pending before implementation: plan approval, the CurioCam remote URL, the missing Flutter/JDK/Android SDK/Python toolchain, and fluent Tamil review sign-off.
