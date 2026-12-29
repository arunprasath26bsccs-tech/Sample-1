# CurioCam - Child Privacy and Safety

Spec only. **No Flutter/Dart code has been written.** This document defines the cross-cutting privacy and safety contract for CurioCam: on-device image processing, data minimisation, no accounts or tracking, no location or face identification, no child-image upload, and explicit parental consent before external sharing. It complements `ARCHITECTURE.md`, `CAMERA_INTERFACE.md`, `RECOGNITION_MODEL.md`, `RECOGNITION_UNCERTAINTY.md`, `COLLECTIBLE_ALBUM.md`, `DISCOVERY_HISTORY.md`, `WEEKLY_PARENT_SUMMARIES.md`, `PARENT_AREA.md`, `FUN_FACT_ENGINE.md`, `HOME_EXPLORATION.md`, `READ_ALOUD.md`, `IMPLEMENTATION_PLAN.md`, `ERROR_HANDLING.md`, `PERFORMANCE_OPTIMISATION.md`, and `AUTOMATED_TESTING.md`.

Where another spec allows an action and this document restricts it, **this document wins**.

## 1. Core invariants

1. CurioCam has **no accounts, no login, no child profiles, no parent account, and no cloud sync**. One device holds one shared local album.
2. CurioCam collects **no analytics, no advertising identifiers, no device identifiers, no cookies, no fingerprinting, no session tracking, and no remote logging**.
3. CurioCam **never requests location permission**, never reads GPS metadata, and never derives a location from an image, network, or timezone.
4. CurioCam **does not detect, identify, or store faces**. It has no face-detection, face-embedding, person-recognition, or biometric plugin. Recognition uses a fixed allow-list of six everyday object/animal labels only.
5. Child images are processed **on the device**. No camera frame, gallery image, thumbnail, or resized byte array is uploaded, emailed, sent to a server, or embedded in a share payload.
6. Data is stored locally only and only when needed for the child/parent flows already specified. `photoAssetId` is `null` by default; a ≤512 px local thumbnail exists only after explicit parent opt-in.
7. **There is no child-facing share control anywhere.** Explore, Album, History, Story, Fun Fact, Camera result, and Home never open the OS share sheet.
8. External sharing occurs only from the Parent area, only after **explicit parental consent for that exact payload** plus the target-bound adult gate from `PARENT_AREA.md`. There is no persistent "sharing enabled" state.
9. The adult gate remains **deliberate friction, not authentication**. Parental consent is **informed permission for a specific action**, not a claim that the app verified an adult's identity.
10. If a local recognition engine is unavailable, the app falls back to the catalogue/manual path. It **never falls back to a cloud service**.
11. Safety messaging (“Explore with a grown-up”, `adultSupervise`) comes from bundled catalogue data. The model never decides safety, and confidence is never a safety verdict.
12. All text remains readable without audio; read-aloud is optional, device-voice-only, and stores no audio or listening data (`READ_ALOUD.md`).
13. Error paths show only calm l10n copy; no stack trace, raw path, exception text, technical code, log, upload, analytics event, or remote fallback is produced (`ERROR_HANDLING.md`).
14. Performance work adds no telemetry: timing probes are debug/profile-only, memory-only, never persisted, logged, uploaded, analysed, or shown as a child metric. Camera resources, temp images, and full-resolution buffers are released on every exit path (`PERFORMANCE_OPTIMISATION.md`).

## 2. Data inventory

| Data | Collected? | Storage / lifetime | Purpose | Never |
|---|---|---|---|---|
| `labelId`, `discoveryId`, `confirmedAt` UTC, `localDate`, `source`, `weekId`, language mode | Yes | Local Drift rows until parent deletion | Confirm a discovery, album, history, weekly summary | Uploaded, linked to an identity, used for assessment |
| Repeat counts and `latestDiscoveryId` | Yes | Local `collection_entries` | Neutral album grouping and story replay | Converted to scores, ranks, or streaks |
| `storyIdsRead`, `revisitedStoryIds`, `uniqueLabelIds`, `categoryIds` | Yes | Local `weekly_summaries` sets | Weekly parent record of actual activity | Used as engagement metrics, sent anywhere, or inflated |
| Language, theme, reduced motion, photo-retention flag, reminder settings, read-aloud flags, last label ID | Yes | Local `shared_preferences` | Remember stated preferences | Synced, profiled, or used for tracking |
| Camera / gallery image | Transient only | Memory or `curiocam/tmp/`; deleted on Retry / Try again / Close / dispose and swept after 24 h on restart | Local recognition only | Uploaded, retained by default, shared, or logged |
| `PhotoAsset` | Only with parent opt-in | Local ≤512 px thumbnail with generated `photo.{uuidv7}`; deletable | Optional local remembrance | Full-resolution, EXIF/GPS payload, cloud URL, or share content |
| Curated `FactSource` URL | Bundled constant | Compiled catalogue data | Parent-facing reference | User-entered, arbitrary, or appended with tracking parameters |
| Device voice list | Queried at runtime | Held in memory for the session only | Choose an offline `en`/`ta` voice | Persisted, uploaded, or treated as a device fingerprint |
| Child name, age, birthday, photo of child's face, voice recording, free-text tag/note, contacts, location, device/ad ID | **No** | Not collected | - | Stored or transmitted at all |
| Analytics event, crash report payload with user data, cookie, ad SDK event, share counter, listening-time metric | **No** | Not collected | - | Generated at all |

`AdultGateToken` and `ParentalConsent` are memory-only, single-use, and never written to disk or logs.

## 3. On-device image path

```text
camera preview or single gallery pick
  → ImageInputService (permission check, one frame, temp lifecycle)
  → local decode + resize (ImageResizeService, pure Dart)
  → RecognitionRepository
  → bundled model on Android / bundled heuristic on Web
  → allow-listed LabelId or unknown
  → Story UI
  → explicit Save → DiscoveryRecord(photoAssetId: null)
```

Rules:

1. The original capture never leaves the app process/device. No `http`, `dio`, Firebase, ML Kit cloud vision, remote model download, or other network client is added to `pubspec.yaml`.
2. EXIF orientation may be honoured **in memory** so the model sees the correct crop. EXIF GPS, timestamps, device make/model, and all other metadata are discarded; no EXIF block is copied into a thumbnail or record.
3. The inference buffer is 224×224 RGB and is used only for the local model call. The ≤512 px result-card preview is separate and is not an album thumbnail.
4. Web reads a picked `XFile` as bytes only. No filesystem path is uploaded, and no server-side inference exists.
5. If inference fails, the tensor contract is wrong, or no allow-listed label qualifies, the result is `unknown` with catalogue/manual fallback. There is no remote retry.
6. Temporary files are owned by `ImageInputService`, live only under `curiocam/tmp/` (or memory on Web), and are deleted idempotently on Retry / Try again / Close / dispose and swept after 24 hours on restart (`CAMERA_INTERFACE.md`).
7. No image bytes are passed to `share_plus`, `url_launcher`, weekly summary export, logging, or error reporting.

## 4. No face identification

1. Recognition is **catalogue-scoped image classification**, not face or person recognition. The six supported `LabelId`s are defined in `RECOGNITION_MODEL.md` and `DISCOVERY_CATALOGUE.md`; `label.object.key.v1` is manual-only.
2. The label mapper filters the model's 1,000 outputs through the explicit allow-list. Any non-allow-listed class — including any face-, person-, body-, or biometric-like output — becomes `unknown`. It is never named, stored, or shown to the child.
3. No face detection API, face landmark model, face embedding, clustering, or "people in photo" category is added now or in a later milestone without a revised spec.
4. Camera framing guidance points at the object or animal. A face that happens to be in frame receives no special processing and produces no face-specific state.
5. Confidence thresholds are suggestion filters only (`RECOGNITION_UNCERTAINTY.md`). A high score never turns a non-allow-listed output into a supported label and never answers a safety question.
6. The adult gate forbids PIN/biometric/face/fingerprint copy (`PARENT_AREA.md` §3.1). No `local_auth` or biometric package is introduced.

## 5. Permissions policy

Request only what a tapped feature needs, in the foreground, with a working fallback:

| Permission | Allowed use | Forbidden use |
|---|---|---|
| Camera | Only after the child/parent chooses **Scan** and opens `/explore/scan` | Background capture, always-on preview, burst/auto-capture, face tracking |
| Photo library | Only when **Gallery** is tapped | Bulk library scan, background access, editing or deleting library photos |
| Notifications | Only after a parent enables a local reminder (`PARENT_AREA.md`) | Child engagement nudges, push/cloud messaging |
| TTS engine discovery | Query installed voices for optional read-aloud | Sending voice list anywhere or downloading a voice |

Never request: fine/coarse location, background location, contacts, microphone, phone/SMS, account/account-manager access, biometric/face unlock, or arbitrary file/storage access beyond the scoped media picker.

On Android, the manifest must not declare location, contacts, microphone, SMS, phone, account, or biometric permissions. It may declare camera/media access, `POST_NOTIFICATIONS` for parent reminders, and the `TTS_SERVICE` `<queries>` entry for read-aloud. On Web, geolocation is never requested; third-party scripts/fonts/CDNs are never loaded; any service worker caches only the bundled app shell and static assets, never camera images, gallery images, thumbnails, or discovery data.

## 6. External handoffs and parental consent

CurioCam itself makes **no network request**. The only outward handoffs are a parent-initiated curated source link and a parent-initiated share sheet. The browser or OS may do its own work after handoff; CurioCam does not embed the page, observe the destination, or append tracking data.

### 6.1 What consent means here

Parental consent is:

- **Informed:** the parent sees exactly what will leave the app before agreeing.
- **Explicit:** the parent taps a clearly labelled confirmation; nothing is preselected or automatic.
- **Specific:** bound to one `GatedAction`, one `targetId`, and one locally generated payload.
- **Revocable by cancellation:** backing out before the OS share sheet discards it; there is no persistent permission.
- **Not identity verification:** it does not claim the app can tell an adult from a child. The adult gate remains simple friction.

### 6.2 `ParentalConsent` model

| Field | Type | Notes |
|---|---|---|
| `action` | `GatedAction` | Initially only `shareSummary` |
| `targetId` | `String` | e.g. `week.2026-W52` |
| `payloadId` | `String` | `export.*` ID of the exact local text/PNG |
| `payloadFingerprint` | `String` | Local hash of that payload; never transmitted |
| `grantedAt` | `DateTime` | UTC |
| `expiresAt` | `DateTime` | `grantedAt + 2 minutes` |
| `used` | `bool` | Set true when the OS share sheet opens |

Rules:

1. Consent is memory-only, never persisted or logged, and discarded on cancel, background beyond two minutes, hot restart, or successful use.
2. The caller re-checks `action`, `targetId`, `payloadFingerprint`, `used`, and `expiresAt`, **and** the matching `AdultGateToken` from `PARENT_AREA.md`, immediately before invoking `share_plus`.
3. A changed payload invalidates consent; a different week or week-range requires fresh consent and a fresh gate token.
4. No global "external sharing enabled" switch exists. Every share starts from zero.

### 6.3 Share flow

```text
Parent-only Share summary tap
  → ShareConsentSheet shows exact text/PNG preview + plain disclosure
  → parent taps "Share this summary"
  → AdultGate for shareSummary, bound to the same week + payload
  → recheck consent + token
  → share_plus OS/Web share sheet (or explicit Web clipboard fallback)
```

- Child-facing surfaces have no share icon, no share intent, and no "send to grown-up / teacher" action.
- The payload is only the neutral on-screen summary text/PNG from `WEEKLY_PARENT_SUMMARIES.md`. It contains no photo, thumbnail, EXIF, child tag, location, device ID, assessment language, or `DiscoveryRecord` detail.
- Web clipboard fallback writes only that same summary text and shows the neutral confirmation **“Summary words copied.”** It never copies images.
- Cancelling the OS sheet, closing the preview, or a failed share is a no-op: no message, no counter, no retry prompt, and no data written.
- No share creates a `DiscoveryRecord`, changes a summary, or updates any metric.

### 6.4 External source link

- The child fact card keeps the source URL as **selectable text only** with no tappable link (`FUN_FACT_ENGINE.md`).
- In the Parent area only, **Open source** shows the leaving notice **“This will open a web page outside CurioCam.”**, then requires the `openExternalLink` gate for that fact ID before `url_launcher` opens the curated URL.
- No app-side fetch, in-app browser, arbitrary URL entry, or tracking parameter is involved.

## 7. Photo retention consent

- `photoRetention = never` is the default. `photoAssetId` stays `null` and the temporary capture is deleted.
- Turning on local thumbnails is a separate, explicit parent choice from `/parent/preferences`. Copy must state: small local copy only, ≤512 px, no upload, no sharing, deletable later, applies to future saves only.
- Turning the flag off stops future retention; it does not silently delete existing thumbnails. Parent sees a separate **Delete saved photos** action, and full deletion is in `PARENT_AREA.md` §6.
- A thumbnail is never shown in Home recents, weekly summaries, exports, or share payloads. It is a local file only.
- No full-resolution original, EXIF payload, cloud URL, screenshot of the app, or child-face image is ever retained as a `PhotoAsset`.

## 8. Safety messaging boundary

- The persistent “Explore with a grown-up” note and `adultSupervise` labels are bundled content metadata, not model output and not a safety verdict.
- “I'm not sure yet” means not recognised, never safe/unsafe. The app never tells a child to touch, approach, taste, or handle an item.
- No reward, praise, badge, or celebration is attached to risky, unknown, or correctly handled items.
- There is no chat, messaging, friend list, user-generated text, reporting, or contact with other people.
- Every flow works with sound off and with the network off.

## 9. Deletion and local control

- Parent deletion lists the full local scope: discovery records, collection entries, weekly summaries, settings/preferences, opted-in photo thumbnails and files, reminder schedules, and temporary captures.
- Deletion requires the `deleteData` adult gate **plus** a second explicit confirmation, then removes rows and files idempotently and restores empty states. No remote deletion exists because nothing was uploaded.
- Turning off reminders, read-aloud, or photo retention does not require the gate; deleting data does.
- No analytics opt-out is needed because no analytics exists.

## 10. Files and copy keys

Additive only:

```text
CHILD_PRIVACY_SAFETY.md
lib/models/parent/parental_consent.dart
lib/services/parent/parental_consent_service.dart
lib/state/share_consent_state.dart
lib/widgets/parent/share_consent_sheet.dart
lib/l10n/strings_en.dart
lib/l10n/strings_ta.dart                       # fluentReviewPending
test/services/parent/parental_consent_service_test.dart
test/widgets/parent/share_consent_sheet_test.dart
test/privacy/data_minimisation_test.dart
test/privacy/network_policy_test.dart
test/privacy/permission_manifest_test.dart
test/privacy/photo_privacy_test.dart
test/privacy/recognition_face_rejection_test.dart
test/privacy/data_deletion_test.dart
```

| Key | English |
|---|---|
| `privacy.share.title` | Share this summary? |
| `privacy.share.body` | Only the words and picture shown here will be shared with the app you choose. No child photo, location, or device information is included. CurioCam does not send anything itself. |
| `privacy.share.confirm` | Share this summary |
| `privacy.share.cancel` | Not now |
| `privacy.share.copied` | Summary words copied. |
| `privacy.photo.title` | Keep a small photo on this device? |
| `privacy.photo.body` | Only a small copy, up to 512 px, is kept on this device. No photo is uploaded or shared. You can delete it later. |

Tamil strings are drafted with status `fluentReviewPending`; release is blocked until fluent sign-off.

## 11. Acceptance criteria

1. No account, login, profile, email, phone, child name/age, free-text tag, location, contacts, microphone, device ID, ad ID, analytics, ad SDK, cookie, or tracker exists in models, UI, manifest, or `pubspec.yaml`.
2. A static production-code scan finds no HTTP client, remote config, remote asset/model fetch, cloud vision, face/person detection, biometric, or tracking SDK. The only URL constants are the curated `FactSource` entries; the only outward APIs are gated `url_launcher` and `share_plus`.
3. Camera/gallery bytes are processed locally; no upload path exists. Network-off runs of M2-M5 behave identically to online runs.
4. A non-allow-listed or face/person-like model output returns `unknown`; no face data is ever stored or displayed.
5. `photoAssetId` is `null` by default; any retained thumbnail is ≤512 px, metadata-stripped, local-only, and deletable. Temporary files are cleaned up on every exit path.
6. No child-facing surface can open the OS share sheet. No share counter, share history, or persistent sharing toggle exists.
7. External sharing requires both fresh `ParentalConsent` and a fresh target-bound `AdultGateToken`; payload changes, target changes, expiry, reuse, or cancellation block the share.
8. Shared content is exactly the neutral on-screen summary text/PNG and contains no photo, EXIF, location, child tag, device identifier, or assessment language.
9. External links are curated, parent-only, preceded by the leaving notice, gated, and never fetched by CurioCam.
10. Web loads no third-party script, font, image, model, or CDN; geolocation is never requested.
11. Full local deletion removes rows/files idempotently, restores empty states, and makes no remote call.
12. Read-aloud queries only installed voices, stores no voice list/audio/transcript/listening data, and never downloads or uploads a voice.
13. All privacy and consent copy is ≥48 dp reachable, ≥2.0 text-scaling safe, semantics-labelled, and available in EN/Tamil with `fluentReviewPending` status until reviewed.
14. Tests cover data minimisation, network policy, manifest permissions, photo retention/cleanup, EXIF discard, face/person rejection, consent payload binding/expiry/cancel, gated share/link flows, and deletion scope.
15. Android/Web offline verification passes with real output; no runtime asset/model/voice download, third-party script/font/image, analytics event, timing upload, or camera-image cache appears in any performance path (`PERFORMANCE_OPTIMISATION.md`).
16. `AUTOMATED_TESTING.md` §§6 and 10 prove that unknown/failure and data-deletion paths make no network, upload, analytics, share, or external-link call; deletion preserves bundled catalogue/art/model/preferences by default and leaves no temp/photo/consent/gate file behind.

Still pending before implementation: plan approval, the CurioCam remote URL, the missing Flutter/JDK/Android SDK/Python toolchain, exact plugin version resolution with `pub get`, and fluent Tamil review sign-off.
