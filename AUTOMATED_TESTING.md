# CurioCam - Automated Testing

Spec only. **No Dart test files or app code have been written.** This document defines the unit and widget tests for model label mapping, confidence thresholds, unknown labels, language switching, album save deduplication, weekly date boundaries, and privacy-related local data deletion. It is a contract for implementation after plan approval, not evidence that tests already pass. It complements `IMPLEMENTATION_PLAN.md`, `ARCHITECTURE.md`, `RECOGNITION_MODEL.md`, `RECOGNITION_UNCERTAINTY.md`, `ILLUSTRATION_LANGUAGE_SWITCHING.md`, `BILINGUAL_STORYTELLING.md`, `COLLECTIBLE_ALBUM.md`, `DISCOVERY_HISTORY.md`, `WEEKLY_PARENT_SUMMARIES.md`, `PARENT_AREA.md`, `CHILD_PRIVACY_SAFETY.md`, `ERROR_HANDLING.md`, `DESIGN_SYSTEM.md`, and `PERFORMANCE_OPTIMISATION.md`.

## 1. Core invariants

1. Tests verify the existing specs; they never redefine behaviour to make a test easier.
2. No test invents a label, confidence value, story, fact, count, success message, screenshot, golden image, or device result.
3. Recognition tests are table-driven and deterministic. They use fake score vectors and a fake interpreter until the real model artifact is bundled; real-model checks remain separate integration checks.
4. Unknown/failure paths must assert the absence of fabricated content as strongly as they assert visible copy: `labelId == null`, no story header, no fact ID, no confidence text, no written row, no share/upload call.
5. Widget tests pump real app widgets with fake state/repositories; they do not mock Flutter rendering or assert against fabricated images.
6. No test makes a network request, downloads a model/asset/voice, reads a real child image, or writes outside a temporary test directory.
7. Tamil strings remain `fluentReviewPending`; tests assert presence, script, selectability, and place preservation, never “fluent-approved”.
8. No test fixture or test name introduces a score, drill, timer, streak, badge, reward, ranking, or competitive mechanic.
9. Every test must pass with `flutter analyze` at 0 errors and `flutter test`; real output is pasted before a milestone is accepted.

## 2. Test layers and naming

| Layer | Folder | Scope | Rules |
|---|---|---|---|
| Unit | `test/services/`, `test/models/`, `test/repositories/` | Pure policy, mapping, date, query, and deletion logic | No `WidgetTester`; inject fake clock, fake DB, fake files, fake interpreter |
| Widget | `test/widgets/`, `test/screens/` | Pure widgets plus fake notifiers/state | Pump real Material 3 widgets; assert text, semantics, targets, routes, and state callbacks |
| Integration | `test/integration/` | Real bundled model/Drift only after toolchain and artifact are present | Offline, no network; never used to invent timing or screenshot evidence |
| Regression | `test/privacy/`, `test/performance/` | Cross-cutting no-fabrication, privacy, and budget assertions | Static scans plus focused runtime fakes; real output required |

Existing canonical test files are extended rather than duplicated. Where this document names a new file, it is additive and appears in `IMPLEMENTATION_PLAN.md` before implementation.

## 3. Shared fixtures and fakes

Additive test support only:

```text
test/fixtures/catalogue_fixture.dart        # six stable labels, supervision, names, story/fact IDs
test/fixtures/recognition_scores.dart       # table-driven score vectors, including failures
test/fixtures/local_dates.dart              # explicit local YYYY-MM-DD boundary cases
test/fakes/fake_interpreter.dart            # returns declared tensors/scores or injected failures
test/fakes/fake_recognition_repository.dart
test/fakes/fake_drift_database.dart         # in-memory rows + injectable read/write failures
test/fakes/fake_file_system.dart            # temp/photo/export files, injectable missing-file errors
test/fakes/fake_settings.dart               # curiocam.language_mode and parent preference flags
test/fakes/fake_clock.dart                  # deterministic gate expiry and week timing
test/fakes/fake_tts.dart                    # voice resolution + stop/language-change calls
test/fakes/fake_navigator_observer.dart     # records push/pop without real navigation
```

Fixture rules:

- `catalogue_fixture.dart` mirrors `RECOGNITION_MODEL.md` and `DISCOVERY_CATALOGUE.md`: cup, ball, cat, dog, bird, key. Cat/dog/bird are `adultSupervise`; key has no ImageNet mapping and is manual-only.
- Score fixtures use stable indices from the documented 1,000-class map; every case declares top score, second allowed score, resolved label, expected UI state, and expected actions.
- Date fixtures pass explicit local date strings; tests never depend on the host machine timezone or current date.
- File-system fakes start with one retained thumbnail, one temp capture, and one local export so deletion scope can be proven.
- No fixture uses a real child photo, real EXIF payload, real location, or adult-gate secret.
- Widget tests wrap trees with the same `InheritedNotifier` pattern as production but inject fake notifiers; no plugin channel is opened.
- Golden files, if any, are renderer-generated only per `ILLUSTRATION_LANGUAGE_SWITCHING.md`; they are not app screenshots.

## 4. Model label mapping tests

Canonical files:

```text
test/services/recognition/label_mapping_test.dart
test/services/recognition/model_contract_test.dart
test/services/recognition/preprocess_test.dart
test/services/recognition/recognition_matcher_test.dart
```

### 4.1 `label_mapping_test.dart`

| Case | Input | Expected assertion |
|---|---|---|
| Full allow-list | The index table from `RECOGNITION_MODEL.md` §4 | Every documented index resolves to its exact `LabelId`; no extra indices exist |
| Cup aliases | 968 cup, 504 coffee mug | Both resolve to `label.object.cup.v1` |
| Ball aliases | 429, 430, 522, 574, 722, 768, 805, 852, 890 | All resolve to `label.object.ball.v1`; unrelated sports classes do not |
| Supervised animals | cat 281–285; documented dog and bird breeds | Resolve to `label.animal.cat.v1`, `label.animal.dog.v1`, `label.animal.bird.v1`; supervision still comes from `ObjectLabel`, not the score |
| Key manual-only | Any ImageNet index, including no mapping | Never resolves to `label.object.key.v1`; key appears only via catalogue fixtures |
| Duplicate index | Build map with an index declared twice | Construction/test fails; no silent last-wins mapping |
| Missing map | Empty or partial label map | `resolve()` returns `null`; no default item or closest label |
| Non-allow-listed | Any other 0–999 index | `labelId == null`; no name, story, or fact returned |
| Top-three filter | Scores with disallowed class above allowed classes | Repository takes top `maxResults = 3`, filters to allow-listed indices, then takes the first allowed result; disallowed class is never named |
| Stability | All resolved IDs | Match `label.{category}.{slug}.vN` shape; no translated name, file path, or confidence in the ID |
| Language separation | Mapping data | Contains no Tamil display text; Tamil names live in l10n/catalogue only |
| Versioning | Map version fixture | Changing mapping increments map version; model ID remains `model.catalogue.v1` |

### 4.2 `model_contract_test.dart`

- Input tensor count, shape `[1, 224, 224, 3]`, NHWC order, and `uint8` type pass from the fake interpreter.
- Output shape `[1, 1000]` and `[1, 1, 1, 1000]` both decode; any other last dimension fails closed.
- Label count `1000` passes; `999`/`1001` fails closed.
- Quantisation params come from metadata; no hardcoded softmax or inverted score order.
- Every mismatch returns `RecognitionResult(labelId: null, source: heuristic)` via `RecognitionRepository` and emits no exception text to UI state.
- No HTTP client or download call exists in the service path.

### 4.3 `preprocess_test.dart`

- Output length is exactly `224 * 224 * 3 = 150,528`.
- A known 2×2 pixel pattern asserts `[h][w][channel]` byte order and RGB channel order.
- Aspect-preserving contain uses neutral grey `(128,128,128)` padding; the test rejects stretch and centre-crop.
- EXIF orientation fixture produces the same buffer as an already-upright source; no extra UI rotation occurs.
- Alpha is dropped; no mirror, colour jitter, or random crop occurs.
- Blur fixture below variance `60` maps to `image.blurry`; no inference call is made.
- Decoded edge `< 64`, unsupported container, and decode failure map to `image.unsupported`; no preview is returned.

## 5. Confidence threshold tests

Canonical file:

```text
test/services/recognition/confidence_policy_test.dart
```

Decision rules under test:

- `suggested` requires top allowed score `>= 0.55`, `supervision = everyday`, and margin `>= 0.10`.
- `suggestedWithAdult` requires top allowed score `>= 0.65`, `supervision = adultSupervise`, and margin `>= 0.10`.
- Margin is computed after allow-list filtering: top allowed score minus second allowed score. If there is no second allowed score, ambiguity is false and the margin condition passes.
- `maxResults = 3` still bounds candidate inspection; scores beyond the top three are ignored for suggestion and margin.
- Confidence never changes `ObjectLabel.supervision` and never becomes a safety verdict.

| Case | Scores / label | Expected state | Expected child-facing result |
|---|---|---|---|
| Everyday exactly at threshold | cup 0.550, second allowed 0.400 | `suggested` | “I think this is a Cup.” with Save / Try again / Catalogue / Close |
| Everyday below threshold | cup 0.549 | `unknown` | “I’m not sure yet.”; no name |
| Everyday ambiguous | cup 0.700, ball 0.610, margin 0.090 | `unknown` | No suggested label; no save bar |
| Everyday margin exactly allowed | cup 0.700, ball 0.600, margin 0.100 | `suggested` | Cup suggested |
| Supervised exactly at threshold | cat 0.650, second 0.400 | `suggestedWithAdult` | Cat name + grown-up line; **no Save** |
| Supervised below threshold | cat 0.649 | `unknown` | No animal name |
| Supervised high confidence | cat 0.990 | `suggestedWithAdult` | Adult note remains; confidence does not suppress it |
| Non-allow-listed high score | face/person-like class 0.990 | `unknown` | Class never named; no safety copy |
| Key | any score | `unknown` from model path | Manual catalogue only |
| Missing second allowed score | cup 0.560, no other allowed | `suggested` | Margin condition passes |
| Failure input | tensor mismatch / model load failure / heuristic failure | `unknown` | Neutral “couldn’t check” copy via `ERROR_HANDLING.md` |

Widget assertions in `test/widgets/recognition/uncertainty_card_test.dart` and `test/widgets/recognition/recognition_result_card_test.dart`:

- No `0.55`, `0.65`, `0.10`, percentage, score bar, star, thumb, red/green badge, “wrong”, “safe”, “unsafe”, “touch”, or “approach” appears in rendered text or semantics.
- Supervised state exposes **Ask a grown-up** / **Choose from catalogue** / **Try again** / Close and no **Save discovery**.
- Suggested everyday state exposes **Save discovery** / **Try again** / **Choose from catalogue** / Close.
- Unknown state exposes **Try again** / **Choose from catalogue** / **Ask a grown-up** / Close and the “Not recognised yet” category label.
- The persistent “Explore with a grown-up” note remains visible in all three states.
- Language mode and safe exit survive every state; targets ≥48 dp, text scales to 2.0, reduced motion zeroes transitions.

## 6. Unknown-label tests

Canonical files:

```text
test/widgets/recognition/uncertainty_card_test.dart
test/widgets/recognition/unknown_label_test.dart
test/widgets/recognition/catalogue_picker_test.dart
test/services/recognition/recognition_failure_paths_test.dart
test/no_fabrication_test.dart
```

Each unknown source below is asserted to produce the same public outcome: `labelId == null`, public `unknown`, no story ID, no fact ID, no confidence text, no saved row, no share/upload call, no network call.

| Source | Test fixture | Additional assertion |
|---|---|---|
| Low confidence | Everyday score 0.549 | No name appears |
| Ambiguous top two | Margin 0.090 | No “closest match” copy |
| Non-allow-listed class | Index outside allow-list | Class name never rendered |
| Face/person-like output | Person-class score 0.990 | No face data stored; no identity claim |
| Key image class | Any model output | Key only available through catalogue picker |
| Model missing/corrupt | Fake load failure | Retry / Catalogue / grown-up actions; no runtime download |
| Tensor mismatch | Wrong shape or type fake | Fail closed; no exception text |
| Inference exception | Fake throws | No stack trace in state or UI |
| Web heuristic failure | Fake heuristic exception | No server call; same unknown card |

Widget tests also assert:

- The unknown card uses calm `secondaryContainer` styling, not the parent destructive `error` token.
- Close is one tap; Back/browser back uses the same exit callback; temp file cleanup is invoked exactly once.
- **Choose from catalogue** opens only the six supported labels and saves with `source = manual` only after explicit selection.
- A supervised manual pick shows the adult note and still does not create a model suggestion.
- Deep link with an invalid `labelId` shows “I can't find that one. Browse the catalogue.” and creates no record.

## 7. Language-switching widget tests

Canonical files:

```text
test/widgets/common/language_switch_test.dart
test/widgets/story/bilingual_story_test.dart
test/widgets/story/language_switch_place_test.dart
test/widgets/story/language_switch_persistence_test.dart
test/widgets/story/language_switch_camera_test.dart
test/widgets/story/text_stays_readable_test.dart
test/services/text/bilingual_text_service_test.dart
```

### 7.1 Place preservation

Given a story opened with `discoveryId = disc.fixture`, `pageIndex = 1`, `sourceExpanded = true`, a selected fact ID, scroll offset `120`, and the illustration `illus.cup.story-02.v1`:

1. Tap **English → தமிழ் → English**.
2. Assert route string has no language argument.
3. Assert `pageIndex`, `PageController` offset, `PageStorageKey` scroll offset, `discoveryId`, `illustrationId`, selected `FactId`, and `sourceExpanded` are unchanged.
4. Assert focus remains on the language control and semantics announce the active mode.
5. Assert no `Navigator.push/pop/replace` call was recorded by `fake_navigator_observer.dart`.
6. Assert no new `DiscoveryRecord`, no extra weekly story-set entry, and no read-aloud restart from the switch itself.
7. Assert active-language text changed while no story/fact content was generated or translated on the fly.

### 7.2 Persistence and shared preference

- `AppState.setLanguageMode()` writes `curiocam.language_mode` through `fake_settings.dart`.
- Parent language preference writes the same key; no separate parent/child language state exists.
- App restart, tab switch, deep link, camera exit, and story exit all restore the same mode.
- Child toggle maps dual modes explicitly (`en-ta` → `en`, `ta-en` → `ta`); Parent can restore dual modes.
- Language is never a route argument or deep-link parameter.

### 7.3 Camera and speech side effects

- While `/explore/scan` is live, a language switch does not call `CameraController.initState`, `dispose`, or `releaseCamera`.
- A language switch stops any active utterance through `fake_tts.dart` exactly once; text remains fully visible and selectable.
- With no Tamil voice, the neutral note appears and Tamil text is not replaced by English or rasterised.
- Missing bundled font uses fallback chain and one neutral note; CI still fails if the font asset is absent.

### 7.4 Tamil rendering

- Real l10n strings from `strings_ta.dart` render with the bundled Noto Sans Tamil fake asset mapping.
- Widths 320/360/400/600/840 dp × scalers 1.0/1.3/1.6/2.0 produce no overflow, ellipsis, horizontal scroll, or clipped glyph.
- Mixed-script dual modes use separate `TextSpan` styles.
- All Tamil copy under test remains status `fluentReviewPending`; no test marks it approved.

## 8. Album deduplication tests

**Terminology guardrail:** CurioCam deduplicates repeated writes for **one save intent** by reusing the same provisional `discoveryId`. It does **not** deduplicate genuine repeat discoveries; each confirmed save is a separate `DiscoveryRecord` and history row. Tests must prove both behaviours.

Canonical files:

```text
test/repositories/discovery_repository_test.dart
test/repositories/album_repository_test.dart
test/services/album/count_reconciliation_test.dart
test/widgets/album/album_screen_test.dart
test/widgets/album/history_screen_test.dart
test/widgets/album/history_revisit_test.dart
```

### 8.1 Unit cases

| Case | Setup | Expected assertion |
|---|---|---|
| Double-tap same intent | `add(record, provisionalId: disc.fixed)` called twice | One `DiscoveryRecord`; one `CollectionEntry`; count 1; one thumbnail copy max; insert is an upsert |
| Retry after write failure | First `add` throws; retry with same provisional ID | Transaction rolled back first time; second attempt creates exactly one row; no duplicate aggregate |
| Different intent, same label | Two distinct provisional IDs | Two records; `CollectionEntry.count == 2`; second history row `isRepeat = true`; no dedupe of genuine repeat |
| Count invariant | Records 3, aggregate count 2 | Reconciliation repairs to 3 without inventing a discovery or changing IDs |
| Latest discovery | Records at different times | `latestDiscoveryId` matches newest `confirmedAt`, tie-broken by `id DESC` |
| Photo default | Save with parent opt-in off | `photoAssetId == null`; temp file deleted; no thumbnail file |
| Photo opt-in failure | Parent opt-in on but copy throws | Record still saved with `photoAssetId = null`; no orphan file; neutral confirmation |
| Delete linkage | Delete one record with a thumbnail | Row and linked file removed idempotently; deleting again is a no-op |
| Read failure | Fake DB read throws | `database.readFailed` state, not empty state or zero count |
| Write failure | Fake DB write throws | No success, no count change, rollback of both record and aggregate |

### 8.2 Widget cases

- Album shows one aggregate tile per label and a neutral count line (“Found 2 times”); no locked slots, “New” badge, progress bar, or reward.
- History shows two separate rows for two saves of the same label; the second carries only the neutral “Found before” label.
- No child-facing album/history surface loads `photoAssetId`; only bundled card art is rendered.
- EN/Tamil switch preserves album/history scroll offset, category filter, and route.
- Opening a history row passes its exact `discoveryId`; no new record is created and weekly revisit sets gain at most one story ID per ISO week.
- Database read failure renders `RecoveryCard`, never the empty album/history illustration.

## 9. Weekly date-boundary tests

Canonical files:

```text
test/services/time/week_bucket_service_test.dart
test/repositories/weekly_summary_repository_test.dart
test/services/summary/weekly_summary_service_test.dart
test/widgets/parent/weekly_summary_detail_test.dart
```

### 9.1 Exact boundary table

`WeekBucketService.weekIdForLocalDate(localDate)` uses the saved local date, never UTC `confirmedAt`.

| Local date | Weekday | Expected `weekId` | Expected stored range |
|---|---|---|---|
| `2025-12-28` | Sunday | `week.2025-W52` | `2025-12-22` – `2025-12-28` |
| `2025-12-29` | Monday | `week.2026-W01` | `2025-12-29` – `2026-01-04` |
| `2026-01-01` | Thursday | `week.2026-W01` | `2025-12-29` – `2026-01-04` |
| `2026-12-20` | Sunday | `week.2026-W51` | `2026-12-14` – `2026-12-20` |
| `2026-12-21` | Monday | `week.2026-W52` | `2026-12-21` – `2026-12-27` |
| `2026-12-27` | Sunday | `week.2026-W52` | `2026-12-21` – `2026-12-27` |
| `2026-12-28` | Monday | `week.2026-W53` | `2026-12-28` – `2027-01-03` |
| `2027-01-01` | Friday | `week.2026-W53` | `2026-12-28` – `2027-01-03` |
| `2027-01-03` | Sunday | `week.2026-W53` | `2026-12-28` – `2027-01-03` |
| `2027-01-04` | Monday | `week.2027-W01` | `2027-01-04` – `2027-01-10` |

### 9.2 Unit cases

- ISO-year differs from calendar year at year boundaries; `2027-01-01` belongs to `week.2026-W53`.
- A timezone change after save does not re-bucket the record: stored `localDate` and `weekId` remain unchanged.
- Two records with the same local week but different UTC `confirmedAt` around midnight land in the same deterministic week.
- Rebuilding the same week upserts one row; no duplicate `week.*` row is created.
- `uniqueLabelIds` counts distinct labels from that week only; repeats do not inflate it.
- `categoryIds` are fixed order `object`, then `animal`, and come from unique labels.
- `storyIdsRead` and `revisitedStoryIds` merge idempotently; repeated opens and fact-only revisits add no second ID.
- Revisit origins `album`, `albumHistory`, and `home` add to `revisitedStoryIds`; `explore` and `recognition` do not.
- Only weeks with stored rows appear in the Parent list; no 52 empty weeks are pre-created.
- Failed reads show `database.readFailed` and never write an empty week or zero stored sets.
- Deleting a discovery affects future regenerated summaries; deleting the week row removes its story sets.

### 9.3 Widget cases

- Weekly summary shows the exact English range, e.g. “Monday 21 December 2026 – Sunday 27 December 2026 (device local dates).”
- Beneath it, “Counted from discoveries saved on this device within these dates.” is visible.
- Summary notice says “It is not a test.” and no forbidden assessment/competition copy appears in UI or export.
- Unique discoveries, categories explored, and revisited stories render from fixture records only; no catalogue-only item appears.
- EN/Tamil switch preserves week, scroll offset, and section state.
- Export/share payload text equals the on-screen text exactly; no photo, EXIF, location, device ID, or assessment language is included.
- At text scaler 2.0 the range wraps without clipping; targets ≥48 dp and semantics labels are present.

## 10. Privacy-related data deletion tests

Canonical files:

```text
test/services/parent/data_deletion_service_test.dart
test/screens/parent/data_deletion_flow_test.dart
test/widgets/parent/gated_action_test.dart
test/privacy/data_deletion_test.dart
test/privacy/data_minimisation_test.dart
test/privacy/network_policy_test.dart
```

### 10.1 Unit cases

| Case | Setup | Expected assertion |
|---|---|---|
| Full scope | Fake DB/files contain all scoped data | Deletion targets discovery records, collection entries, weekly summaries, photo assets and files, local exports, photo-retention opt-in flag, and temporary captures |
| Bundled assets preserved | Same setup | Catalogue, illustrations, Tamil font, and model files are untouched |
| Preference default | Language/theme/reduced-motion present, reset checkbox off | Preferences remain after deletion |
| Reset preference option | Reset checkbox on | Preferences reset explicitly; still no account/profile created |
| Gate binding | Wrong action/target, expired token, or used token | No deletion; caller recheck blocks action |
| Second confirmation | Gate succeeds but final confirmation cancelled | No deletion; no neutral success message |
| Success path | Gate + correct action/target + fresh token + confirmation | One transaction removes rows; files deleted idempotently; neutral confirmation “Saved data on this device has been deleted.” |
| Missing files | File fake reports missing | No error, no false failure, no orphan link |
| DB failure | Fake DB transaction throws | No success message, no empty-state masquerade; files are not claimed deleted; retry is safe |
| Idempotency | Delete called twice | Second call is a no-op; no exception, no duplicate confirmation |
| Empty states restored | After success | Home recents, Album, History, and Parent summary read zero rows and show their defined empty states; no tombstone/placeholder remains |
| Week ID reuse | New save after deletion | New `week.*` row is created for genuinely new data; no old summary resurrected |
| No remote effect | Fake network client installed | No HTTP call, cloud delete, analytics event, share, or external link invocation |
| Web scope | Web fake has in-memory temp bytes and no permanent photo file | Deletion clears memory/state; no file write or network call |

Ordering contract for this spec: Drift rows are removed in one transaction first; file deletion follows and treats a missing file as success. If the DB transaction fails, the service returns a failure state and does not claim files or rows were deleted.

### 10.2 Widget cases

- `/parent/delete-data` scope screen lists exactly the local scope from `PARENT_AREA.md` §6.1 and the note that bundled catalogue/art/model are preserved.
- The exact sentence “This cannot be undone. Data is only on this device.” is present.
- **Delete everything** does not delete directly; it opens the adult gate.
- Gate copy includes “It is not a lock” and contains none of the forbidden security/authentication terms from `PARENT_AREA.md` §3.1.
- Final confirmation shows “Delete saved discoveries and summaries?”, **Cancel**, and **Delete**; **Delete** is a ≥48 dp secondary-style destructive button, not primary emphasis.
- Cancel at any step leaves all local data intact.
- Success shows the neutral confirmation only; no praise, “fresh start”, “explore more”, badge, reward, or prompt to delete again.
- After success, navigating to Home/Album/History/Parent shows the defined empty states with no zero-count masquerade.
- No child-facing Explore, Album, History, Story, or Camera surface contains a delete control.
- All controls have semantics labels, visible state, ≥48 dp targets, 2.0-scaling safety, and reduced-motion compliance.

## 11. Canonical test file list

Additive or extended under `Source-Code/test/`; no new third-party dependency:

```text
test/fixtures/catalogue_fixture.dart
test/fixtures/recognition_scores.dart
test/fixtures/local_dates.dart
test/fakes/fake_interpreter.dart
test/fakes/fake_recognition_repository.dart
test/fakes/fake_drift_database.dart
test/fakes/fake_file_system.dart
test/fakes/fake_settings.dart
test/fakes/fake_clock.dart
test/fakes/fake_tts.dart
test/fakes/fake_navigator_observer.dart

test/services/recognition/label_mapping_test.dart
test/services/recognition/model_contract_test.dart
test/services/recognition/preprocess_test.dart
test/services/recognition/recognition_matcher_test.dart
test/services/recognition/confidence_policy_test.dart
test/services/recognition/recognition_failure_paths_test.dart
test/widgets/recognition/uncertainty_card_test.dart
test/widgets/recognition/unknown_label_test.dart
test/widgets/recognition/catalogue_picker_test.dart
test/widgets/recognition/recognition_result_card_test.dart
test/no_fabrication_test.dart

test/widgets/common/language_switch_test.dart
test/widgets/story/bilingual_story_test.dart
test/widgets/story/language_switch_place_test.dart
test/widgets/story/language_switch_persistence_test.dart
test/widgets/story/language_switch_camera_test.dart
test/widgets/story/text_stays_readable_test.dart
test/services/text/bilingual_text_service_test.dart

test/repositories/discovery_repository_test.dart
test/repositories/album_repository_test.dart
test/services/album/count_reconciliation_test.dart
test/widgets/album/album_screen_test.dart
test/widgets/album/history_screen_test.dart
test/widgets/album/history_revisit_test.dart

test/services/time/week_bucket_service_test.dart
test/repositories/weekly_summary_repository_test.dart
test/services/summary/weekly_summary_service_test.dart
test/widgets/parent/weekly_summary_detail_test.dart

test/services/parent/data_deletion_service_test.dart
test/screens/parent/data_deletion_flow_test.dart
test/widgets/parent/gated_action_test.dart
test/privacy/data_deletion_test.dart
test/privacy/data_minimisation_test.dart
test/privacy/network_policy_test.dart
```

## 12. Acceptance criteria

1. `flutter analyze` reports 0 errors and `flutter test` passes with real output pasted; no result is marked passing until the toolchain exists and the command actually runs.
2. Every documented ImageNet index maps to its exact `LabelId`; duplicates, missing maps, non-allow-listed classes, and key-image classes fail closed without a guessed label.
3. Threshold boundary tests cover equality and just-below cases for 0.55, 0.65, and 0.10, and prove that confidence never changes supervision or becomes visible score/safety copy.
4. Every unknown source in §6 yields `labelId == null`, no story/fact/confidence/count/success, no saved row, and no network/upload call.
5. Language switching preserves route, page, scroll, discovery link, illustration, fact, disclosure, focus, camera controller state, and language persistence; speech stops and text stays readable.
6. Album tests prove both duplicate-save idempotency and retention of genuine repeats; reconciliation never invents a record and failed writes never show success.
7. Weekly tests prove the exact Monday–Sunday boundaries in §9.1, ISO-year crossover, no timezone re-bucketing, deterministic upserts, and no empty-week masquerade.
8. Deletion tests prove full local scope, bundled-asset preservation, gate plus second confirmation, idempotent files/rows, restored empty states, no remote call, and neutral confirmation copy.
9. No test fixture, assertion, or generated golden contains a score, drill, timer, streak, badge, reward, leaderboard, or competitive mechanic.
10. Widget tests verify ≥48 dp targets, semantics labels, 2.0 text scaling, reduced motion, EN/Tamil copy status, and absence of forbidden assessment/security language.
11. Screenshots remain real `flutter run -d chrome --web-port=8080` captures with Chrome focused/maximized; unit tests never fabricate or reuse a screenshot.
12. All tests run offline and leave no temp file, photo file, or persisted gate/consent token behind.

Still pending before implementation: plan approval, the CurioCam remote URL, the missing Flutter/JDK/Android SDK/Python toolchain, exact dependency versions, a reference modest device for performance evidence, and fluent Tamil review sign-off.
