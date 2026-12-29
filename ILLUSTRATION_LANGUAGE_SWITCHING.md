# CurioCam - Illustration and Language Switching

Spec only. **No Flutter/Dart code has been written.** This document defines how bundled illustrations are rendered with descriptive bilingual accessibility labels, how children switch English/Tamil without losing their place, which licences are allowed, and how Tamil shaping/line wrapping is tested. It complements `DESIGN_SYSTEM.md`, `ARCHITECTURE.md`, `NAVIGATION.md`, `BILINGUAL_STORYTELLING.md`, `DISCOVERY_CATALOGUE.md`, `PARENT_AREA.md`, `READ_ALOUD.md`, `PERFORMANCE_OPTIMISATION.md`, and `AUTOMATED_TESTING.md`.

## 1. Core invariant

Illustrations are stable, bundled assets; accessibility labels are bilingual strings. Language changes text and semantics only.

- A widget never contains a raw asset path or a literal illustration label. Both come from stable IDs.
- `AssetManifestService` resolves `IllustrationId` → bundled path; `BilingualTextService` resolves `labelId` → active-language text.
- Switching EN ↔ Tamil keeps the same route, page, scroll position, discovery link, and illustration.
- All art, fonts, model, and reference images are bundled or original. No runtime asset download or third-party stock imagery.
- Tamil glyph rendering, wrapping, and screen-reader labels are release gates, not assumptions.

## 2. Bundled illustration rendering

### 2.1 Resolution and display

```text
IllustrationId → AssetManifestService → bundled asset path → AccessibleImage
```

- Card art and story art use IDs from `DISCOVERY_CATALOGUE.md`: `illus.{slug}.card.v1`, `illus.{slug}.story-{nn}.v1`.
- `AccessibleImage` resolves by ID and renders with `Image.asset`, `fit: BoxFit.contain`, and a neutral placeholder on load failure. A missing asset must never crash the screen (`ERROR_HANDLING.md`).
- A missing/unloadable bundled Tamil font uses the `fontFamilyFallback` chain and shows one neutral note; text remains selectable and scalable and is never switched to English or rasterised. CI still fails if the bundled font or licence is absent, so runtime fallback cannot mask a packaging error (`font.missing` in `ERROR_HANDLING.md`).
- Cache dimensions are derived from the display size and device pixel ratio; no network image provider is used. Only visible art is decoded, at display-derived dimensions, with card ≤420 px and story/empty ≤960 px longest-edge source caps (`PERFORMANCE_OPTIMISATION.md`).
- A language switch reuses the same decoded illustration ID; it never decodes a second locale asset or reinitialises the camera preview.
- No text is baked into any image. Names, story sentences, facts, and safety notes remain selectable `Text` widgets.
- The same illustration ID is used in EN and Tamil. There is no locale-specific art.
- Card art in a tappable `DiscoveryCard` is decorative at the tile level: the tile's `Semantics` carries the combined label, and the nested image uses `excludeSemantics: true` to avoid duplicate announcements.
- Story art is meaningful and not tappable: `AccessibleImage` owns a `Semantics` container with the active-language label.

### 2.2 Descriptive labels

Label ID pattern: `a11y.illus.{slug}.{role}.v1`. English and Tamil values live in `strings_en.dart` and `strings_ta.dart`; they are never derived from filenames.

| Illustration ID | English label | Tamil label (draft, `fluentReviewPending`) |
|---|---|---|
| `illus.cup.card.v1` | A cup with a handle. | கைப்பிடி உள்ள ஒரு கோப்பை. |
| `illus.cup.story-01.v1` | A little cup sitting on a shelf. | அலமாரியில் அமர்ந்திருக்கும் ஒரு சிறு கோப்பை. |
| `illus.cup.story-02.v1` | A hand gently lifting the cup. | கோப்பையை மெதுவாக உயர்த்தும் ஒரு கை. |
| `illus.ball.card.v1` | A round ball. | உருண்ட வடிவிலான ஒரு பந்து. |
| `illus.ball.story-01.v1` | A ball rolling past a sleepy shoe. | தூங்கிக்கொண்டிருக்கும் ஒரு ஷூவருகே உருண்டு செல்லும் பந்து. |
| `illus.ball.story-02.v1` | A ball and a shoe resting together. | பந்தும் ஷூவும் ஒன்றாக ஓய்வெடுக்கிறது. |
| `illus.key.card.v1` | A small key with a simple tooth. | எளிய பல் போன்ற வடிவமுள்ள ஒரு சிறு சாவி. |
| `illus.key.story-01.v1` | A key jingling inside a drawer. | ஒரு டிராயரில் கிலுகிலுக்கும் ஒரு சாவி. |
| `illus.key.story-02.v1` | A grown-up turning a key in a lock. | ஒரு பெரியவர் பூட்டில் சாவியைத் திருக்கிறார். |
| `illus.cat.card.v1` | A calm cat with whiskers. | மீசை மயிர்களுடன் அமைதியாக இருக்கும் ஒரு பூனை. |
| `illus.cat.story-01.v1` | A cat tiptoeing toward a patch of sunlight. | சூரிய ஒளி படிக்கும் இடத்தை நோக்கி மெதுவாக நடக்கும் பூனை. |
| `illus.cat.story-02.v1` | A cat curled up for a quiet nap. | அமைதியாக உறங்க சுருண்டு கிடக்கும் பூனை. |
| `illus.dog.card.v1` | A dog with a wagging tail. | வாலை ஆட்டும் ஒரு நாய். |
| `illus.dog.story-01.v1` | A dog trotting toward a door. | கதவு நோக்கி மெதுவாக ஓடும் ஒரு நாய். |
| `illus.dog.story-02.v1` | A dog walking beside a grown-up on a lead. | ஒரு பெரியவருடன் கயிற்றால் நடக்கும் ஒரு நாய். |
| `illus.bird.card.v1` | A small bird with soft feathers. | மென்மையான இறகுகளுள்ள ஒரு சிறு பறவை. |
| `illus.bird.story-01.v1` | A bird hopping between branches. | கிளைகளுக்கிடையே தாவும் ஒரு பறவை. |
| `illus.bird.story-02.v1` | A bird tapping twigs into a tiny nest. | கிள்ளைகளைக் கொண்டு ஒரு சிறு கூடு கட்டும் பறவை. |
| `illus.album.empty.v1` | An empty album frame waiting for a discovery. | ஒரு கண்டுபிடிப்புக்காக காத்திருக்கும் வெற்று ஆல்பம். |

Rules:

1. Labels describe visible content only. No “safe”, “danger”, “touch”, “approach”, “good”, or reward language.
2. If final artwork differs, update the label string and version (`v2`) rather than leaving a stale description.
3. Reference images (`ref.*`) are inference-only and are never rendered to children; they need no UI semantics.
4. Tamil labels follow the same `fluentReviewPending` gate as all other Tamil copy.

## 3. Licensing and asset provenance

| Asset group | Licence | Location | Notes |
|---|---|---|---|
| 19 illustrations (18 label + 1 album empty) | CC0-1.0, CurioCam original | `Source-Code/assets/illustrations/` | Record dedication and author in `LICENSES.md` |
| 12 reference images | CC0-1.0, CurioCam original | `Source-Code/assets/reference/` | Inference fallback only |
| Noto Sans Tamil | OFL-1.1 | `Source-Code/assets/fonts/` | Bundled TTF + `OFL.txt` |
| Classification model | Apache-2.0 | `Source-Code/assets/models/` | Already specified in `RECOGNITION_MODEL.md` |

Size budgets: illustrations ≤80 KB each and ≤2 MB total, references ≤60 KB each and ≤500 KB total, Tamil font ≤1 MB, all non-model assets ≤3.5 MB, total app-bundled assets ≤10 MB. `@2x`/`@3x` only; no `@4x`. `asset_budget_test.dart` fails on over-budget, unregistered, unlicensed, or undeclared-exception assets (`PERFORMANCE_OPTIMISATION.md` §6).

Forbidden:

- Stock photos, scraped images, or “free” assets without a recorded licence id.
- Runtime downloads, remote image URLs, or cloud-hosted fonts/models.
- Rendering Tamil glyphs from images instead of the bundled font.

`asset_license_test.dart` fails when a registered asset lacks a licence id, a licence file, or an allowed licence value.

## 4. Child-facing language switching

### 4.1 Where the control appears

- Home, Explore chooser, Story, Fun Fact, and Album show a compact **English / தமிழ்** `LanguageSwitch`.
- Parent keeps the full four-mode control (`en`, `ta`, `en-ta`, `ta-en`).
- The child toggle maps dual modes explicitly: pressing **English** sets `en`; pressing **தமிழ்** sets `ta`. Parent can restore dual modes later.
- The toggle is ≥48 dp high, has an active-language semantics label, and is reachable by keyboard on Web.
- Language is never a route argument or a deep-link parameter.

### 4.2 Place-preservation contract

Switching language must not change any of the following:

| State | Preserved value |
|---|---|
| Route | Same screen; no push, pop, or replacement |
| Story | Same `pageIndex`, same `PageController` offset, same `discoveryId` |
| Illustration | Same `illustrationId`; image is not reloaded from a different asset |
| Fact | Same selected `FactId`, same `sourceExpanded` state |
| Scrolling | Same `PageStorageKey` offset on Home, Explore, and Album |
| Camera | Same live preview or captured frame; no reinitialisation |
| Focus | Focus stays on the language control; screen reader announces the new mode |
| Progress | No completion, streak, badge, or “read” state is created |
| Persistence | New mode saved under `curiocam.language_mode` |

`AppState.setLanguageMode(mode)` notifies inherited listeners; visible text and semantics rebuild in place. Page/session state lives above the text rebuild or uses `AutomaticKeepAlive`/`PageStorageKey` so it is not recreated. A language change never calls `jumpTo(0)` or `Navigator.pop`.

The parent language preference in `PARENT_AREA.md` writes this same `LanguageMode`; there is no separate parent-only language state, and language is never a route argument. A language change also stops any active read-aloud utterance (`READ_ALOUD.md`) but keeps page, offset, discovery link, illustration, fact, and disclosure state unchanged.

## 5. Tamil shaping and wrapping tests

Tests use real strings from `DISCOVERY_CATALOGUE.md` and l10n files, not placeholder “Tamil equivalent” text. If fluent review changes a string, regenerate goldens after review.

| Test file | Coverage | Gate |
|---|---|---|
| `test/services/assets/asset_manifest_test.dart` | Stable ID → path mapping, `pubspec.yaml` registration, no raw asset strings in widgets | All 19 illustrations and the font resolve by ID |
| `test/services/assets/asset_license_test.dart` | Licence id + licence file for every bundled asset | Only CC0-1.0, OFL-1.1, Apache-2.0 |
| `test/widgets/common/accessible_image_test.dart` | `SemanticsTester` finds EN and Tamil labels; decorative image excluded; missing asset placeholder | Labels match active language and contain no verdict copy |
| `test/widgets/localization/tamil_text_shaping_test.dart` | Real Noto Sans Tamil loaded; representative names, story pages, facts, fallback, and a11y labels rendered with `TextPainter` | No tofu/missing-glyph golden, Tamil grapheme clusters stay intact |
| `test/widgets/localization/tamil_wrapping_test.dart` | Widths 320/360/400/600/840 dp × scalers 1.0/1.3/1.6/2.0 | No overflow, no ellipsis, no horizontal scroll, cards grow vertically |
| `test/widgets/story/language_switch_place_test.dart` | EN→TA→EN on story page 2 with source disclosure expanded | Page, offset, discovery link, illustration, and disclosure state unchanged |
| `test/widgets/story/language_switch_persistence_test.dart` | Tab switch, app restart, deep link | Mode persists; route contains no language argument |

### 5.1 Shaping checks

Representative strings include long combining sequences such as `கோப்பை`, `பறவை`, `இறகுகள்`, `அனுமதிக்கிறது`, and `கிலுகிலுக்கும்`. Checks:

1. The bundled font is actually loaded; fallback font is not silently masking missing Tamil coverage.
2. Rendered lines are non-empty and do not throw overflow exceptions.
3. Golden comparisons are generated from the real Flutter renderer with `flutter test --update-goldens` after the toolchain is installed.
4. Goldens are reviewed visually before being committed.
5. Text remains selectable; no illustration is used to supply Tamil glyphs.

Golden files live under `test/golden/tamil/`. They are **not** app screenshots. Any image placed in `assets/screenshots/` must still come from a real `flutter run -d chrome --web-port=8080` capture with Chrome focused/maximized; no fabricated or reused screenshots.

### 5.2 Wrapping checks

- Story body uses `bodyLarge` (18 sp) and grows vertically at 2.0 scaler.
- Buttons wrap labels instead of ellipsising; no fixed-height text container is allowed.
- Cards use `minHeight`, not `height`, and padding stays on the 4 dp grid.
- At every tested width/scaler combination: no `RenderFlex` overflow, no clipped glyph at the end of a line, no horizontal scrollbar, and no overlap with the next card.
- Mixed-script dual modes use separate `TextSpan` styles; Tamil and English do not share one unstyled run.

## 6. Files

Additive only:

```text
ILLUSTRATION_LANGUAGE_SWITCHING.md
Source-Code/assets/illustrations/LICENSES.md
Source-Code/assets/fonts/OFL.txt
lib/widgets/common/language_switch.dart
lib/widgets/common/accessible_image.dart          # already in DESIGN_SYSTEM.md
lib/services/assets/asset_manifest_service.dart   # already in ARCHITECTURE.md
lib/l10n/strings_en.dart                          # illustration a11y labels
lib/l10n/strings_ta.dart                          # Tamil draft labels
test/services/assets/asset_manifest_test.dart
test/services/assets/asset_license_test.dart
test/widgets/common/accessible_image_test.dart
test/widgets/localization/tamil_text_shaping_test.dart
test/widgets/localization/tamil_wrapping_test.dart
test/widgets/story/language_switch_place_test.dart
test/widgets/story/language_switch_persistence_test.dart
test/widgets/common/language_switch_test.dart
test/widgets/story/language_switch_camera_test.dart
test/widgets/story/text_stays_readable_test.dart
test/services/text/bilingual_text_service_test.dart
test/golden/tamil/                                # renderer-generated goldens only
```

No new dependency is required; Flutter's `Image`, `Semantics`, `TextPainter`, and test framework cover this surface.

## 7. Acceptance criteria

1. Every visible meaningful illustration has a descriptive label in the active language; decorative nested images are excluded.
2. EN ↔ Tamil switching keeps route, page index, scroll offset, discovery link, illustration ID, fact selection, source-disclosure state, and focus unchanged.
3. Language mode persists across restart, tab switch, deep link, camera exit, and story exit.
4. Every bundled asset has an allowed licence id and matching licence file; no runtime asset download exists.
5. Tamil text uses bundled Noto Sans Tamil, remains selectable and scalable, and has renderer-generated shaping goldens.
6. Tamil wrapping passes all width/text-scaler combinations with no clipping, ellipsis, overflow, or horizontal scroll.
7. Semantics tests confirm active-language labels and no safety verdict copy in illustration labels.
8. No fabricated or reused screenshot is used as evidence; golden files come from the real Flutter renderer and app screenshots come from real Chrome runs.
9. No score, reward, streak, completion pressure, or safety verdict appears on any illustration or language-switch surface.
10. Asset size/pixel budgets and licences pass `asset_budget_test.dart`; only visible art is decoded, and language switching reuses the same illustration without camera reinitialisation or a second asset load.
11. `AUTOMATED_TESTING.md` §7 widget cases prove EN↔TA↔EN place preservation, shared preference persistence, no route language argument, camera non-reinitialisation, speech stop, no Tamil voice substitution, and readable/selectable text at 320–840 dp with scalers up to 2.0.

Still pending before implementation: plan approval, the CurioCam remote URL, the missing Flutter/JDK/Android SDK/Python toolchain, and fluent Tamil review sign-off.
