# CurioCam - Design System

Spec only. **No Flutter/Dart code has been written.** This document complements `IMPLEMENTATION_PLAN.md`, `ARCHITECTURE.md`, `NAVIGATION.md`, `PARENT_AREA.md`, `READ_ALOUD.md`, `CHILD_PRIVACY_SAFETY.md`, `PERFORMANCE_OPTIMISATION.md`, and `AUTOMATED_TESTING.md`; it does not change the four top-level folders or the single-copy `setup/` agent layout.

## 1. Principles

1. **Playful, not stimulating:** rounded shapes, warm colours, friendly illustrations, calm motion.
2. **Curiosity-first:** no scores, streaks, timers, badges, or competition anywhere in the visual language.
3. **Readable by default:** large type, generous spacing, high contrast, no text baked into images.
4. **Bilingual by construction:** every story/fact/caption has English and Tamil text resolved at render time.
5. **Inclusive:** screen-reader labels, scalable text, minimum 48 dp touch targets, reduced-motion support.
6. **Offline:** all fonts, illustrations, and colours are bundled; no remote theme or asset fetching.
7. **Responsive:** no build-time I/O, image decode, model load, or blocking database call; the interface stays tappable while work runs in the background.

## 2. Material 3 setup

- `MaterialApp(useMaterial3: true, theme: lightTheme, darkTheme: darkTheme, themeMode: ...)`.
- Use **fixed colour schemes**, not dynamic colour: dynamic palettes can break the verified contrast targets below.
- Flat surfaces with soft elevation instead of gradients; gradients reduce text contrast and are avoided.
- Shape scale: cards `16 dp` radius, buttons `28 dp` (pill), chips `12 dp`, dialogs `28 dp`.
- Elevation: cards `level1`, dialogs `level3`; no animated shadow loops.

## 3. Colour tokens

All pairs are design targets of **≥ 4.5:1 for body text** and **≥ 3:1 for large text / UI boundaries** (WCAG AA). Final values must be verified by a contrast unit test in `test/widgets/contrast_test.dart`.

### Light

| Token | Hex | Paired with | Hex | Use |
|---|---|---|---|---|
| `primary` | `#6750A4` | `onPrimary` | `#FFFFFF` | Main buttons, active nav |
| `primaryContainer` | `#EADDFF` | `onPrimaryContainer` | `#21005D` | Selected chips, story highlights |
| `secondary` | `#625B71` | `onSecondary` | `#FFFFFF` | Secondary actions |
| `secondaryContainer` | `#E8DEF8` | `onSecondaryContainer` | `#1D192B` | Cards, album groups |
| `tertiary` | `#7D5260` | `onTertiary` | `#FFFFFF` | Fact callouts |
| `tertiaryContainer` | `#FFD8E4` | `onTertiaryContainer` | `#31111D` | Fun-fact cards |
| `error` | `#B3261E` | `onError` | `#FFFFFF` | Parent destructive confirmation only; child failure cards use `secondaryContainer` |
| `surface` / `background` | `#FFFBFE` | `onSurface` | `#1D1B20` | Page background |
| `surfaceVariant` | `#E7E0EC` | `onSurfaceVariant` | `#49454F` | Outlines, secondary text |
| `outline` | `#79747E` | - | - | Dividers, card borders |

### Dark

| Token | Hex | Paired with | Hex | Use |
|---|---|---|---|---|
| `primary` | `#D0BCFF` | `onPrimary` | `#381E72` | Main buttons, active nav |
| `primaryContainer` | `#4F378B` | `onPrimaryContainer` | `#EADDFF` | Selected chips |
| `secondary` | `#CCC2DC` | `onSecondary` | `#332D41` | Secondary actions |
| `secondaryContainer` | `#4A4458` | `onSecondaryContainer` | `#E8DEF8` | Cards, album groups |
| `tertiary` | `#EFB8C8` | `onTertiary` | `#492532` | Fact callouts |
| `tertiaryContainer` | `#633B48` | `onTertiaryContainer` | `#FFD8E4` | Fun-fact cards |
| `error` | `#F2B8B5` | `onError` | `#601C18` | Parent destructive confirmation only; child failure cards use `secondaryContainer` |
| `surface` / `background` | `#1D1B20` | `onSurface` | `#E6E1E5` | Page background |
| `surfaceVariant` | `#49454F` | `onSurfaceVariant` | `#CAC4D0` | Outlines, secondary text |

### Playful category accents (never used alone to convey meaning)

| Category | Light container / on-container | Dark container / on-container | Shape cue |
|---|---|---|---|
| Everyday objects | `#D7F0E7` / `#003B2E` | `#255E50` / `#D7F0E7` | Rounded square badge |
| Animals | `#F6DDF0` / `#4A0E3D` | `#633B48` / `#F6DDF0` | Rounded circle badge |

Each category also uses a distinct icon and a screen-reader label, so colour is never the only signal.

## 4. Typography and Tamil support

### Type scale (sp, at `textScaler = 1.0`)

| Role | Size | Weight | Line height | Use |
|---|---|---|---|---|
| `displaySmall` | 32 | 700 | 1.2 | Home greeting |
| `headlineSmall` | 24 | 700 | 1.3 | Screen titles |
| `titleLarge` | 22 | 600 | 1.3 | Story titles |
| `titleMedium` | 18 | 600 | 1.4 | Card titles |
| `bodyLarge` | 18 | 400 | 1.5 | Story text, facts (minimum body size) |
| `bodyMedium` | 16 | 400 | 1.5 | Captions, labels |
| `labelLarge` | 16 | 600 | 1.4 | Buttons, nav items |
| `labelMedium` | 14 | 500 | 1.4 | Metadata only (never essential instructions) |

Never set body text below `16 sp`; essential labels never below `14 sp`.

### Tamil font

- Bundle **Noto Sans Tamil** (`OFL`) at `Source-Code/assets/fonts/NotoSansTamil-Regular.ttf` and register it in `pubspec.yaml`.
- Define `tamilTextStyle` = base style with `fontFamily: 'NotoSansTamil'` and `fontFamilyFallback: ['Noto Sans Tamil', 'Roboto']`.
- Use a `BilingualText` widget in `lib/widgets/common/bilingual_text.dart` that selects EN or Tamil style from `LanguageMode` and exposes a `Semantics` label in the active language.
- Tamil is left-to-right: no RTL layout logic. Do not mix scripts inside one `Text` run without explicit `TextSpan` styles.
- Never render Tamil glyphs from an image; all Tamil text remains selectable and scalable.
- Illustration accessibility labels are bilingual strings resolved from `strings_en.dart` / `strings_ta.dart`; see `ILLUSTRATION_LANGUAGE_SWITCHING.md`.

### Scalable text

- Respect `MediaQuery.textScalerOf(context)` (not deprecated `textScaleFactor`).
- No fixed heights on any widget containing text; use `minHeight` and let content grow.
- Buttons wrap text rather than ellipsising; cards grow vertically.
- Test at scalers `1.0`, `1.3`, `1.6`, and `2.0`; layout must not clip or overlap at `2.0`.

## 5. Spacing and touch targets

- 4 dp grid: `4 / 8 / 12 / 16 / 24 / 32`.
- Card padding `16 dp`; page padding `16 dp` horizontal, `24 dp` top.
- **Minimum interactive target: 48×48 dp**, with at least `8 dp` between targets.
- Primary call-to-action height `56 dp`; bottom navigation item height `72 dp`.
- Discovery cards minimum `96 dp` tall and `140 dp` wide.
- Icon-only buttons still carry 48×48 `constrainedBox` plus a 24 dp icon and a semantics label.

## 6. Friendly illustrations

- Style: simple rounded shapes, soft outlines, 2-4 colours per illustration, warm and non-threatening; no sharp edges, scary faces, or fast motion.
- Every illustration is **asset-only**; resolved through `AssetManifestService` using stable IDs from `ARCHITECTURE.md` (e.g. `illus.cup.card.v1`).
- No text baked into images — bilingual copy always lives in `Text` widgets.
- Provide card art plus per-story-page art: `illus.{slug}.card.v{n}`, `illus.{slug}.story-{nn}.v{n}`.
- Export PNG or WebP at `@2x` and `@3x` so no extra `flutter_svg` dependency is needed; total bundle kept small for offline use.
- Licence: self-authored or OFL/CC0 only; record the licence id in the `Illustration` model and include notices in `Source-Code/assets/illustrations/LICENSES.md`.
- Meaningful images get a descriptive `Semantics` label in the active language; purely decorative shapes are hidden from screen readers. Label copy and Tamil shaping/wrapping gates are specified in `ILLUSTRATION_LANGUAGE_SWITCHING.md`.

## 7. Core components

| Component | Location | Spec |
|---|---|---|
| `PlayfulButton` | `widgets/common/playful_button.dart` | Pill shape, 28 dp radius, min 56 dp high, primary filled / secondary outlined, 16 dp label, press feedback ≤100 ms, semantics label, tooltip |
| `BilingualText` | `widgets/common/bilingual_text.dart` | Selects EN/Tamil style, honours `LanguageMode`, semantics label, scales with text scaler |
| `AccessibleImage` | `widgets/common/accessible_image.dart` | Loads by stable asset ID, supplies semantics label, `excludeSemantics` for decorative use |
| `DiscoveryCard` | `widgets/discover/discovery_card.dart` | 16 dp radius, illustration + EN/Tamil name, category badge, ≥96 dp tall, one tap to story |
| `AlbumEntryTile` | `widgets/album/album_entry_tile.dart` | Bundled card art, EN/Tamil name, neutral count/date line, ≥48 dp target, combined semantics label |
| `AlbumEmptyState` | `widgets/album/album_empty_state.dart` | Neutral illustration, “Nothing here yet” copy, one Explore button, no counts or locked slots |
| `HistoryViewSwitch` | `widgets/album/history_view_switch.dart` | Album / History segments, ≥48 dp, selected state uses container + label + semantics |
| `HistoryFilterBar` | `widgets/album/history_filter_bar.dart` | All / Everyday objects / Animals chips, ≥48 dp, visible check mark plus semantics, never colour alone |
| `HistoryDateHeader` | `widgets/album/history_date_header.dart` | Full local date as semantic header, wraps at 2.0 scaler, no relative day text or progress meaning |
| `HistoryEntryTile` | `widgets/album/history_entry_tile.dart` | Bundled card art, EN/Tamil name, neutral “Found before” label, Open story + See fact actions, combined semantics |
| `HistoryEmptyState` | `widgets/album/history_empty_state.dart` | Reuses empty-album art, neutral empty/filtered copy, one next action, no “0 results” |
| `CategoryFilter` | `widgets/discover/category_filter.dart` | Large chips with icon + text + semantics label, selected state uses container colour, not colour alone |
| `RecognitionResultCard` | `widgets/recognition/recognition_result_card.dart` | Shows label EN/Tamil and manual-pick fallback; no confidence value, score bar, or safety verdict |
| `StoryPageView` | `widgets/story/story_page_view.dart` | One page per screen, large bodyLarge text, illustration above, gentle next/back |
| `FunFactCard` | `widgets/story/fun_fact_card.dart` | Tertiary container, icon + EN/Tamil fact, no counters |
| `AlbumGroup` | `widgets/album/album_group.dart` | Plain Objects / Animals section header; no progress meter or locked slots |
| `WeeklySummaryCard` | `widgets/parent/weekly_summary_card.dart` | Current-week date range, unique discoveries, categories explored, revisited stories; neutral statements, EN/Tamil labels, no suggestion or ranking |
| `SummaryDateRange` / `SummaryNotice` | `widgets/parent/` | Monday–Sunday local range + counting explanation and “not a test” notice; wraps at 2.0 scaler |
| `UniqueDiscoveriesList` / `CategoriesExploredRow` / `RevisitedStoriesList` | `widgets/parent/` | Bundled card art, active-language names, fixed object→animal category order, no charts or percentages |
| `SummaryExportButton` | `widgets/parent/summary_export_button.dart` | Local text/PNG only, ≥48 dp, same neutral copy as screen, no network |
| `AdultGateDialog` | `widgets/parent/adult_gate_dialog.dart` | Simple arithmetic/hold check, ≥48 dp keypad, honest "not a lock" copy, neutral retry, no countdown or attempt counter |
| `ReminderSettingRow` | `widgets/parent/reminder_setting_row.dart` | Off-by-default switch, neutral break/summary labels, visible state + semantics, permission explanation |
| `DeletionScopeList` | `widgets/parent/deletion_scope_list.dart` | Plain list of local data to delete, irreversible warning, no praise or "fresh start" copy |
| `ExternalSourceButton` / `ShareSummaryButton` | `widgets/parent/` | Each gated, ≥48 dp, states it leaves the app or shares only on-screen neutral copy; `ShareSummaryButton` requires the consent sheet first |
| `ShareConsentSheet` | `widgets/parent/share_consent_sheet.dart` | Parent-only modal showing the exact summary text/PNG preview and plain disclosure; Cancel and **Share this summary** are ≥48 dp, no preselection, no security/parental-control claim |
| `ReadAloudBar` | `widgets/speech/read_aloud_bar.dart` | Play / Pause (where supported) / Stop, ≥48 dp with icon + text, optional gentle speaking pulse removed under reduced motion, no timer or progress bar |
| `VoiceUnavailableNote` | `widgets/speech/voice_unavailable_note.dart` | Neutral Tamil/engine unavailable note, text stays visible, no error styling or download prompt |
| `RecoveryCard` | `widgets/common/recovery_card.dart` | Neutral failure card with one concrete sentence, Retry/Gallery/Browse catalogue + Close, ≥48 dp icon+text actions, one-shot semantics announcement; never a verdict, score, or red/green badge (`ERROR_HANDLING.md`) |
| `BottomNav` | `widgets/common/bottom_nav.dart` | 3 items: Explore, Album, Parent; 72 dp high; 48 dp icons with labels |

Disabled state uses reduced opacity **plus** a semantics flag and an explanatory label; colour alone is never the disabled signal.

## 8. Motion

Allowed:

- Press feedback: ≤100 ms opacity/colour change.
- Page transition: 150-200 ms `easeOut` fade/slide, direction only forward/back.
- Language switch in `BilingualText`: 150 ms crossfade, no scale or bounce.

Disallowed:

- Looping or idle animations, bouncing cards, confetti, progress-to-"win" effects.
- Auto-playing story animations or video.
- Score/streak counters, pulsing badges, "celebration" motion.
- Delays that block tapping; no animation longer than 200 ms.

Support reduced motion:

- Honour platform reduce-motion where the installed Flutter version exposes it (`MediaQuery.disableAnimations`).
- Provide a **Parent → Reduce motion** toggle persisted in `shared_preferences`; when on, all durations become `Duration.zero`.
- Use a single `MotionPreference` service so no widget hardcodes durations.

### 8.1 Performance rendering

- `build()` remains pure. Prepared state objects arrive from notifiers; widgets never decode bytes, open Drift, load the model, or read preferences synchronously.
- Long lists use `ListView.builder`/`SliverList`; only visible tiles are built and no offscreen image is decoded. A busy pipeline shows calm text status, not a timer, percentage, or celebratory progress.
- `AccessibleImage` decodes only the visible illustration by stable ID at display-derived dimensions; language switching reuses the same asset and never loads a locale-specific duplicate.
- Scene/camera release is triggered by route/tab/app lifecycle, not by a language rebuild, so the place-preservation contract stays intact (`CAMERA_INTERFACE.md`, `PERFORMANCE_OPTIMISATION.md`).

## 9. Accessibility checklist

1. Every tappable widget has `Semantics(button: true, label: ...)`, a tooltip, and a 48×48 dp target.
2. Every meaningful image has an active-language label; decorative images are excluded.
3. Focus order follows reading order via `FocusTraversalGroup`; keyboard/tab navigation works on Web.
4. Colour contrast verified for both light and dark schemes; no information conveyed by colour alone.
5. Text scales to 2.0 without clipping; no fixed-height text containers.
6. Tamil font renders correctly, remains selectable/scalable, and passes the shaping/wrapping matrix in `ILLUSTRATION_LANGUAGE_SWITCHING.md`.
7. `SemanticsTester` widget tests cover home, story, album, and summary screens.
8. Screen-reader smoke test on Android (TalkBack) before release.

## 10. Files added by this design system

Additive only, within the architecture folders already defined:

```text
lib/app/theme/colors.dart
lib/app/theme/typography.dart
lib/app/theme/dimens.dart
lib/app/theme/motion.dart
lib/app/theme/app_theme.dart        # extended to use the tokens above
lib/widgets/common/bilingual_text.dart
lib/widgets/common/accessible_image.dart
lib/widgets/common/language_switch.dart
lib/widgets/common/playful_button.dart
```

No new third-party dependency is required for the design system; illustration assets use PNG/WebP as already selected.

## 11. Acceptance criteria

- `flutter analyze` = 0 errors and `flutter test` passes, including contrast, scalable-text, and semantics tests.
- Light and dark themes both use the verified token pairs above; dynamic colour is disabled.
- At `textScaler = 2.0`, no text is clipped on Discover, Story, Albums, or Parent screens.
- Tamil text uses the bundled Noto Sans Tamil font and is selectable, scalable, and screen-reader readable; renderer-generated shaping goldens and 320–840 dp / 1.0–2.0 wrapping tests pass.
- All interactive targets measure ≥48×48 dp with ≥8 dp spacing.
- No looping, auto-playing, or celebratory animations exist; reduce-motion setting zeroes all durations.
- No visual element displays a score, rank, streak, or competitive progress indicator.
- No build-time I/O/decode/model/database work exists; long lists build visible tiles only, busy states expose no timer/progress score, and performance evidence comes from real profile output (`PERFORMANCE_OPTIMISATION.md`).
- Widget tests in `AUTOMATED_TESTING.md` verify ≥48 dp targets, semantics labels, 2.0 text scaling, reduced motion, EN/Tamil copy status, and absence of score/competition/assessment/security language on every tested surface.
