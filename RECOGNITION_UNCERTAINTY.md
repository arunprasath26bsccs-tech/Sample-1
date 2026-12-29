# CurioCam - Recognition Uncertainty

Spec only. **No Flutter/Dart code has been written.** This document defines when a suggested label may be shown, how unknown results are presented, and the hard rule that recognition never makes a safety judgement. It complements `RECOGNITION_MODEL.md`, `CAMERA_INTERFACE.md`, `HOME_EXPLORATION.md`, `STORY_DISCOVERY.md`, and `AUTOMATED_TESTING.md`.

## 1. Core invariant

Recognition suggests **content**, never **safety**, and never identifies a face or person; any non-allow-listed output is simply `unknown` (`CHILD_PRIVACY_SAFETY.md`).

- The model may only propose a `LabelId` from the supported catalogue.
- Safety status comes exclusively from the bundled `ObjectLabel.supervision` field defined in `HOME_EXPLORATION.md`.
- Confidence is an internal filter for *whether to show a suggestion*. It is never shown to the child and never used to mark something safe or unsafe.
- An unknown result means **“not recognised yet”**, not “safe”, not “unsafe”, and not “wrong”.

## 2. Decision policy

`ConfidencePolicyService` receives a `RecognitionResult` plus the resolved `ObjectLabel` and returns one of three UI states.

| UI state | Condition | Shown to child | Available actions |
|---|---|---|---|
| `suggested` | Top allowlisted index ≥ `0.55`, label `supervision = everyday`, and top-two margin ≥ `0.10` | Suggested EN/Tamil name, story, one fact | **Save discovery**, **Try again**, **Choose from catalogue**, Close |
| `suggestedWithAdult` | Top allowlisted index ≥ `0.65`, label `supervision = adultSupervise`, and margin ≥ `0.10` | Suggested EN/Tamil name plus “Let’s check this with a grown-up.” | **Ask a grown-up**, **Choose from catalogue**, **Try again**, Close. **No Save.** |
| `unknown` | No allowlisted index; or score below the relevant threshold; or top-two margin < `0.10`; or tensor/contract failure | “I’m not sure yet.” No suggested name, no story header, no save bar | **Try again**, **Choose from catalogue**, **Ask a grown-up**, Close |

Rules:

1. Thresholds are minimums for *showing a suggestion*, not safety gates. A supervised item remains supervised even at `0.99` confidence.
2. The higher `0.65` threshold for supervised labels reduces false suggestions about animals; it does not make the animal safe.
3. `maxResults = 3` from `RECOGNITION_MODEL.md` supplies the margin check. If two allowed labels are close, the app says it is unsure rather than guessing.
4. `label.object.key.v1` has no ImageNet mapping; it can never appear as a model suggestion. It remains available through **Choose from catalogue**.
5. Tensor mismatch, model load failure, or heuristic failure all collapse to public `unknown` with `labelId = null`; the internal reason only selects neutral “I couldn't check this photo” copy, never a label, confidence value, error stack, or remote fallback (`ERROR_HANDLING.md`).

## 3. Unknown presentation

Unknown card copy:

- EN: “I’m not sure yet. Try again, choose from the catalogue, or ask a grown-up.”
- TA: Tamil equivalent from `strings_ta.dart`.
- Category label: “Not recognised yet” / Tamil equivalent — never “Unknown animal”, “Danger”, or “Safe”.

Visual rules:

- Use a calm `secondaryContainer` card with a neutral question-mark illustration.
- No score bar, percentage, stars, thumbs-up/down, red/green badge, or “wrong” text.
- No celebration, shake, or buzzer on failure.
- The adult-supervision note from `HOME_EXPLORATION.md` stays visible.
- Language mode is preserved; Tamil text is selectable and scales to 2.0.

## 4. Actions

### Confirm / Save discovery

- Available **only** in `suggested` state, or after an adult completes a manual catalogue pick for a supervised label.
- Creates a `DiscoveryRecord` with `source = recognition` or `source = manual`, `labelId`, `languageMode`, `confirmedAt`, `localDate`, `weekId`, and `photoAssetId = null` by default. Parent opt-in may attach a ≤512 px local thumbnail. See `COLLECTIBLE_ALBUM.md`.
- Idempotent: double-tap cannot create two records.
- Neutral confirmation: “Saved to family album.” No streak, badge, or reward.

### Try again

- Returns to `/explore/scan` live preview or keeps the last frame for recapture.
- Discards the temporary photo per `CAMERA_INTERFACE.md`.
- No attempt counter, no “wrong” feedback, no penalty.

### Choose from catalogue

- Opens the supported catalogue list only: cup, ball, key, cat, dog, bird.
- Manual selection is an explicit content choice, not a model result.
- Saves with `source = manual`; if the chosen label is `adultSupervise`, attach `adultNoteEn` / `adultNoteTa` and still show the grown-up note.
- No reward on any manual path.

### Ask a grown-up

- Stops the recognition flow without saving.
- Returns to Explore or leaves the result card open for an adult to use **Choose from catalogue**.
- No record, no score, no praise for approaching anything.

## 5. Safety authority

| Question | Answer | Source of truth |
|---|---|---|
| Is this a cup / cat / etc.? | Model suggestion, only if confidence is adequate | `RecognitionResult.labelId` + confidence policy |
| Should a grown-up be involved? | Yes if `supervision = adultSupervise` | Bundled `ObjectLabel.supervision` |
| Is this object safe to touch or approach? | **The app never answers this** | No model, no confidence, no UI verdict |
| What about an unknown object? | Treat as not recognised; keep adult note visible | `unknown` state |

Explicitly forbidden:

- `safe`, `unsafe`, `okay to touch`, `you can approach`, or `brave explorer` copy.
- Using a high confidence score to suppress the adult note.
- Using a low confidence score to label something dangerous.
- Any instruction to move closer, pick up, or touch an animal or unfamiliar object.
- Any reward for handling a risky or unknown item.

## 6. State and files

Additive only:

```text
lib/services/recognition/confidence_policy_service.dart
lib/widgets/recognition/uncertainty_card.dart
lib/widgets/recognition/catalogue_picker.dart
lib/state/recognition_state.dart          # extended with uncertaintyState
lib/l10n/strings_en.dart                  # uncertainty + unknown copy
lib/l10n/strings_ta.dart                  # Tamil equivalents
test/services/recognition/confidence_policy_test.dart
test/services/recognition/recognition_failure_paths_test.dart
test/widgets/recognition/uncertainty_card_test.dart
test/widgets/recognition/unknown_label_test.dart
test/widgets/recognition/catalogue_picker_test.dart
test/widgets/recognition/recognition_result_card_test.dart
```

Canonical table-driven boundary and unknown-source cases are in `AUTOMATED_TESTING.md` §§5–6; each asserts `labelId == null`, no story/fact/confidence/count/success, no saved row, and no network/upload call.

`RecognitionState` holds `uncertaintyState`, `suggestedLabelId`, and `isSaving`; it does not compute safety. Screens only render the state and emit navigation intents.

### Copy keys

| Key | English |
|---|---|
| `rec.unknown` | I’m not sure yet. Try again, choose from the catalogue, or ask a grown-up. |
| `rec.notRecognised` | Not recognised yet |
| `rec.suggested` | I think this is a {name}. |
| `rec.confirm` | Save discovery |
| `rec.retry` | Try again |
| `rec.catalogue` | Choose from catalogue |
| `rec.askGrownUp` | Ask a grown-up |
| `rec.supervised` | Let’s check this with a grown-up. |

## 7. Acceptance criteria

1. No suggested name appears below the configured confidence thresholds or when the top two allowed labels are ambiguous.
2. `unknown` is clearly labelled as “not recognised yet” and offers Retry, Catalogue, Ask a grown-up, and Close.
3. Supervised labels always show the grown-up gate regardless of confidence; no child-facing Save button appears.
4. Confidence is never displayed as a score, bar, percentage, or reward.
5. Safety status comes only from `ObjectLabel.supervision`; changing confidence never changes supervision.
6. No UI text uses `safe`, `unsafe`, `touch`, `approach`, `brave`, `danger`, or similar verdicts for recognised or unknown items.
7. Manual catalogue selection saves with `source = manual` and attaches the adult note for supervised labels.
8. Retry and Close discard temporary photos with no penalty or counter.
9. Tamil text, semantics labels, ≥48 dp targets, text scaling to 2.0, and reduced motion follow `DESIGN_SYSTEM.md`.
10. Widget/unit tests cover adequate, low-confidence, ambiguous, supervised-high-confidence, and unknown cases.
11. `AUTOMATED_TESTING.md` §§5–6 boundary tests cover equality and just-below values for 0.55, 0.65, and 0.10; no test displays confidence or introduces safety/verdict copy, and all unknown sources yield the same honest card.

Still pending before implementation: plan approval, the CurioCam remote URL, and the missing Flutter/JDK/Android SDK/Python toolchain.
