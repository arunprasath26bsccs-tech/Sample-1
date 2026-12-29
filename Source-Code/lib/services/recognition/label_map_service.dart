/// CurioCam allow-list for the bundled on-device COCO object detector.
///
/// Only these curated class indices may ever become a child-facing suggestion.
/// Everything else — including `person` (index 0) — is discarded in memory
/// before any UI or storage. Confidence thresholds are internal suggestion
/// filters, never safety gates, and are never displayed to children.
library;

const String detectorAsset = 'assets/models/catalogue_detector_v1.tflite';
const int detectorInputSize = 320;
const int detectorMaxSuggestions = 3;

/// 0-based indices in the 91-entry COCO `labelmap.txt` packed in the model.
const Map<int, String> cocoDetectorAllowList = <int, String>{
  15: 'label.animal.bird.v1',
  16: 'label.animal.cat.v1',
  17: 'label.animal.dog.v1',
  36: 'label.object.ball.v1',
  46: 'label.object.cup.v1',
};

/// Labels marked `adultSupervise` in the CurioCam catalogue.
/// `label.object.key.v1` has no detector class and is manual/catalogue only.
const Set<String> adultSupervisedLabelIds = <String>{
  'label.animal.bird.v1',
  'label.animal.cat.v1',
  'label.animal.dog.v1',
};

const double everydayThreshold = 0.55;
const double adultSuperviseThreshold = 0.65;

String? labelIdForDetectorClass(int classIndex) =>
    cocoDetectorAllowList[classIndex];

bool isAdultSupervised(String labelId) =>
    adultSupervisedLabelIds.contains(labelId);

double thresholdForLabel(String labelId) =>
    isAdultSupervised(labelId) ? adultSuperviseThreshold : everydayThreshold;

bool meetsSuggestionThreshold(String labelId, double score) =>
    score >= thresholdForLabel(labelId);
