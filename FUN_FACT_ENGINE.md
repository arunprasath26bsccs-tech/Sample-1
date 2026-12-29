# CurioCam - Fun Fact Engine

Spec only. **No Flutter/Dart code has been written.** This document defines how one validated, age-appropriate fact is shown per confirmed discovery, how parents see the source, and what happens when no fact is verified. It complements `DISCOVERY_CATALOGUE.md`, `BILINGUAL_STORYTELLING.md`, `STORY_DISCOVERY.md`, `RECOGNITION_UNCERTAINTY.md`, and `READ_ALOUD.md`.

An optional `ReadAloudBar` may speak the exact fact text in its own language; it never reads the parent source disclosure and never hides the fact. See `READ_ALOUD.md`. A missing/unverified fact is a calm fallback, not an error card, and never invents a fact (`ERROR_HANDLING.md`).

## 1. Core invariant

The fact engine shows **one** `FunFact` per confirmed `DiscoveryRecord`, in a widget separate from the fictional story.

- `contentKind = fact` always. Fiction and fact never share a card or copy block.
- A fact is eligible only when `sourceValidation = verified`.
- The source reference is **parent-facing** and offline. The child-facing card never auto-opens a browser and the app makes no network request. A separate parent-only **Open source** action is gated by `PARENT_AREA.md`.
- If no eligible fact exists, the engine shows a calm fallback. It is not an error, a wrong answer, or a penalty.
- Recognition confidence, safety metadata, and fact validation are independent. A fact never makes a safety claim.

## 2. Fact data model extension

```text
FunFact {
  id: FactId
  labelId: LabelId
  text: LocalizedText              # en, ta
  contentKind: fact
  displayOrder: int
  sourceValidation: verified | needsSourceApproval | rejected
  localizationReview: fluentReviewPending | fluentApproved | needsRevision
  source: FactSource?              # required when verified
  checkedAt: UTC datetime
  checkedBy: reviewer id
}

FactSource {
  publisher: String
  title: String
  url: String
  accessedAt: UTC datetime
  claimNote: String                # exact claim supported by the source
}
```

`verified` requires all of the following:

1. The source URL resolves and the publisher/title are recorded.
2. The source text supports the child-facing claim without extrapolation.
3. The claim is appropriate for ages 3–6 and is one short sentence.
4. No safety verdict, instruction, score, or reward appears in the fact.
5. Any number or named quantity is explicitly supported by the source.

`localizationReview` is separate. A fact may be source-verified while its Tamil copy is still `fluentReviewPending`; release remains blocked until the fluent-speaker sign-off recorded in `BILINGUAL_STORYTELLING.md` is complete.

## 3. Selection policy

```text
candidates = factsFor(labelId)
  .where(sourceValidation == verified)
  .sortedBy(displayOrder)

selectedFact = candidates.firstOrNull
selectedFact == null -> fallbackCard
```

Rules:

- v1 selects the first verified fact in stable `displayOrder`; no random reward, unlock, or rotation counter.
- If `fact.*.01` is unverified but `fact.*.02` is verified, the engine selects `fact.*.02`.
- Unverified and rejected facts stay in the catalogue as editorial records but are never rendered.
- A fact is selected from `labelId`, not from recognition confidence or a score.
- Saving a discovery does not change which fact is selected.

Current planned selections:

| `LabelId` | Selected fact | Status |
|---|---|---|
| `label.object.cup.v1` | `fact.cup.01.v1` | `verified` |
| `label.object.ball.v1` | `fact.ball.01.v1` | `verified` |
| `label.object.key.v1` | `fact.key.01.v1` | `verified` |
| `label.animal.cat.v1` | `fact.cat.01.v1` | `verified` |
| `label.animal.dog.v1` | `fact.dog.01.v1` | `verified` |
| `label.animal.bird.v1` | `fact.bird.01.v1` | `verified` |

`fact.cup.02.v1` and `fact.ball.02.v1` remain `needsSourceApproval` and are not selected.

## 4. Source reference for parents

The fact card has a collapsed **Source for grown-ups** disclosure below the fact text.

- Default state: collapsed. The child sees only the short fact.
- Expanded state: publisher, title, URL as selectable text, accessed date, and the `claimNote`.
- On this child-facing card there is no tappable web link, no `url_launcher`, and no in-app browser. Only the parent-only **Open source** action (`PARENT_AREA.md`) may call `url_launcher` after the adult gate; the app itself still makes no network request.
- The disclosure is a ≥48 dp target with a semantics label; text scales to 2.0 and follows `DESIGN_SYSTEM.md`.
- Use calm `secondaryContainer` styling. No “Learn more online” or “Click here” copy.
- The source panel is available in both child preview and saved-story views, but its label makes clear it is for a grown-up.

## 5. Validation workflow

Editors validate a fact before inclusion:

1. Resolve the source URL and record publisher, title, and access date.
2. Quote or closely paraphrase the supported claim in `claimNote`.
3. Reject extrapolation: “birds have feathers” does not become “all birds fly every day”.
4. Keep the child text to one short sentence in plain age 3–6 language.
5. Check EN and Tamil for beat parity and natural phrasing; Tamil remains `fluentReviewPending` until a fluent speaker signs off.
6. Record `checkedBy` and `checkedAt` in `DISCOVERY_CATALOGUE.md` and `CHANGELOG.md`.
7. Any text change requires revalidation; a changed claim requires a new `FactId` version (`v2`).

Rejected facts keep their `rejected` status and reason for editorial history. They are never shown, rotated in, or used as fallback content.

## 6. Current validation ledger

| Fact | Source reference | Status |
|---|---|---|
| `fact.cup.01.v1` | [Britannica: Pottery](https://www.britannica.com/art/pottery), [Britannica: Glassware – Roman Empire](https://www.britannica.com/art/glassware/The-Roman-Empire), [Britannica: Metalwork](https://www.britannica.com/topic/metalwork/16th-century-to-modern) | `verified` 2026-12-21 |
| `fact.cup.02.v1` | No source found for the handle/warm-drink claim | `needsSourceApproval` — not selected |
| `fact.ball.01.v1` | [Lenny: Sphere Speedsters teacher guide](https://www.lenny.com/material/sphere-rolling-teacher-guide-218130), [Britannica: Ball](https://britannica.com/sports/ball-sports) | `verified` 2026-12-21 |
| `fact.ball.02.v1` | No source found for the size-range claim | `needsSourceApproval` — not selected |
| `fact.key.01.v1` | [Britannica: Ward](https://www.britannica.com/technology/ward-lock-device), [Britannica: Key](https://www.britannica.com/technology/key-lock-device) | `verified` 2026-12-21 |
| `fact.key.02.v1` | [Britannica: Key](https://www.britannica.com/technology/key-lock-device), [Britannica Kids: lock and key](https://kids.britannica.com/students/article/lock-and-key/275518) | `verified` 2026-12-21 |
| `fact.cat.01.v1` | [PetMD: Facts About Cat Whiskers](https://petmd.com/cat/general-health/facts-about-cat-whiskers) | `verified` 2026-12-21 |
| `fact.cat.02.v1` | [PetMD: Cat Vision](https://www.petmd.com/cat/general-health/cat-vision) | `verified` 2026-12-21 |
| `fact.dog.01.v1` | [AKC: Chaser](https://www.akc.org/expert-advice/news/remembering-chaser-the-smartest-dog-in-the-world), [AKC: Dog Training Hand Signals](https://akc.org/expert-advice/training/understanding-your-dog-can-make-you-a-better-trainer) | `verified` 2026-12-21 |
| `fact.dog.02.v1` | [AKC: Dog’s Super Sense of Smell](https://akc.org/expert-advice/lifestyle/how-to-unleash-your-dogs-super-sense-of-smell) | `verified` 2026-12-21 |
| `fact.bird.01.v1` | [Cornell Lab: How Feathers Are Built](https://academy.allaboutbirds.org/features/all-about-feathers/how-feathers-are-built.php) | `verified` 2026-12-21 |
| `fact.bird.02.v1` | [Cornell Lab: American Robin Life History](https://allaboutbirds.org/guide/American_Robin/lifehistory) | `verified` 2026-12-21 |

Britannica Kids pages returned HTTP 403 to automated fetches; their claims were checked via indexed search results and the parent-facing URLs are recorded. All other listed URLs resolved during this review. This is source validation only; Tamil fluent review is still pending.

## 7. Friendly fallback

When a label has no verified fact, render `uncertainty_card`-adjacent calm styling with no source disclosure:

- EN: “We’re still finding a fact for this one. Let’s look again another day.”
- TA (draft, `fluentReviewPending`): “இந்தப் பொருளுக்கான உண்மை ஒன்றை நாங்கள் இன்னும் கண்டறியவில்லை. மற்றொரு நாள் மீண்டும் பார்ப்போம்.”

Fallback rules:

- Use a neutral question-mark illustration from `DESIGN_SYSTEM.md`; no red/green badge, buzzer, shake, or celebration.
- Do not say “wrong”, “unknown animal”, “danger”, or “safe”.
- Do not show a percentage, score, rank, streak, or reward.
- Do not block saving the discovery or reading the story.
- The grown-up note from `HOME_EXPLORATION.md` stays visible for supervised labels.

## 8. Files and copy keys

Additive only:

```text
FUN_FACT_ENGINE.md
lib/models/facts/fun_fact.dart
lib/services/facts/fact_validation_service.dart
lib/state/fact_state.dart
lib/widgets/fact/fun_fact_card.dart
lib/widgets/fact/parent_source_sheet.dart
lib/l10n/strings_en.dart                 # fact copy keys
lib/l10n/strings_ta.dart                 # Tamil drafts
test/services/facts/fact_selection_test.dart
test/widgets/fact/fun_fact_card_test.dart
```

| Key | English |
|---|---|
| `fact.title` | A little fact |
| `fact.sourceToggle` | Source for grown-ups |
| `fact.sourceLabel` | Grown-up reference |
| `fact.fallback` | We’re still finding a fact for this one. Let’s look again another day. |

`FactState` holds `selectedFact`, `isFallback`, and `sourceExpanded`; it does not compute safety.

## 9. Acceptance criteria

1. Every confirmed discovery shows exactly one fact card, or exactly one fallback card, and no fact appears inside fiction copy.
2. Only `sourceValidation = verified` facts are selected; `needsSourceApproval` and `rejected` facts are never rendered.
3. One verified fact exists for each of the six v1 labels; `fact.cup.02` and `fact.ball.02` are excluded until sourced.
4. The child-facing parent source disclosure exposes publisher, title, URL, access date, and claim note as selectable text with no automatic browser launch; the parent-only **Open source** action is gated per `PARENT_AREA.md` and the app makes no network call itself.
5. Every eligible fact is one age-appropriate sentence with no safety verdict, instruction, score, or unsupported number.
6. A changed fact or source requires revalidation; a changed claim requires a new FactId version.
7. Tamil strings exist for selected facts and the fallback, but release remains blocked until fluent speaker sign-off is recorded.
8. Fallback is calm, has no source panel, does not block save/story reading, and keeps the adult-supervision note.
9. Tests cover verified selection, skipped unverified fact, rejected fact, missing label, source disclosure toggle, and fallback rendering.
10. ≥48 dp targets, 2.0 text scaling, semantics labels, and reduced motion follow `DESIGN_SYSTEM.md`.
11. Optional read-aloud speaks only the exact fact text in its own language, never the parent source disclosure, and never hides the fact (`READ_ALOUD.md`).

Still pending before implementation: plan approval, the CurioCam remote URL, the missing Flutter/JDK/Android SDK/Python toolchain, and fluent Tamil review sign-off.
