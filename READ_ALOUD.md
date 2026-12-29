# CurioCam - Optional Read-Aloud (Text to Speech)

Spec only. **No Flutter/Dart code has been written.** This document defines optional English and Tamil read-aloud for bilingual story pages and fun facts using voices already installed on the device. It complements `BILINGUAL_STORYTELLING.md`, `STORY_DISCOVERY.md`, `FUN_FACT_ENGINE.md`, `ILLUSTRATION_LANGUAGE_SWITCHING.md`, `PARENT_AREA.md`, `DESIGN_SYSTEM.md`, `ARCHITECTURE.md`, `IMPLEMENTATION_PLAN.md`, and `CHILD_PRIVACY_SAFETY.md`.

## 1. Core invariants

1. Read-aloud is **optional and off by default**. No content requires audio; every word stays visible and readable with audio off.
2. Only **device-installed, offline voices** are used. No cloud TTS, no downloaded voices or models, no network request, no account, no audio file stored.
3. Play, Pause, and Stop are always reachable where supported; only one utterance plays at a time.
4. If Tamil voice is unavailable, the app says so neutrally and keeps Tamil text fully readable. It never reads Tamil with an English voice.
5. Read-aloud is an accessibility enhancement, **not a replacement for screen readers or semantics labels**. Both remain available independently.
6. No autoplay, listen streak, listening time, progress meter, "listen to unlock", reward, or comparison.
7. Tamil copy is drafted with status `fluentReviewPending` until a fluent reviewer signs off.

## 2. Scope

Read-aloud applies to **story page text** and the **single validated fun fact** in `STORY_DISCOVERY.md` and `FUN_FACT_ENGINE.md`.

Out of scope for v1: Home recents, catalogue card names, album/history rows, weekly summaries, parent source disclosure, recognition prompts, and safety notes. Those remain readable text with normal semantics; adding audio later must follow this spec.

### 2.1 Speakable blocks

Every read-aloud target is an immutable `SpeakableBlock`:

| Field | Type | Notes |
|---|---|---|
| `blockId` | `String` | Stable, e.g. `story.cup.page.1.en` or `fact.cup.01.v1.ta` |
| `text` | `String` | The exact visible text; never a separate spoken script |
| `speechLanguage` | `SpeechLanguage` | `en` or `ta`, derived from the text's own language |

Rules:

- Spoken text is the **same string** rendered on screen, resolved through `BilingualTextService`. No simplified or rewritten spoken version exists, so audio cannot diverge from approved copy.
- In single-language modes, one block per story page / fact. In dual modes (`en-ta`, `ta-en`), each language block has its own control; there is no automatic cross-language playback.
- `speechLanguage` follows the block content, not `LanguageMode`. Switching mode never changes which voice a block needs.

## 3. Voice resolution

`ReadAloudService` queries device voices through `flutter_tts` (`getVoices`, `getLanguages`, `isLanguageAvailable`) when a read-aloud control is first shown and whenever Parent preferences change.

| Language | Preferred locales in order | Fallback |
|---|---|---|
| English (`en`) | `en-IN`, `en-US`, `en-GB` | any locale starting `en` |
| Tamil (`ta`) | `ta-IN`, `ta-LK`, `ta-SG` | any locale starting `ta` |

Rules:

1. Prefer an exact locale match, then a language-prefix match, then the platform default **only if its locale matches the required language**.
2. **Never** fall back from `ta` to an English voice. Tamil text with no Tamil voice is reported as unavailable (§5).
3. On Android, reject any voice whose `network_required` flag is true. Offline-only is non-negotiable.
4. Cache availability for the app session; do not re-query on every tap. Re-query once when the parent changes the read-aloud preference.
5. If the TTS engine itself is absent or initialisation fails, set `engineUnavailable` and disable all read-aloud controls neutrally.
6. Voice names/locales are never displayed as a "quality" or "level" indicator; a simple "Voice from this device" note is sufficient.

## 4. Controls and states

### 4.1 Widget

`ReadAloudBar` sits directly beneath the story page text and beneath the fun fact card. It contains:

- **Play** (label changes to **Resume** after Pause) — speaks `SpeakableBlock.text`.
- **Pause** — shown only when `supportsPause` is true.
- **Stop** — returns to idle and clears any speaking indicator.
- A neutral `VoiceUnavailableNote` when the required voice is missing (§5).

Each button is ≥48 dp with icon **and** text label, a combined semantics label, and visible state that does not rely on colour alone. `Play` and `Stop` are always present when a voice is available; `Pause` is present only where supported.

### 4.2 State machine

`ReadAloudStatus`: `idle`, `loadingVoices`, `ready`, `speaking`, `paused`, `voiceUnavailable`, `engineUnavailable`, `error`.

```text
idle/ready --Play--> speaking --completion--> ready
speaking --Pause--> paused --Resume--> speaking
speaking/paused --Stop--> ready
any --navigate away / background / language change--> stop() -> ready
any --new Play on another block--> stop previous -> speaking new
```

- `ReadAloudState` exposes `status`, `activeBlockId`, `speechLanguage`, `voiceAvailable`, and `supportsPause`. It never stores audio, transcripts, counters, or timestamps.
- Pause support is capability-detected. On Android, pause relies on SDK 26+ speech marks; the project's `minSdkVersion` is 24, so **Pause is hidden on API 24/25** and only Play/Stop are shown. On Web and iOS, pause is shown. If a platform reports otherwise, the service follows the detected capability.
- No elapsed-time display, progress bar, or waveform. A small icon change (and, if reduced motion is off, a gentle pulse) indicates speaking; reduced motion removes the pulse.

### 4.3 Lifecycle

- Stop speech when leaving the story screen, switching tabs, backgrounding the app, changing `LanguageMode`, or disposing the widget.
- Only one `FlutterTts` instance exists app-wide, injected through `ServiceLocator`.
- `awaitSpeakCompletion(true)` is used so state follows real completion callbacks (`setStartHandler`, `setCompletionHandler`, `setCancelHandler`, `setErrorHandler`, `setPauseHandler`, `setContinueHandler`). A cancel or error returns to `ready` without an alarming message.

## 5. Unavailable Tamil voices

When no offline `ta*` voice exists:

- `status = voiceUnavailable` for Tamil blocks only. English blocks remain playable.
- The Tamil block's Play button is disabled with a visible, non-red note:

  > “A Tamil voice isn't available on this device. You can still read the Tamil text.”

- No download/install prompt, no link, no "unsupported" error dialog, no retry spam, and no substitution voice.
- The Tamil text itself is unchanged, fully visible, selectable, and screen-reader accessible.
- This note is also shown in Parent preferences under the read-aloud setting so the parent knows before visiting a story.

## 6. Keeping content readable without audio

- Text is rendered normally whether `readAloudEnabled` is true or false; audio never hides, replaces, shrinks, or gates it.
- Any optional current-sentence tint uses a background colour with unchanged text contrast; it never removes text from the accessibility tree.
- Screen readers continue to read all text via existing semantics labels; TTS is additive and can be turned off at any moment.
- No content is audio-only. A child can complete every flow (explore, story, fact, save, album, summary) with sound off.
- With dual-language modes, both language texts remain visible even if only one voice is available.

## 7. Parent preference

In `/parent/preferences` (`PARENT_AREA.md`):

| Setting | Default | Notes |
|---|---|---|
| **Read aloud** | `false` | Off until the parent opts in; stored in `SettingsRepository` |
| **Slower speech** | `false` | Fixed comfortable rate vs slower rate; no slider or score |
| **Voice source note** | static | “Voices come from this device. If a Tamil voice is not installed, Tamil text stays readable.” |

No adult gate is required for these local preferences. Changing them re-queries voice availability once and stops any active speech.

## 8. Models, services, and state

| Item | Location | Responsibility |
|---|---|---|
| `SpeakableBlock` | `models/speech/speakable_block.dart` | Immutable block ID, exact text, `speechLanguage` |
| `SpeechLanguage`, `ReadAloudStatus`, `VoiceAvailability` | `models/speech/` | Enums and voice resolution result |
| `ReadAloudService` | `services/speech/read_aloud_service.dart` | Owns `FlutterTts`, voice resolution, play/pause/stop, callbacks, offline checks |
| `ReadAloudState` | `state/read_aloud_state.dart` | `ChangeNotifier` exposing UI-ready status to screens |
| `ReadAloudBar`, `VoiceUnavailableNote` | `widgets/speech/` | Pure UI receiving status and callbacks via constructor |

Layering follows `ARCHITECTURE.md`: screens → state → services → models. Widgets never import `flutter_tts` or hold a plugin instance; only `ReadAloudService` touches the plugin.

## 9. Files and copy keys

Additive only:

```text
READ_ALOUD.md
lib/models/speech/speakable_block.dart
lib/models/speech/speech_language.dart
lib/models/speech/read_aloud_status.dart
lib/models/speech/voice_availability.dart
lib/services/speech/read_aloud_service.dart
lib/state/read_aloud_state.dart
lib/widgets/speech/read_aloud_bar.dart
lib/widgets/speech/voice_unavailable_note.dart
lib/screens/parent/parent_preferences_screen.dart        # existing in plan; add settings
lib/l10n/strings_en.dart
lib/l10n/strings_ta.dart                                  # fluentReviewPending
test/services/speech/voice_resolver_test.dart
test/services/speech/read_aloud_service_test.dart
test/state/read_aloud_state_test.dart
test/widgets/speech/read_aloud_bar_test.dart
test/widgets/speech/voice_unavailable_test.dart
test/widgets/speech/text_stays_readable_test.dart
```

| Key | English |
|---|---|
| `readAloud.enable` | Read aloud |
| `readAloud.slower` | Slower speech |
| `readAloud.voiceNote` | Voices come from this device. If a Tamil voice is not installed, Tamil text stays readable. |
| `readAloud.play` | Play |
| `readAloud.pause` | Pause |
| `readAloud.resume` | Resume |
| `readAloud.stop` | Stop |
| `readAloud.taUnavailable` | A Tamil voice isn't available on this device. You can still read the Tamil text. |
| `readAloud.engineUnavailable` | Read aloud isn't available on this device. You can still read the text. |

## 10. Dependency

| Package | Version | Why | Notes |
|---|---|---|---|
| `flutter_tts` | `^4.2.5` (confirm with `pub get`) | Device-voice TTS on Android and Web | MIT. SDK `>=3.4.0 <4.0.0`, Flutter `>=1.22.0` — compatible with the project's Dart `>=3.10.0` floor. Supports Android, Web, iOS, macOS, Windows. |

Android setup: add `<queries><intent><action android:name="android.intent.action.TTS_SERVICE" /></intent></queries>` to the manifest for Android 11+ visibility. Existing `minSdkVersion 24` is acceptable; Pause is hidden below API 26. Web uses the browser's `speechSynthesis` with no network call by CurioCam.

**Rejected alternatives:** packages that bundle or download speech models (`neural_tts`, `kokoro_tts_flutter`, `kitten_flutter`) or use cloud/edge synthesis (`flutter_edge_tts`). They conflict with offline-first, licence-clean, device-voice-only scope. `speech_to_text` is recognition, not synthesis.

## 11. Accessibility and guardrails

- ≥48 dp targets, icon + text labels, combined semantics, 2.0 text scaling without clipping, bundled Noto Sans Tamil, and reduced-motion pulse removal follow `DESIGN_SYSTEM.md`.
- The speaking indicator never relies on colour alone and never reduces text contrast.
- No quiz, drill, timer, streak, points, leaderboard, "listen more", or screen-time pressure is introduced by read-aloud.
- Audio state is never written to a weekly summary, history, or any record.

## 12. Acceptance criteria

1. Read-aloud is off by default; no audio starts without an explicit Play tap.
2. Every story page and fact remains fully visible, selectable, and screen-reader accessible with read-aloud on or off.
3. Spoken text equals the rendered approved string for that block; there is no separate spoken script.
4. English uses an `en*` offline device voice; Tamil uses a `ta*` offline device voice; Android `network_required` voices are rejected.
5. With no Tamil voice, Tamil Play is disabled with the neutral note, English still works, and no substitution voice or download prompt appears.
6. Play, Pause (where supported), and Stop work; only one utterance plays; Stop and navigation/background/language change halt speech.
7. Pause is hidden on Android API 24/25 and shown where the platform supports it.
8. Language switching stops speech but preserves page, offset, discovery link, illustration, and fact per `ILLUSTRATION_LANGUAGE_SWITCHING.md`.
9. No network request, cloud service, synthesized file, audio recording, or read-aloud usage metric exists.
10. No score, streak, timer, progress bar, reward, or engagement prompt appears in read-aloud UI.
11. Tamil strings exist with status `fluentReviewPending`; release is blocked until fluent sign-off.
12. ≥48 dp, 2.0 scaling, Tamil shaping/wrapping, contrast, and reduced motion all pass.
13. Tests cover voice resolution (exact/prefix/missing Tamil/English fallback), offline voice rejection, state transitions, pause capability, stop-on-dispose, language switch, text readability, and honest unavailable copy.
14. The offline verification matrix confirms no voice/model download or network request with networking disabled; missing offline Tamil voice still shows the neutral note with all text readable (`PERFORMANCE_OPTIMISATION.md`).

Still pending before implementation: plan approval, the CurioCam remote URL, the missing Flutter/JDK/Android SDK/Python toolchain, and fluent Tamil review sign-off.
