# CurioCam model card — `model.detector.v1`

## Purpose
On-device, offline multi-object detection for playful curiosity suggestions. The model proposes *content only*; it never decides safety, never identifies people or faces, and never uploads data.

## Artifact
| Property | Value |
|---|---|
| Stable asset ID | `model.detector.v1` |
| Bundled path | `Source-Code/assets/models/catalogue_detector_v1.tflite` |
| Upstream artifact | TensorFlow Lite Task Library `lite-model_efficientdet_lite0_detection_metadata_1.tflite` |
| Upstream URL | `https://storage.googleapis.com/download.tensorflow.org/models/tflite/task_library/object_detection/android/lite-model_efficientdet_lite0_detection_metadata_1.tflite` |
| Architecture | EfficientDet-Lite0, COCO-trained, post-processed detection outputs |
| Licence | Apache-2.0 (`Source-Code/assets/models/LICENSE.txt`) |
| Size | 4,563,519 bytes |
| SHA-256 | `2E04C53BFEAC0AC2A30C057C7E2A777594CE39BAAAC35A92F74FB1E8C4FC4E0B` |
| Runtime | `flutter_litert ^4.5.0` classic `Interpreter` on CPU; no runtime download |
| Network | None at load or inference |

## Deviation from `RECOGNITION_MODEL.md`
`RECOGNITION_MODEL.md` selects the single-label EfficientNet-Lite0 classifier. To support **more than one object in one picture**, CurioCam bundles this multi-object detector under a distinct stable ID (`model.detector.v1`). Detection is suggestive only and complies with `RECOGNITION_UNCERTAINTY.md`: allow-listed labels, internal thresholds, top-two margin, no displayed scores, explicit Save, and no safety verdict.

## Input / output contract (asserted at runtime)
- Input: `[1, 320, 320, 3]` `uint8` RGB, aspect-preserving contain with neutral grey `(128, 128, 128)` padding; EXIF orientation applied first.
- Outputs (`float32`):
  - `0`: detection boxes `[1, 25, 4]` (`[y_min, x_min, y_max, x_max]`, normalised `0..1`);
  - `1`: detected class indices `[1, 25]` (0-based indices into the model's 90-entry `labelmap.txt`);
  - `2`: class scores `[1, 25]`;
  - `3`: valid detection count `[1]`.
- Any tensor-shape, type, load, or decode mismatch fails closed to "I'm not sure yet" and the manual catalogue path.

## Allow-list (embedded 90-entry COCO `labelmap.txt`, 0-based)
| CurioCam `LabelId` | Detector index → label | Supervision |
|---|---|---|
| `label.animal.bird.v1` | `15` → bird | `adultSupervise` |
| `label.animal.cat.v1` | `16` → cat | `adultSupervise` |
| `label.animal.dog.v1` | `17` → dog | `adultSupervise` |
| `label.object.ball.v1` | `36` → sports ball | `everyday` |
| `label.object.cup.v1` | `46` → cup | `everyday` |
| `label.object.key.v1` | none — manual catalogue only | `everyday` |

Every other class — including `0` → `person`, all body/person-like classes, and all non-catalogue objects — is discarded immediately in memory before any UI, state, or storage. No face detection, face embedding, or person identification is performed.

## Suggestion policy (internal only; never displayed as numbers)
- `everyday` suggestions require score ≥ `0.55`.
- `adultSupervise` suggestions require score ≥ `0.65`.
- If two distinct allow-listed labels compete for the same region within `0.10`, both are dropped as ambiguous (no guessing). Distinct well-separated objects can still be suggested together.
- Duplicate/overlapping detections are merged; distinct allow-listed objects can be shown together (up to 3 suggestions per scan).
- When no allow-listed detection passes, the UI shows the neutral "I'm not sure yet" card with Try again / Choose from catalogue / Ask a grown-up.

## Limitations
- Trained on COCO; accuracy varies with lighting, occlusion, and unusual angles. A suggestion is a hint, not a verdict.
- `key` cannot be recognised by this model and is always reached through the catalogue.
- On-device inference performance has not been measured on a physical device in this environment (`adb devices` showed none).
