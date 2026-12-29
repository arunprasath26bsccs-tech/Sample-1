# CurioCam - Object Recognition Model

Spec only. **No Flutter/Dart code has been written.** This document selects and verifies the on-device classifier for the limited CurioCam catalogue. It complements `ARCHITECTURE.md`, `CAMERA_INTERFACE.md`, `STORY_DISCOVERY.md`, `PERFORMANCE_OPTIMISATION.md`, and `AUTOMATED_TESTING.md`.

> **Implementation note (2026-12-24):** to support detecting **more than one object in a single picture**, the app bundles the EfficientDet-Lite0 multi-object detector (`model.detector.v1`) alongside the single-label contract described below. See `Source-Code/assets/models/MODEL_CARD.md` for the shipped artifact, verified tensor contract, allow-list, and suggestion policy. All privacy, allow-list, threshold, and uncertainty rules from this spec and `RECOGNITION_UNCERTAINTY.md` still apply.

## 1. Selected model

| Property | Value |
|---|---|
| Stable asset ID | `model.catalogue.v1` |
| Bundled path | `Source-Code/assets/models/catalogue_v1.tflite` |
| Upstream artifact | `efficientnet_lite0_int8_2.tflite` |
| Upstream source | TensorFlow Lite image-classification sample, `app/download_models.gradle` |
| Direct URL | `https://storage.googleapis.com/download.tensorflow.org/models/tflite/task_library/image_classification/android/efficientnet_lite0_int8_2.tflite` |
| Model family | EfficientNet-Lite0 (EfficientNet-B0), quantised int8 |
| Training set | ImageNet ILSVRC-2012-CLS |
| Licence | Apache-2.0; copy upstream notice to `Source-Code/assets/models/LICENSE.txt` |
| Downloaded size | 5,434,493 bytes (verified) |
| SHA-256 | `AA03E4017F54FD5C743BD397B0A3E136FAB0942F9C7CD715064A31CA3E4FC996` |
| Runtime | `flutter_litert ^4.5.0` classic `Interpreter` API on Android; no runtime download |
| Web | v1 Web uses the pure-Dart heuristic matcher; the model is not fetched at runtime |

**Rejected alternatives:** `tflite_flutter` (discontinued), Firebase/ML Kit and cloud vision APIs (network/Play Services/paid), `key`-specific general ImageNet lookup (no class exists — see §5).

## 2. Verified interface contract

Sources checked:

- TensorFlow Lite Android image-classification sample lists EfficientNet Lite0 `int8` v2 and its direct artifact URL.
- TensorFlow Lite Task Library `ImageClassifier` documentation requires one image input tensor with batch `1`, RGB channels `3`, type `kTfLiteUInt8` or `kTfLiteFloat32`; float inputs require `NormalizationOptions` in metadata.
- The same API requires one classification output tensor of shape `[1 x N]` or `[1 x 1 x 1 x N]` with packed labels; otherwise it returns indices.
- The ImageNet class list used for mapping is the 1,000-entry PyTorch Hub `imagenet_classes.txt`.

| Tensor | Expected value | Runtime assertion |
|---|---|---|
| Input shape | `[1, 224, 224, 3]` NHWC | Assert tensor count, dimensions, and type before first inference |
| Input type | `uint8`, RGB, values `0..255` | Assert `type == uint8`; fail closed to manual pick if mismatch |
| Output shape | `[1, 1000]` or `[1, 1, 1, 1000]` | Assert last dimension is `1000` |
| Output type | `uint8` scores or `float32` scores | Use metadata quantisation params, never hardcoded softmax |
| Labels | 1,000 ImageNet classes packed in metadata | Assert label count before building the mapping table |

If any assertion fails, `RecognitionRepository` returns `RecognitionResult(labelId: null, source: heuristic)` and the UI uses the grown-up/manual-pick path. No exception text is shown to the child, and no cached/default/guessed label is substituted (`ERROR_HANDLING.md`).

## 3. Preprocessing contract

Implemented by `ImageResizeService` and consumed only through `RecognitionRepository`:

1. Decode the captured/picked image with the pure-Dart `image` package.
2. Apply EXIF orientation so "up" is up before resizing; do not rotate again in the UI.
3. Resize with **aspect-preserving contain** to `224×224`; fill remaining area with neutral grey (`128, 128, 128`). Do not stretch or centre-crop — a crop can cut off the object.
4. Convert to RGB (drop alpha), no mirror, no random crop, no colour jitter.
5. Emit bytes in NHWC order `[h][w][channel]`; length must be `224 * 224 * 3 = 150,528`.
6. Because the selected model is `uint8`, do **not** subtract means or divide by 255. Any normalisation must come from model metadata only.
7. Keep a separate ≤512-edge preview for `CaptureResultCard`; inference bytes are never used as the saved album thumbnail.

Unit test `test/services/recognition/preprocess_test.dart` must assert output length, byte order on a known 2×2 pixel pattern, padding colour, and orientation handling.

## 4. Label mapping

Only a curated subset of ImageNet classes is exposed to children. Every other class becomes `unknown`, even if its score is high.

| CurioCam `LabelId` | CurioCam name | ImageNet indices → class names | Notes |
|---|---|---|---|
| `label.object.cup.v1` | Cup / கோப்பை | `968` cup, `504` coffee mug | Mug is treated as a cup for playful discovery. |
| `label.object.ball.v1` | Ball / பந்து | `429` baseball, `430` basketball, `522` croquet ball, `574` golf ball, `722` ping-pong ball, `768` rugby ball, `805` soccer ball, `852` tennis ball, `890` volleyball | Curated ball classes only; no other sports equipment. |
| `label.animal.cat.v1` | Cat / பூனை | `281` tabby, `282` tiger cat, `283` Persian cat, `284` Siamese cat, `285` Egyptian cat | Marked `adultSupervise` in `HOME_EXPLORATION.md`. |
| `label.animal.dog.v1` | Dog / நாய் | `151` Chihuahua, `152` Japanese spaniel, `153` Maltese dog, `154` Pekinese, `155` Shih-Tzu, `162` beagle, `207` golden retriever, `208` Labrador retriever, `235` German shepherd, `251` dalmatian, `254` pug | Curated common breeds only, not all 118 dog classes. Marked `adultSupervise`. |
| `label.animal.bird.v1` | Bird / பறவை | `12` house finch, `13` junco, `14` indigo bunting, `15` robin, `16` bulbul, `17` jay, `18` magpie, `19` chickadee, `20` water ouzel, `84` peacock, `85` quail, `86` partridge, `87` African grey, `88` macaw, `89` sulphur-crested cockatoo, `90` lorikeet, `94` hummingbird, `96` toucan | Curated birds only. Marked `adultSupervise`. |
| `label.object.key.v1` | Key / சாவி | **none** | ImageNet has no `key` class. Key stays catalogue/manual-only in v1; it must not be guessed by the model. |

### Mapping rules

- `LabelMapService` holds an immutable `Map<int, LabelId>` built from the table above. Duplicate indices are a test failure.
- Take the top `maxResults = 3` outputs, filter to allowlisted indices, then take the first allowed result.
- Confidence is internal only. Threshold `0.55` for everyday suggestions; supervised labels use `0.65` before a suggestion may appear. These are suggestion filters, not safety gates, and are never displayed as scores. See `RECOGNITION_UNCERTAINTY.md`.
- If no allowed index survives filtering → `labelId = null` → unknown/manual path.
- Mapping changes bump the map version but not the model ID; record both in `MODEL_CARD.md`.
- Tamil names live in catalogue data/l10n, never in the mapping table or IDs.

## 5. Runtime flow

`RecognitionRepository.recognise(imageBytes)`:

1. `ImageResizeService` → exactly 150,528 RGB `uint8` bytes (224×224) plus a separate ≤512 px preview; resize happens once in a background isolate.
2. Assert tensor contract (§2). On mismatch → unknown.
3. `Interpreter.run(bytes, output)` on CPU, 1–2 threads, inside one warm recognition isolate with a reused output buffer. No GPU delegate, NNAPI/Play Services path, runtime delegate swap, or remote fallback in v1.
4. Decode scores via metadata quantisation params into `0..1`.
5. `LabelMapService.resolve(topAllowedIndex)` → `LabelId?`.
6. Return `RecognitionResult(labelId, confidence, source: tflite)`.
7. `StoryScreen` still requires explicit **Save discovery** before persistence.

`LocalInferenceService` loads the model lazily (never during app startup), keeps the interpreter and label map warm for the session, and allows exactly one in-flight request. A second tap is ignored; no queue or automatic retry exists. Results carry the originating request ID and are discarded if the child exits Scan, switches tabs, backgrounds the app, or the task is cancelled. Warm targets are ≤2 s p95 mid-range / ≤3 s on the reference modest profile, with cold load + first inference ≤4 s; a slow result is still honest and never becomes a guess. See `PERFORMANCE_OPTIMISATION.md` §§2, 5.

Web v1 skips steps 2–5 and uses `HeuristicMatchService` over the bundled reference images; its label IDs come from the same table so downstream stories and facts are identical.

## 6. Files and dependencies

Additive only:

```text
Source-Code/assets/models/catalogue_v1.tflite
Source-Code/assets/models/LICENSE.txt
Source-Code/assets/models/MODEL_CARD.md
lib/services/recognition/label_map_service.dart
lib/services/recognition/model_contract_service.dart
lib/repositories/recognition_repository.dart      # extended
test/services/recognition/preprocess_test.dart
test/services/recognition/label_mapping_test.dart
test/services/recognition/model_contract_test.dart
test/services/recognition/confidence_policy_test.dart
test/services/recognition/recognition_failure_paths_test.dart
test/widgets/recognition/uncertainty_card_test.dart
test/widgets/recognition/unknown_label_test.dart
```

Full label/threshold/unknown cases are specified in `AUTOMATED_TESTING.md` §§4–6; `FakeInterpreter` supplies declared tensors/scores or injected failures without the real model.

No new package: `flutter_litert ^4.5.0` and `image ^4.13.1` are already selected. `AssetManifestService` maps `model.catalogue.v1` → `assets/models/catalogue_v1.tflite`.

## 7. Integration verification (after Flutter is installed)

1. Copy the upstream artifact into `Source-Code/assets/models/catalogue_v1.tflite` and verify SHA-256 = `AA03E4017F54FD5C743BD397B0A3E136FAB0942F9C7CD715064A31CA3E4FC996` before adding it to git.
2. `flutter pub get` resolves `flutter_litert ^4.5.0` with Flutter/Dart ≥ 3.10.0.
3. `flutter test test/services/recognition/` passes tensor-contract, preprocessing, mapping, threshold-boundary, and failure-path tests; canonical cases are in `AUTOMATED_TESTING.md` §§4–6.
4. Load the bundled model on an Android device/emulator and log actual input/output tensor metadata; it must match §2.
5. Run bundled reference images for cup, ball, cat, dog, and bird; each must map to its expected `LabelId`.
6. Run a random non-catalogue image; result must be `unknown`, not a nearby label.
7. Confirm no HTTP request occurs during recognition (offline airplane-mode check).
8. `flutter analyze` = 0 errors.
9. Paste real profile output for warm/cold inference targets on the reference modest device; if the toolchain/device is unavailable, record “not verified yet”. Confirm no HTTP request occurs during model load or inference.

## 8. Acceptance criteria

1. A single Apache-2.0 TFLite model is bundled under a stable ID; nothing is downloaded at runtime.
2. Input shape, type, colour order, and preprocessing are asserted by tests and match the model contract.
3. Limited EN/Tamil label mapping uses stable `LabelId`s and explicit ImageNet indices; `key` is never guessed.
4. Non-allowlisted classes return `unknown` and enter the grown-up/manual path. This includes any face-, person-, body-, or biometric-like output; no face detection, embedding, or identification is performed (`CHILD_PRIVACY_SAFETY.md`).
5. Recognition writes no `DiscoveryRecord` until the story screen's explicit Save action.
6. No confidence, score, rank, streak, or reward is shown anywhere in the UI.
7. Web uses the same label IDs through the heuristic fallback and stays offline.
8. Model load/inference runs in one background isolate with a reused output buffer and one in-flight request; stale results are discarded and no cached label, queue, delegate swap, or timeout guess is introduced.
9. Tensor assertions, allow-list, thresholds, and quantisation decoding are unchanged by optimisation; measured warm/cold targets use real output or are marked “not verified yet” (`PERFORMANCE_OPTIMISATION.md`).
10. Warming weights/code never warms or reuses a previous recognition result.
11. Label mapping, 0.55/0.65/0.10 boundary cases, non-allow-listed/key classes, and every unknown source pass the deterministic unit/widget cases in `AUTOMATED_TESTING.md`; no test invents a label, score display, or device result.

Still pending before implementation: plan approval, the CurioCam remote URL, and the missing Flutter/JDK/Android SDK/Python toolchain.
