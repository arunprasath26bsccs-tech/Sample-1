# CurioCam - Parent Area

Spec only. **No Flutter/Dart code has been written.** This document defines the parent-controlled area reached from the existing **Parent** tab: weekly summary viewing, language preferences, optional local reminders, and local data deletion. It also defines the **adult gate** required before external links or sharing. It complements `NAVIGATION.md`, `WEEKLY_PARENT_SUMMARIES.md`, `ILLUSTRATION_LANGUAGE_SWITCHING.md`, `FUN_FACT_ENGINE.md`, `ARCHITECTURE.md`, `DESIGN_SYSTEM.md`, `IMPLEMENTATION_PLAN.md`, `READ_ALOUD.md`, `CHILD_PRIVACY_SAFETY.md`, and `AUTOMATED_TESTING.md`.

## 1. Core invariants

1. The Parent tab is the parent area. Read-only summary viewing and preference display are open; **external links, sharing, and data deletion are gated**.
2. The adult gate is **deliberate friction, not authentication**. It is a simple check that a grown-up is present. It must never be described as secure, a lock, parental controls, or verification of identity.
3. No action leaves the device, opens another app, or deletes local data until the gate succeeds for **that specific action**.
4. The child experience (Explore, Album, stories, fun facts, catalogue) is never gated. A child can still browse and read without any gate.
5. Everything remains offline-first. External link opening and OS sharing are the only actions that hand off outside the app; both are parent-initiated after the gate, and sharing also requires explicit parental consent for the exact payload (`CHILD_PRIVACY_SAFETY.md`). CurioCam itself never uploads data or makes a network request.
6. No assessment language, score, ranking, or screen-time pressure appears anywhere in the parent area.
7. Tamil copy is drafted with status `fluentReviewPending` until a fluent reviewer signs off.
8. No child-facing surface can share. Shared content never contains a child photo, EXIF, location, device ID, or child tag; summaries use abstraction by stable ID only.

### 1.1 Not the same as the existing "grown-up gate"

`HOME_EXPLORATION.md` and `RECOGNITION_UNCERTAINTY.md` define a child-facing prompt (“Let's check this with a grown-up”, **Ask a grown-up** / **Choose from catalogue**). That prompt performs **no verification**; it simply asks the child to fetch an adult.

The `AdultGate` in this document is different: it is a short check the adult completes **before** an external or destructive action. Do not merge the two concepts or reuse their copy.

## 2. Parent area layout

| Order | Section | Route | Gated? |
|---|---|---|---|
| 1 | This-week summary card + stored weeks list | `/parent` | No — read only |
| 2 | Weekly summary detail | `/parent/summary/:weekId` | No — read only |
| 3 | Language preference | `/parent/preferences` | No — preference display; see §4 |
| 4 | Theme / reduced motion / photo-retention preference | `/parent/preferences` | No |
| 5 | Optional reminders | `/parent/reminders` | No for viewing; **saving an enabled schedule requires the gate** |
| 6 | Share / open external source | from summary detail or fact disclosure | **Yes** — §3; sharing also requires consent in §7.2 |
| 7 | Delete local data | `/parent/delete-data` | **Yes** — §6 |

Read-only sections remain quick for a parent to scan. The gate is applied only where an action has consequences beyond reading.

## 3. The adult gate

### 3.1 Purpose and honest framing

The gate prevents accidental taps by a child. It is **not** a security control and must be labelled as such.

Required copy on the gate surface:

- Title: **“A quick check for grown-ups”**
- Body: **“This is a simple check so little hands don't tap by accident. It is not a lock and does not replace watching your child.”**
- Button: **“I'm a grown-up — continue”**

Forbidden in gate copy, tests, and screenshots: **secure**, **locked**, **protected**, **private**, **parental controls**, **only parents can**, **verified adult**, **authenticated**, **PIN**, **password**, **biometric**, **face/fingerprint unlock**, and any claim that the app can tell an adult from a child.

### 3.2 Mechanism

- One randomly chosen simple arithmetic question from a small bundled set (e.g. `6 + 3`, `8 + 4`, `12 − 5`), or a "press and hold" confirmation. The question set is bundled, not generated from personal data.
- The question is shown as text with large digits and a numeric keypad; ≥48 dp targets, combined semantics label, and 2.0 text scaling.
- A wrong answer shows a neutral **“Try another one”** with a new question. There is no "wrong" scolding, no attempt counter shown, no escalating lockout, and no stored failure history.
- On success, the gate issues a single-use `AdultGateToken` scoped to the requested action.

### 3.3 Token scope and expiry

| Field | Type | Notes |
|---|---|---|
| `action` | `GatedAction` | `openExternalLink`, `shareSummary`, `scheduleReminder`, `deleteData` |
| `targetId` | `String?` | e.g. `week.*` or `fact.*`; the token is bound to this target |
| `unlockedAt` | `DateTime` | UTC |
| `expiresAt` | `DateTime` | `unlockedAt + 2 minutes` |
| `used` | `bool` | Set true when the action runs; a token is never reused |

Rules:

1. A token authorises **one** action against **one** target. A second action requires a new gate, even within the two-minute window.
2. The token lives only in memory. It is never persisted, never written to logs, and never survives a hot restart.
3. Cancelling the gated action discards the token immediately.
4. Backgrounding the app for more than two minutes discards any unused token.
5. The gate never grants a persistent "parent mode"; there is no always-unlocked session.

### 3.4 Flow

```text
Parent taps "Open source" / "Share summary" / "Save reminder" / "Delete data"
  → AdultGateScreen(action, targetId) shown as a modal in ParentNavigator
  → correct answer → AdultGateToken(action, targetId)
  → caller re-checks token.action == requested action && token.targetId == requested target
      && !token.used && now < token.expiresAt
  → action executes once; token marked used and discarded
```

The caller re-checks the token; the gate screen itself never performs the action. This prevents one successful check from being reused for a different action.

## 4. Language preferences

- `/parent/preferences` offers a single persisted `LanguageMode`: **English**, **தமிழ்**. There is no "detect from system" mode in v1, to keep behaviour predictable and offline.
- This is the **same** persisted value used by the child EN/தமிழ் toggle in `ILLUSTRATION_LANGUAGE_SWITCHING.md`. Changing it in either place updates the whole app and persists across restarts; there are no separate parent and child language states.
- The child toggle stays in place and keeps its place-preserving contract. The parent preference is simply another writer to the same store.
- Language is never a route argument or deep-link parameter (`NAVIGATION.md`).
- Related preferences on the same screen: `ThemeMode`, reduced motion, the photo-retention opt-in from `COLLECTIBLE_ALBUM.md`, and off-by-default **Read aloud** / **Slower speech** from `READ_ALOUD.md`. Each is a plain local preference with a neutral label and no "recommended" pressure; none requires the adult gate.

## 5. Optional reminders

### 5.1 Interpretation and guardrail

"Reminders" means **parent-controlled, opt-in local notifications** only. They are not engagement prompts for the child. This does not weaken `DISCOVERY_HISTORY.md` §7: child-facing "come back tomorrow" prompts, streaks, goals, and notification nudges remain forbidden.

| Field | Type | Notes |
|---|---|---|
| `enabled` | `bool` | Default `false`; nothing is scheduled until the parent opts in |
| `kind` | `ReminderKind` | `takeABreak` or `reviewSummary` only |
| `localTime` | `TimeOfDay` | Parent-set device-local time |
| `weekdays` | `Set<int>` | Optional; empty means every day |
| `updatedAt` | `DateTime` | UTC |

Allowed copy:

- `reminder.break` — “A quiet nudge to take a break.”
- `reminder.review` — “A quiet nudge to look at this week's summary.”
- `reminder.off` — “Reminders are off.”

Forbidden: “Come explore!”, “Come back!”, “You have new things to find”, “Don't miss out”, streaks, goals, counts of discoveries, and any wording that encourages longer or more frequent use.

### 5.2 Behaviour

- Scheduling or changing an enabled schedule requires the adult gate (`scheduleReminder`). Turning reminders **off** does not require the gate.
- Notifications are produced locally by `flutter_local_notifications` on Android and browser notifications on Web. There is no push service, cloud scheduler, account, or network call.
- On Android 13+, the app requests `POST_NOTIFICATIONS` only after the parent enables a reminder; denial leaves the setting off with a neutral explanation, no repeated prompt.
- On Web, browser notification permission is requested only after the parent enables a reminder. If unavailable, the control is disabled with **“This browser can't show reminders.”** and no fallback spam.
- One reminder per `kind` at a time. Re-saving replaces the previous local schedule; it never stacks.
- `takeABreak` copy contains no discovery counts and no "finish" framing.
- Reminder delivery is not a learning or progress signal and never appears in a weekly summary.

## 6. Local data deletion

### 6.1 Scope

`/parent/delete-data` lists exactly what will be removed, in plain language:

- All confirmed discovery records (`discovery_records`).
- All album collection entries (`collection_entries`).
- All stored weekly summaries (`weekly_summaries`).
- All opted-in local photo thumbnails (`photo_assets`) and their files.
- Locally exported summary files created by this app.
- The photo-retention opt-in flag and any temporary capture files.

Preserved by default: the bundled catalogue, illustrations, and the recognition model (they are app assets, not child data). Language/theme preferences are preserved unless the parent also chooses **“Reset preferences”**, which is a separate checkbox with its own label.

### 6.2 Two-step confirmation

1. **Scope screen** — shows the list above, states **“This cannot be undone. Data is only on this device.”**, and offers a **Delete everything** button.
2. **Adult gate** — `deleteData` token for target `localData`.
3. **Final confirmation** — a second screen with **“Delete saved discoveries and summaries?”**, **Cancel**, and **Delete** buttons; **Delete** is a ≥48 dp secondary-style destructive button, not the primary emphasis.

There is no one-tap deletion. The adult gate alone is not sufficient; the second confirmation is explicit informed consent, not a security mechanism.

### 6.3 Effect

- All targeted Drift rows are deleted in one repository transaction; files are deleted idempotently (a missing file is not an error).
- After deletion, Home recents, Album, History, and Parent summaries show their defined empty states. No tombstone or placeholder record remains.
- `week.*` IDs may be reused only for genuinely new data after deletion; no old summary is resurrected.
- The app does not attempt any remote deletion because no data was ever uploaded.
- A neutral confirmation line appears: **“Saved data on this device has been deleted.”** No praise, no “fresh start!” framing, and no prompt to explore again.

## 7. External links and sharing

### 7.1 External links

- The only external links are the curated, validated source URLs already recorded in `FUN_FACT_ENGINE.md`. There is no address bar or arbitrary URL entry.
- The child-facing fact card keeps its collapsed **Source for grown-ups** disclosure: publisher, title, URL as **selectable text**, accessed date, and `claimNote` — still no tappable link and no automatic browser open.
- In the **Parent** area only, an **Open source** button appears next to that parent-facing source text. It requires the `openExternalLink` gate, then uses `url_launcher` to open the curated URL in the platform browser.
- The gate copy states the app is about to leave: **“This will open a web page outside CurioCam.”** before the token is issued.
- No network request is made by the app itself. The browser handles the page; CurioCam never fetches or embeds it.

### 7.2 Sharing

- **Share summary** appears only on the weekly summary detail in the Parent area. It uses only the same neutral text/PNG produced by `WEEKLY_PARENT_SUMMARIES.md` export.
- Sharing requires **both** an explicit `ParentalConsent` for that exact on-screen payload and a `shareSummary` `AdultGateToken` bound to the same `weekId` and payload fingerprint. Consent is informed permission, not identity verification; the gate remains simple friction and is explicitly “not a lock”.
- Flow: **Share summary** tap → `ShareConsentSheet` shows the exact text/PNG preview plus the disclosure “Only the words and picture shown here will be shared with the app you choose. No child photo, location, or device information is included. CurioCam does not send anything itself.” → parent taps **Share this summary** → adult gate → caller rechecks consent/token/target/payload/expiry → `share_plus` opens the OS share sheet (or Web Share API with clipboard fallback).
- There is no global “sharing enabled” switch. Consent is memory-only, single-use, expires after two minutes, and is discarded on cancel, background beyond two minutes, hot restart, or use. A changed payload or week requires fresh consent and a fresh gate.
- Shared content contains no photo, EXIF data, child tag, location, device identifier, or assessment language. It is the exact wording shown on screen. Web clipboard fallback writes only that same text and shows “Summary words copied.”
- Sharing does not create a `DiscoveryRecord`, change any summary, or write a share counter.
- Cancelling the OS share sheet is a no-op; no token or consent is consumed and no message is shown.
- No Explore, Album, History, Story, Fun Fact, Home, or Camera result surface has a share control (`CHILD_PRIVACY_SAFETY.md`).

## 8. State and data model

| Notifier | Exposes | Calls |
|---|---|---|
| `ParentState` | current + stored summaries, theme mode, language mode, reminder settings, deletion status | `WeeklySummaryRepository`, settings store, `ReminderService`, `DataDeletionService` |
| `AdultGateState` | `pendingAction`, `token`, gate status, question index | `AdultGateService` |
| `ShareConsentState` | pending `ParentalConsent`, `payloadId`, `payloadFingerprint`, consent status | `ParentalConsentService` |

New models (immutable, in `lib/models/parent/`): `AdultGateToken`, `GatedAction` (`openExternalLink`, `shareSummary`, `scheduleReminder`, `deleteData`), `ParentalConsent`, `ReminderSettings`, `ReminderKind` (`takeABreak`, `reviewSummary`), `DeletionScope`.

`AdultGateService` lives in `lib/services/parent/` and owns the question set, token creation, and expiry check. `ParentalConsentService` lives in the same folder and owns the in-memory, single-use, payload-bound consent record; `ReminderService` and `DataDeletionService` also live there. `SettingsRepository` (shared_preferences) owns persisted language/theme/reduced-motion/photo-retention/reminder settings. Services never write directly to the database; deletion goes through repositories.

## 9. Files and copy keys

Additive only:

```text
PARENT_AREA.md
lib/screens/parent/parent_preferences_screen.dart
lib/screens/parent/reminder_settings_screen.dart
lib/screens/parent/data_deletion_screen.dart
lib/screens/parent/adult_gate_screen.dart
lib/widgets/parent/adult_gate_dialog.dart
lib/widgets/parent/reminder_setting_row.dart
lib/widgets/parent/deletion_scope_list.dart
lib/widgets/parent/external_source_button.dart
lib/widgets/parent/share_summary_button.dart
lib/widgets/parent/share_consent_sheet.dart
lib/models/parent/adult_gate_token.dart
lib/models/parent/gated_action.dart
lib/models/parent/parental_consent.dart
lib/models/parent/reminder_settings.dart
lib/models/parent/deletion_scope.dart
lib/services/parent/adult_gate_service.dart
lib/services/parent/parental_consent_service.dart
lib/services/parent/reminder_service.dart
lib/services/parent/data_deletion_service.dart
lib/repositories/settings_repository.dart
lib/state/adult_gate_state.dart
lib/state/share_consent_state.dart
lib/l10n/strings_en.dart
lib/l10n/strings_ta.dart                       # fluentReviewPending
test/screens/parent/adult_gate_test.dart
test/services/parent/adult_gate_service_test.dart
test/services/parent/reminder_service_test.dart
test/services/parent/data_deletion_service_test.dart
test/screens/parent/parent_preferences_test.dart
test/screens/parent/data_deletion_flow_test.dart
test/widgets/parent/gated_action_test.dart
test/services/parent/parental_consent_service_test.dart
test/widgets/parent/share_consent_sheet_test.dart
test/privacy/data_deletion_test.dart
```

Canonical deletion widget/unit cases are in `AUTOMATED_TESTING.md` §10; they prove full local scope, bundled-asset preservation, gate plus second confirmation, idempotent rows/files, restored empty states, and no remote call.

Share-consent copy keys are defined in `CHILD_PRIVACY_SAFETY.md` §10 (`privacy.share.*`).

| Key | English |
|---|---|
| `gate.title` | A quick check for grown-ups |
| `gate.body` | This is a simple check so little hands don't tap by accident. It is not a lock and does not replace watching your child. |
| `gate.continue` | I'm a grown-up — continue |
| `gate.retry` | Try another one |
| `gate.leaving` | This will open a web page outside CurioCam. |
| `pref.language` | Language |
| `reminder.off` | Reminders are off. |
| `reminder.break` | A quiet nudge to take a break. |
| `reminder.review` | A quiet nudge to look at this week's summary. |
| `reminder.unavailable` | This browser can't show reminders. |
| `delete.scope` | Data that will be deleted from this device |
| `delete.warning` | This cannot be undone. Data is only on this device. |
| `delete.confirmTitle` | Delete saved discoveries and summaries? |
| `delete.done` | Saved data on this device has been deleted. |
| `link.openSource` | Open source |
| `summary.share` | Share summary |

## 10. Dependencies

All are free and open source; confirm exact licence text during implementation. No cloud, login, or paid service.

| Package | Candidate | Purpose | Constraint note |
|---|---|---|---|
| `url_launcher` | resolve at implementation | Open curated source URLs after the gate | Latest `6.3.3` declares Dart `^3.11.0` / Flutter `>=3.41.0`, above the project's Dart `>=3.10.0` floor. Pin an earlier compatible release or deliberately bump the floor. No runtime fetch by CurioCam. |
| `share_plus` | resolve at implementation | OS / Web share sheet for summary text and PNG | Latest `13.3.1` declares Dart `>=3.10.0 <4.0.0` / Flutter `>=3.38.1`; compatible with the Dart floor, but confirm the Flutter floor when the toolchain is installed. |
| `flutter_local_notifications` | resolve at implementation | Optional local reminders only | Latest `23.2.0` declares Dart `^3.12.0` / Flutter `>=3.44.0`, above the current Dart floor. Pin an earlier compatible release or deliberately bump the floor. No push/cloud dependency. |

Exact versions must be resolved with `flutter pub get` once the missing Flutter/Dart toolchain is available. Do not hand-edit a version that `pub get` cannot satisfy. Android needs `POST_NOTIFICATIONS` handling for reminders; Web uses browser notifications with explicit permission. Optional read-aloud uses `flutter_tts ^4.2.5` (MIT, Dart `>=3.4.0`) with device voices only; see `READ_ALOUD.md` §10.

## 11. Accessibility

- All gate, preference, reminder, deletion, link, and share controls: ≥48 dp targets, semantics labels, visible selected state (never colour alone), and 2.0 text scaling without clipping.
- The gate question and numeric keypad have combined semantics labels and readable digit spacing.
- The adult gate must not rely on colour, shape, or a timed reflex; there is no countdown.
- Tamil strings use bundled Noto Sans Tamil and pass shaping/wrapping tests; `fluentReviewPending` until reviewed.
- Reduced-motion preference removes transitions on all parent screens.

## 12. Privacy and offline behaviour

- The gate collects no personal data and stores no token on disk.
- Reminders are stored locally and contain no discovery details.
- Sharing exports only the neutral summary wording already shown on screen.
- Deletion removes local data only; there is no remote account to delete.
- `url_launcher` and `share_plus` are invoked only after an explicit gated action; no background or automatic invocation.
- CurioCam has no account, tracking, analytics, location, face identification, child image upload, or device identifier; see `CHILD_PRIVACY_SAFETY.md`.
- `share_plus` is additionally gated by explicit parental consent for the exact payload; consent is memory-only and never persisted.

## 13. Acceptance criteria

1. Parent area contains summary viewing, language preferences, optional reminders, and local data deletion; the three-destination bar is unchanged.
2. External links and sharing are unreachable until the adult gate succeeds for that exact action and target.
3. Gate copy contains no security/authentication claim and includes “not a lock”; a test scans gate copy against the forbidden list in §3.1.
4. A gate token is single-use, target-bound, expires after two minutes, is never persisted, and cannot authorise a different action.
5. A wrong gate answer gives a neutral retry with no attempt counter, lockout, or stored failure.
6. Child-facing Explore, Album, and story surfaces are never gated.
7. The child-facing fact disclosure still shows the URL as selectable text only; no tappable link or automatic browser open.
8. Language preference is a single persisted value shared with the child toggle and survives restart; it is never a route argument.
9. Reminders are off by default, opt-in, local-only, neutral, contain no engagement language, and require the gate to enable; no network or push call occurs.
10. Deletion lists its full scope, requires both the gate and a second explicit confirmation, removes all targeted local rows/files idempotently, and restores empty states.
11. Shared content equals on-screen summary copy and contains no photo, EXIF, location, child tag, device ID, or assessment language. No child-facing surface can share.
12. Sharing requires fresh `ParentalConsent` plus a target/payload-bound gate token; consent/token are memory-only, single-use, expire after two minutes, and block sharing on cancel, reuse, or payload change. The consent surface states exactly what is shared and that CurioCam sends nothing itself.
13. No score, rank, streak, points, leaderboard, mastery, or screen-time pressure appears in the parent area.
14. ≥48 dp targets, 2.0 scaling, Tamil shaping/wrapping, bundled art, and reduced motion all pass.
15. Tests cover gate scope/expiry/retry/honest copy, preference persistence, reminder defaults and permission handling, deletion scope/effect, gated link/share flows, and consent payload binding/cancel/expiry.
16. `AUTOMATED_TESTING.md` §10 deletion cases cover wrong/expired/used gate tokens, cancelled final confirmation, missing files, DB failure, repeat deletion, reset-preference checkbox, week-ID reuse after deletion, Web in-memory cleanup, and neutral confirmation with no engagement copy.

Still pending before implementation: plan approval, the CurioCam remote URL, the missing Flutter/JDK/Android SDK/Python toolchain, exact dependency versions compatible with the project's SDK floor, and fluent Tamil review sign-off.
