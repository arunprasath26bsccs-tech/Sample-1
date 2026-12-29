# CurioCam - Discovery Content Catalogue

Content specification. **No Flutter/Dart code has been written.** This is the canonical content map for the six supported labels. It complements `ARCHITECTURE.md`, `RECOGNITION_MODEL.md`, `STORY_DISCOVERY.md`, and `RECOGNITION_UNCERTAINTY.md`.

## 1. Content rules

1. **Supported labels are fixed:** cup, ball, key, cat, dog, bird. IDs come from `ARCHITECTURE.md` and never change.
2. **Fiction and fact are separate models.** `BilingualStory` / `StoryPage` contain original fictional narrative. `FunFact` contains factual trivia with a source note. The UI renders them in different widgets and never blends them.
3. **No factual claims inside stories.** Stories use playful language and may personify objects, but any verifiable claim belongs only in `FunFact`.
4. **Tamil is a first-class field**, never part of an ID. All Tamil copy is bundled in `strings_ta.dart` / catalogue constants.
5. **Safety metadata** (`supervision`, `adultNoteEn`, `adultNoteTa`) comes from `HOME_EXPLORATION.md` and is independent of recognition confidence.
6. Illustrations are **self-authored CC0-1.0** in v1; no third-party asset licences to manage. Font remains Noto Sans Tamil (OFL).
7. Review status is explicit: EN copy internally reviewed; Tamil copy script/consistency reviewed, **fluent-speaker sign-off required before release**; each fact carries a `sourceValidation` status and only `verified` facts are eligible for display.

## 2. Label index

| `LabelId` | EN name | Tamil name | Category | Supervision | Story | Facts | Illustration prefix |
|---|---|---|---|---|---|---|---|
| `label.object.cup.v1` | Cup | கோப்பை | `object` | `everyday` | `story.cup.v1` | `fact.cup.01.v1`, `fact.cup.02.v1` | `illus.cup.*` |
| `label.object.ball.v1` | Ball | பந்து | `object` | `everyday` | `story.ball.v1` | `fact.ball.01.v1`, `fact.ball.02.v1` | `illus.ball.*` |
| `label.object.key.v1` | Key | சாவி | `object` | `everyday` (catalogue/manual only) | `story.key.v1` | `fact.key.01.v1`, `fact.key.02.v1` | `illus.key.*` |
| `label.animal.cat.v1` | Cat | பூனை | `animal` | `adultSupervise` | `story.cat.v1` | `fact.cat.01.v1`, `fact.cat.02.v1` | `illus.cat.*` |
| `label.animal.dog.v1` | Dog | நாய் | `animal` | `adultSupervise` | `story.dog.v1` | `fact.dog.01.v1`, `fact.dog.02.v1` | `illus.dog.*` |
| `label.animal.bird.v1` | Bird | பறவை | `animal` | `adultSupervise` | `story.bird.v1` | `fact.bird.01.v1`, `fact.bird.02.v1` | `illus.bird.*` |

`label.object.key.v1` has no ImageNet mapping (`RECOGNITION_MODEL.md`); it is reachable only through Explore or **Choose from catalogue**.

## 3. Fictional story content

Each story has exactly two original pages. `contentKind = fiction`. Page IDs follow `page.{slug}.{nn}.v1`.

### `story.cup.v1` — for `label.object.cup.v1`

| `PageId` | English fiction | Tamil fiction | Illustration |
|---|---|---|---|
| `page.cup.01.v1` | Little Cup sat on a shelf. “I can hold a drink,” it whispered, “but I need a friendly hand to go walking.” | சிறு கோப்பை ஒரு அலமாரியில் அமர்ந்திருந்தது. “நான் ஒரு பானத்தை வைத்துக் கொள்ள முடியும்,” என்றது அது மெல்ல, “ஆனால் நடக்க நண்பனான ஒரு கை வேண்டும்.” | `illus.cup.story-01.v1` |
| `page.cup.02.v1` | A hand lifted Cup gently. They rested together, and Cup felt happy to help. | ஒரு கை கோப்பையை மென்மையாக உயர்த்தியது. அவர்கள் ஒன்றாக ஓய்வெடுத்தனர்; உதவ முடிந்ததில் கோப்பை மகிழ்ச்சி அடைந்தது. | `illus.cup.story-02.v1` |

### `story.ball.v1` — for `label.object.ball.v1`

| `PageId` | English fiction | Tamil fiction | Illustration |
|---|---|---|---|
| `page.ball.01.v1` | Ball rolled across the floor and bumped into a sleepy shoe. “Sorry,” said Ball. “I was just practising my roll.” | பந்து தரையில் உருண்டு, தூங்கிக்கொண்டிருந்த ஒரு ஷூவைத் தட்டியது. “மன்னிக்கவும்,” என்றது பந்து. “நான் உருண்டு பழகுவதுதான்.” | `illus.ball.story-01.v1` |
| `page.ball.02.v1` | The shoe laughed. They made a soft path together, and Ball rolled slower so everyone could join. | ஷூ சிரித்தது. அவர்கள் ஒன்றாக மென்மையான பாதையை உருவாக்கினர்; அனைவரும் சேரலாம் என பந்து மெதுவாக உருண்டது. | `illus.ball.story-02.v1` |

### `story.key.v1` — for `label.object.key.v1`

| `PageId` | English fiction | Tamil fiction | Illustration |
|---|---|---|---|
| `page.key.01.v1` | Key jingled in a drawer. “I open one special door,” it said. “I like knowing which one is mine.” | சாவி ஒரு டிராயரில் கிலுகிலுப்பது. “நான் ஒரு சிறப்பான கதவைத் திறக்கிறேன்,” என்றது அது. “எனக்குச் சொந்தமானது எது என்பது எனக்குத் தெரியும்.” | `illus.key.story-01.v1` |
| `page.key.02.v1` | A grown-up held Key carefully. Click went the lock, and the door opened with a soft little sound. | ஒரு பெரியவர் சாவியை கவனமாகப் பிடித்தார். பூட்டு “க்ளிக்” எனச் சத்தமிட்டது; கதவு மெதுவான ஓசையுடன் திறந்தது. | `illus.key.story-02.v1` |

### `story.cat.v1` — for `label.animal.cat.v1`

| `PageId` | English fiction | Tamil fiction | Illustration |
|---|---|---|---|
| `page.cat.01.v1` | Cat tiptoed to a sunbeam. “This warm square is my little stage,” it purred. | பூனை சூரிய ஒளிக்கோடு நோக்கி மெதுவாக நடந்தது. “இந்த சூடான சதுரம் என் சிறு மேடை,” என்றது அது முறுமுறுத்து. | `illus.cat.story-01.v1` |
| `page.cat.02.v1` | It stretched, blinked, and decided the best show of the day was a quiet nap. | அது நீட்டி, கண்ணை மூடி, தினத்தின் சிறந்த நிகழ்ச்சி அமைதியான உறக்கம் என முடிவு செய்தது. | `illus.cat.story-02.v1` |

### `story.dog.v1` — for `label.animal.dog.v1`

| `PageId` | English fiction | Tamil fiction | Illustration |
|---|---|---|---|
| `page.dog.01.v1` | Dog trotted to the door with a wagging tail. “A walk means new smells,” it thought happily. | நாய் வாலை ஆட்டியபடி கதவருகே ஓடியது. “நடை என்றால் புதிய மணங்கள்,” என அது சந்தோஷமாக நினைத்தது. | `illus.dog.story-01.v1` |
| `page.dog.02.v1` | A grown-up clipped on the lead. Dog walked slowly, noticing every leaf and every kind hello. | ஒரு பெரியவர் கயிற்றை இணைத்தார். நாய் மெதுவாக நடந்து, ஒவ்வொரு இலையையும் ஒவ்வொரு அன்பான வாழ்த்தையும் கவனித்தது. | `illus.dog.story-02.v1` |

### `story.bird.v1` — for `label.animal.bird.v1`

| `PageId` | English fiction | Tamil fiction | Illustration |
|---|---|---|---|
| `page.bird.01.v1` | Bird hopped from branch to branch. “My feathers are light,” it chirped, “so the sky feels close.” | பறவை கிளையிலிருந்து கிளைக்குத் தாவியது. “என் இறகுகள் இலகுவானவை,” என்றது அது கீச்சிட்டு, “என வானம் அருகில் இருப்பதுபோலும்.” | `illus.bird.story-01.v1` |
| `page.bird.02.v1` | It listened to the morning, found a soft twig, and built a tiny nest with patient beak-taps. | அது காலையைக் கேட்டது, மென்மையான கிள்ளைக் கண்டது, பொறுமையான கொக்கி தட்டல்களுடன் ஒரு சிறு கூடு கட்டியது. | `illus.bird.story-02.v1` |

## 4. Factual trivia content

`contentKind = fact`. Exactly two facts per label. `FunFactEngine` selects the first `sourceValidation = verified` fact in stable order; unverified facts stay in the catalogue but are not shown. No unlock or counter.

| `FactId` | `LabelId` | English fact | Tamil fact | Source note |
|---|---|---|---|---|
| `fact.cup.01.v1` | `label.object.cup.v1` | Cups can be made from clay, glass, or metal. | கோப்பைகள் களிமண், கண்ணாடி அல்லது உலோகம் போன்றவற்றால் செய்யப்படலாம். | `verified` 2026-12-21 — [Britannica: Pottery](https://www.britannica.com/art/pottery), [Glassware: Roman Empire](https://www.britannica.com/art/glassware/The-Roman-Empire), [Metalwork](https://www.britannica.com/topic/metalwork/16th-century-to-modern). Plastic claim removed. |
| `fact.cup.02.v1` | `label.object.cup.v1` | A handle lets fingers hold a cup while the drink inside is warm. | கைப்பிடி இருப்பதால், பானம் சூடாக இருக்கும்போதும் விரல்கள் கோப்பையைப் பிடிக்க முடியும். | `needsSourceApproval` — no source found; not selected. |
| `fact.ball.01.v1` | `label.object.ball.v1` | A ball rolls easily because its shape has no corners. | பந்து எளிதாக உருண்டுகிறது, ஏனெனில் அதன் வடிவத்தில் மூலைகள் இல்லை. | `verified` 2026-12-21 — [Lenny: Sphere Speedsters teacher guide](https://www.lenny.com/material/sphere-rolling-teacher-guide-218130), [Britannica: Ball](https://britannica.com/sports/ball-sports). |
| `fact.ball.02.v1` | `label.object.ball.v1` | Balls come in many sizes, from tiny balls to huge beach balls. | பந்துகள் சிறு பந்துகள் முதல் பெரிய கடற்கரைப் பந்துகள் வரை பல அளவுகளில் உள்ளன. | `needsSourceApproval` — no source found; not selected. |
| `fact.key.01.v1` | `label.object.key.v1` | Keys open locks by matching the shape inside the lock. | சாவிகள் பூட்டினுள் உள்ள வடிவத்துடன் பொருந்தி பூட்டைத் திறக்கின்றன. | `verified` 2026-12-21 — [Britannica: Ward](https://www.britannica.com/technology/ward-lock-device), [Britannica: Key](https://www.britannica.com/technology/key-lock-device). |
| `fact.key.02.v1` | `label.object.key.v1` | People have used keys for thousands of years. | மக்கள் சாவிகளை ஆயிரக்கணக்கான ஆண்டுகளாகப் பயன்படுத்தி வருகின்றனர். | `verified` 2026-12-21 — [Britannica: Key](https://www.britannica.com/technology/key-lock-device), [Britannica Kids: lock and key](https://kids.britannica.com/students/article/lock-and-key/275518). |
| `fact.cat.01.v1` | `label.animal.cat.v1` | Cats use their whiskers to feel narrow spaces. | பூனைகள் குறுகிய இடங்களை உணர தமது மீசை மயிர்களைப் பயன்படுத்துகின்றன. | `verified` 2026-12-21 — [PetMD: Facts About Cat Whiskers](https://petmd.com/cat/general-health/facts-about-cat-whiskers). |
| `fact.cat.02.v1` | `label.animal.cat.v1` | In dim light, the dark part of a cat's eye widens to let in more light. | மங்கலான ஒளியில், பூனையின் கண்ணின் கருப்புப் பகுதி அகல்ந்து அதிக ஒளியை உள்ளே அனுமதிக்கிறது. | `verified` 2026-12-21 — [PetMD: Cat Vision](https://www.petmd.com/cat/general-health/cat-vision). |
| `fact.dog.01.v1` | `label.animal.dog.v1` | Dogs can learn many words and hand signals from people. | நாய்கள் மக்களிடமிருந்து பல வார்த்தைகளையும் கை சமிக்ஞைகளையும் கற்றுக்கொள்ள முடியும். | `verified` 2026-12-21 — [AKC: Chaser](https://www.akc.org/expert-advice/news/remembering-chaser-the-smartest-dog-in-the-world), [AKC: Dog Training Hand Signals](https://akc.org/expert-advice/training/understanding-your-dog-can-make-you-a-better-trainer). |
| `fact.dog.02.v1` | `label.animal.dog.v1` | A dog's sense of smell is much stronger than a person's. | நாயின் மணம் உணரும் திறன் மனிதனுடையதை விட மிக அதிகம். | `verified` 2026-12-21 — [AKC: Dog’s Super Sense of Smell](https://akc.org/expert-advice/lifestyle/how-to-unleash-your-dogs-super-sense-of-smell). |
| `fact.bird.01.v1` | `label.animal.bird.v1` | Birds have feathers that help them fly and stay warm. | பறவைகளுக்கு இறகுகள் உள்ளன; அவை பறக்க உதவுகின்றன, சூடாகவும் இருக்க உதவுகின்றன. | `verified` 2026-12-21 — [Cornell Lab: How Feathers Are Built](https://academy.allaboutbirds.org/features/all-about-feathers/how-feathers-are-built.php). |
| `fact.bird.02.v1` | `label.animal.bird.v1` | Many birds build nests from twigs, grass, and leaves. | பல பறவைகள் கிளைகள், புல் மற்றும் இலைகளால் கூடு கட்டுகின்றன. | `verified` 2026-12-21 — [Cornell Lab: American Robin Life History](https://allaboutbirds.org/guide/American_Robin/lifehistory). |

Facts never include safety advice. The grown-up note is authored separately in `HOME_EXPLORATION.md`. Source validation is separate from Tamil fluent review; all Tamil fact copy remains `fluentReviewPending`.

## 5. Illustration and reference manifest

Path derivation:

- `illus.{slug}.{role}.v{n}` → `Source-Code/assets/illustrations/{slug}_{role}_v{n}.png`
- `ref.{slug}.{nn}.v{n}` → `Source-Code/assets/reference/{slug}_{nn}_v{n}.jpg`

| Slug | Card illustration | Story illustrations | Reference images (heuristic fallback) | Licence |
|---|---|---|---|---|
| `cup` | `illus.cup.card.v1` | `illus.cup.story-01.v1`, `illus.cup.story-02.v1` | `ref.cup.01.v1`, `ref.cup.02.v1` | CC0-1.0, CurioCam original |
| `ball` | `illus.ball.card.v1` | `illus.ball.story-01.v1`, `illus.ball.story-02.v1` | `ref.ball.01.v1`, `ref.ball.02.v1` | CC0-1.0, CurioCam original |
| `key` | `illus.key.card.v1` | `illus.key.story-01.v1`, `illus.key.story-02.v1` | `ref.key.01.v1`, `ref.key.02.v1` | CC0-1.0, CurioCam original |
| `cat` | `illus.cat.card.v1` | `illus.cat.story-01.v1`, `illus.cat.story-02.v1` | `ref.cat.01.v1`, `ref.cat.02.v1` | CC0-1.0, CurioCam original |
| `dog` | `illus.dog.card.v1` | `illus.dog.story-01.v1`, `illus.dog.story-02.v1` | `ref.dog.01.v1`, `ref.dog.02.v1` | CC0-1.0, CurioCam original |
| `bird` | `illus.bird.card.v1` | `illus.bird.story-01.v1`, `illus.bird.story-02.v1` | `ref.bird.01.v1`, `ref.bird.02.v1` | CC0-1.0, CurioCam original |
| `album` | `illus.album.empty.v1` | — | — | CC0-1.0, CurioCam original |

Illustration requirements:

- Soft rounded shapes, 2–4 colours, friendly faces where appropriate, no sharp/scary imagery.
- Export PNG at `@2x`/`@3x`; register every path in `pubspec.yaml`.
- No text baked into images; EN/Tamil copy stays in `Text` widgets.
- Meaningful illustrations carry active-language semantics labels; decorative shapes are excluded.
- `Source-Code/assets/illustrations/LICENSES.md` records the CC0-1.0 dedication and attribution.
- Descriptive EN/Tamil accessibility label IDs for all 19 illustrations are specified in `ILLUSTRATION_LANGUAGE_SWITCHING.md`; Tamil labels remain `fluentReviewPending`.

## 6. Review workflow

| Field | Status | Owner / gate |
|---|---|---|
| English names, stories, facts | Internal review complete | Content review before M2 freeze |
| Tamil names | `fluentReviewPending` (script/consistency checked) | Fluent Tamil speaker sign-off required |
| Tamil stories and facts | `fluentReviewPending` (draft, script-checked) | Fluent Tamil speaker sign-off required |
| Fact source validation | 10 `verified`, 2 `needsSourceApproval` (`fact.cup.02`, `fact.ball.02`) | Only `verified` facts eligible; see `FUN_FACT_ENGINE.md` |
| Illustration licence | CC0-1.0 self-authored | Licence file committed with assets |

Nothing is marked `approved` until a fluent Tamil speaker signs off as described in `BILINGUAL_STORYTELLING.md` and the sign-off is recorded in `CHANGELOG.md`.

## 7. Files

Additive only:

```text
DISCOVERY_CATALOGUE.md
FUN_FACT_ENGINE.md
ILLUSTRATION_LANGUAGE_SWITCHING.md
lib/models/catalog/catalog_data.dart       # compiled constants from this document
lib/models/facts/fun_fact.dart             # sourceValidation + localizationReview
Source-Code/assets/illustrations/           # 19 PNGs (18 label + 1 album empty) + LICENSES.md
Source-Code/assets/reference/               # 12 reference JPGs
test/models/catalogue_integrity_test.dart
test/services/facts/fact_selection_test.dart
```

No new dependency. `CatalogRepository` exposes this read-only data; no database or network access is involved.

## 8. Acceptance criteria

1. Six labels expose stable IDs, reviewed EN names, Tamil names, category, and supervision metadata.
2. Each label has exactly one two-page original bilingual story and exactly two separate factual trivia entries.
3. No story page contains a verifiable factual claim; no fun fact contains fictional narrative, safety advice, or an unverified claim.
4. Tamil strings are present for every name, page, and fact and pass fluent-speaker sign-off before release.
5. Every illustration and reference image has a stable ID, path, role, and CC0-1.0 licence record.
6. `label.object.key.v1` is catalogue/manual-only and is never a model suggestion.
7. No catalogue field contains score, points, rank, streak, reward, or safety verdict.
8. `catalogue_integrity_test.dart` verifies unique IDs, referential integrity, asset-path registration, fact/story separation, and that only source-verified facts are selectable.
9. Every selected fact has a recorded source URL, publisher, claim note, and `verified` date.

Still pending before implementation: plan approval, the CurioCam remote URL, and the missing Flutter/JDK/Android SDK/Python toolchain.
