import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_litert/flutter_litert.dart';

import 'label_map_service.dart';
import 'preprocess_service.dart';

/// One allow-listed object suggested by the on-device detector.
///
/// [score] and [box] are internal only; they are never shown to children or
/// used to make a safety judgement.
class DetectionSuggestion {
  final String labelId;
  final double score;
  final List<double> box;

  const DetectionSuggestion({
    required this.labelId,
    required this.score,
    required this.box,
  });
}

class DetectionResult {
  final List<DetectionSuggestion> suggestions;

  const DetectionResult(this.suggestions);

  const DetectionResult.unavailable()
      : suggestions = const <DetectionSuggestion>[];

  bool get hasSuggestions => suggestions.isNotEmpty;
}

/// Pure decoder for the EfficientDet-Lite0 DetectionPostProcess output layout:
/// boxes `[1, N, 4]`, classes `[1, N]`, scores `[1, N]`, count `[1]`.
DecodeDetectionsResult decodeDetections({
  required Float32List boxes,
  required Float32List classes,
  required Float32List scores,
  required double count,
}) {
  final slots = classes.length;
  if (slots == 0 ||
      scores.length != slots ||
      boxes.length != slots * 4 ||
      !count.isFinite) {
    return const DecodeDetectionsResult.invalid();
  }
  final effectiveCount = math.min(count.toInt().clamp(0, slots), slots);
  final candidates = <DetectionSuggestion>[];

  for (var i = 0; i < effectiveCount; i++) {
    final score = scores[i];
    if (!score.isFinite) continue;
    final labelId = labelIdForDetectorClass(classes[i].round());
    // Non-allow-listed classes (including person/body-like classes) are
    // discarded here, before any UI, state, or storage.
    if (labelId == null || !meetsSuggestionThreshold(labelId, score)) continue;

    final rawBox = <double>[
      boxes[i * 4],
      boxes[i * 4 + 1],
      boxes[i * 4 + 2],
      boxes[i * 4 + 3],
    ];
    if (rawBox.any((v) => !v.isFinite)) continue;
    final box = rawBox.map((v) => v.clamp(0.0, 1.0)).toList(growable: false);
    candidates.add(
      DetectionSuggestion(labelId: labelId, score: score, box: box),
    );
  }

  candidates.sort((a, b) => b.score.compareTo(a.score));

  // Competing labels for the same region within 0.10 are ambiguous: drop all
  // of them rather than guessing between two close possibilities.
  final ambiguous = <int>{};
  for (var i = 0; i < candidates.length; i++) {
    for (var j = i + 1; j < candidates.length; j++) {
      if (candidates[i].labelId == candidates[j].labelId) continue;
      if ((candidates[i].score - candidates[j].score).abs() >= 0.10) continue;
      if (_intersectionOverUnion(candidates[i].box, candidates[j].box) > 0.5) {
        ambiguous.add(i);
        ambiguous.add(j);
      }
    }
  }

  final kept = <DetectionSuggestion>[];
  for (var i = 0; i < candidates.length; i++) {
    if (ambiguous.contains(i)) continue;
    final candidate = candidates[i];
    var overlaps = false;
    for (final existing in kept) {
      if (_intersectionOverUnion(candidate.box, existing.box) <= 0.5) continue;
      // Same object detected twice at slightly different coordinates.
      if (existing.labelId == candidate.labelId) {
        overlaps = true;
        break;
      }
    }
    if (!overlaps) kept.add(candidate);
    if (kept.length == detectorMaxSuggestions) break;
  }
  return DecodeDetectionsResult(kept);
}

class DecodeDetectionsResult {
  final List<DetectionSuggestion> suggestions;
  final bool valid;

  const DecodeDetectionsResult(this.suggestions) : valid = true;
  const DecodeDetectionsResult.invalid()
      : suggestions = const <DetectionSuggestion>[],
        valid = false;
}

double _intersectionOverUnion(List<double> a, List<double> b) {
  final y1 = math.max(a[0], b[0]);
  final x1 = math.max(a[1], b[1]);
  final y2 = math.min(a[2], b[2]);
  final x2 = math.min(a[3], b[3]);
  if (y2 <= y1 || x2 <= x1) return 0;
  final intersection = (y2 - y1) * (x2 - x1);
  final areaA = (a[2] - a[0]) * (a[3] - a[1]);
  final areaB = (b[2] - b[0]) * (b[3] - b[1]);
  final union = areaA + areaB - intersection;
  return union <= 0 ? 0 : intersection / union;
}

/// Lazily loads the bundled on-device detector and runs one in-flight request.
///
/// Any model, tensor-contract, decode, or inference failure fails closed to an
/// empty [DetectionResult], which leads to the neutral "not recognised yet"
/// UI and the manual catalogue path.
class ObjectDetectorService {
  ObjectDetectorService._();
  static final ObjectDetectorService instance = ObjectDetectorService._();

  Interpreter? _interpreter;
  bool _loading = false;

  bool _contractMatches(Interpreter interpreter) {
    final inputs = interpreter.getInputTensors();
    if (inputs.length != 1) return false;
    final input = inputs.first;
    if (input.type != TensorType.uint8) return false;
    final expectedInput = <int>[1, detectorInputSize, detectorInputSize, 3];
    if (input.shape.length != expectedInput.length) return false;
    for (var i = 0; i < expectedInput.length; i++) {
      if (input.shape[i] != expectedInput[i]) return false;
    }

    final outputs = interpreter.getOutputTensors();
    if (outputs.length != 4) return false;
    for (final output in outputs) {
      if (output.type != TensorType.float32) return false;
    }
    final slots = outputs[1].shape.length == 2 ? outputs[1].shape.last : 0;
    if (slots <= 0) return false;
    final boxesShape = outputs[0].shape;
    final classesShape = outputs[1].shape;
    final scoresShape = outputs[2].shape;
    final countShape = outputs[3].shape;
    return boxesShape.length == 3 &&
        boxesShape[0] == 1 &&
        boxesShape[1] == slots &&
        boxesShape[2] == 4 &&
        classesShape.length == 2 &&
        classesShape[0] == 1 &&
        classesShape[1] == slots &&
        scoresShape.length == 2 &&
        scoresShape[0] == 1 &&
        scoresShape[1] == slots &&
        countShape.length == 1 &&
        countShape[0] == 1;
  }

  Future<Interpreter?> _ready() async {
    final existing = _interpreter;
    if (existing != null) return existing;
    if (_loading) return null;
    _loading = true;
    try {
      final interpreter = await Interpreter.fromAsset(
        detectorAsset,
        options: InterpreterOptions()..threads = 2,
      );
      if (!_contractMatches(interpreter)) {
        interpreter.close();
        return null;
      }
      _interpreter = interpreter;
      return interpreter;
    } catch (_) {
      return null;
    } finally {
      _loading = false;
    }
  }

  Future<DetectionResult> detect(Uint8List imageBytes) async {
    try {
      final interpreter = await _ready();
      if (interpreter == null) return const DetectionResult.unavailable();
      final input = preprocessForDetector(imageBytes);
      final outputs = interpreter.getOutputTensors();
      final slots = outputs[1].shape[1];
      final boxes = Float32List(slots * 4);
      final classes = Float32List(slots);
      final scores = Float32List(slots);
      final count = Float32List(1);
      interpreter.runForMultipleInputs(<Object>[
        input
      ], <int, Object>{
        0: boxes,
        1: classes,
        2: scores,
        3: count,
      });
      final decoded = decodeDetections(
        boxes: boxes,
        classes: classes,
        scores: scores,
        count: count[0],
      );
      if (!decoded.valid) return const DetectionResult.unavailable();
      return DetectionResult(decoded.suggestions);
    } catch (_) {
      return const DetectionResult.unavailable();
    }
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
