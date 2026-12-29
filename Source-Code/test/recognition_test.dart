import 'dart:typed_data';

import 'package:curiocam/main.dart' as app;
import 'package:curiocam/services/recognition/label_map_service.dart';
import 'package:curiocam/services/recognition/object_detector_service.dart';
import 'package:curiocam/services/recognition/preprocess_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_litert/flutter_litert.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

Future<app.AppState> _freshState() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final state = app.AppState(prefs);
  await state.load();
  return state;
}

DecodeDetectionsResult _decode({
  required List<double> boxes,
  required List<double> classes,
  required List<double> scores,
  required double count,
}) =>
    decodeDetections(
      boxes: Float32List.fromList(boxes),
      classes: Float32List.fromList(classes),
      scores: Float32List.fromList(scores),
      count: count,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('allow-list and thresholds', () {
    test('only the five curated COCO classes are allowed', () {
      expect(cocoDetectorAllowList.keys.toSet(), <int>{15, 16, 17, 36, 46});
      expect(labelIdForDetectorClass(0), isNull); // person is never allowed
      expect(labelIdForDetectorClass(15), 'label.animal.bird.v1');
      expect(labelIdForDetectorClass(16), 'label.animal.cat.v1');
      expect(labelIdForDetectorClass(17), 'label.animal.dog.v1');
      expect(labelIdForDetectorClass(36), 'label.object.ball.v1');
      expect(labelIdForDetectorClass(46), 'label.object.cup.v1');
      expect(labelIdForDetectorClass(999), isNull);
      expect(labelIdForDetectorClass(-1), isNull);
    });

    test('everyday and adultSupervise thresholds are enforced at equality', () {
      expect(thresholdForLabel('label.object.cup.v1'), 0.55);
      expect(thresholdForLabel('label.object.ball.v1'), 0.55);
      expect(thresholdForLabel('label.animal.dog.v1'), 0.65);
      expect(meetsSuggestionThreshold('label.object.cup.v1', 0.5499), isFalse);
      expect(meetsSuggestionThreshold('label.object.cup.v1', 0.55), isTrue);
      expect(meetsSuggestionThreshold('label.animal.dog.v1', 0.6499), isFalse);
      expect(meetsSuggestionThreshold('label.animal.dog.v1', 0.65), isTrue);
      expect(
        app.catalogueById('label.animal.cat.v1')!.needsAdult,
        isTrue,
      );
      expect(
        app.catalogueById('label.object.key.v1')!.manualOnly,
        isTrue,
      );
    });
  });

  group('preprocessing', () {
    test('fails closed on undecodable bytes', () {
      expect(
        () => preprocessForDetector(Uint8List.fromList(<int>[1, 2, 3, 4])),
        throwsA(isA<FormatException>()),
      );
    });

    test('preserves aspect ratio with neutral grey padding', () {
      final sample = img.Image(width: 640, height: 320, numChannels: 3);
      for (final pixel in sample) {
        pixel
          ..r = 220
          ..g = 40
          ..b = 10;
      }
      final bytes = Uint8List.fromList(img.encodePng(sample));
      final input = preprocessForDetector(bytes);
      expect(input.length, 1 * 320 * 320 * 3);
      // Wide 2:1 image contains to 320x160, leaving 80px grey bars top/bottom.
      final topLeft = <int>[input[0], input[1], input[2]];
      expect(topLeft, <int>[128, 128, 128]);
      final middle = (160 * 320 + 160) * 3;
      expect(<int>[input[middle], input[middle + 1], input[middle + 2]],
          isNot(<int>[128, 128, 128]));
    });
  });

  group('detection decoding', () {
    test('keeps multiple distinct allow-listed objects above threshold', () {
      final result = _decode(
        boxes: <double>[
          0.1, 0.1, 0.3, 0.3, // cup
          0.6, 0.6, 0.85, 0.85, // dog
          0.4, 0.4, 0.5, 0.5, // low-score cat, below 0.65
        ],
        classes: <double>[46, 17, 16],
        scores: <double>[0.91, 0.78, 0.40],
        count: 3,
      );
      expect(result.valid, isTrue);
      expect(result.suggestions.map((s) => s.labelId), <String>[
        'label.object.cup.v1',
        'label.animal.dog.v1',
      ]);
      // Score is internal only and never exposed to the child-facing UI.
      expect(result.suggestions.first.score, closeTo(0.91, 1e-6));
    });

    test('discards person and non-allow-listed classes', () {
      final result = _decode(
        boxes: <double>[0.1, 0.1, 0.5, 0.5, 0.2, 0.2, 0.6, 0.6],
        classes: <double>[0, 48], // person, fork
        scores: <double>[0.99, 0.97],
        count: 2,
      );
      expect(result.suggestions, isEmpty);
    });

    test('competing labels on the same object within 0.10 are not guessed', () {
      final result = _decode(
        boxes: <double>[0.1, 0.1, 0.4, 0.4, 0.11, 0.11, 0.41, 0.41],
        classes: <double>[16, 17], // cat, dog on the same region
        scores: <double>[0.72, 0.68],
        count: 2,
      );
      expect(result.suggestions, isEmpty);
    });

    test('merges duplicate overlapping detections of the same label', () {
      final result = _decode(
        boxes: <double>[0.1, 0.1, 0.4, 0.4, 0.11, 0.11, 0.41, 0.41],
        classes: <double>[46, 46],
        scores: <double>[0.88, 0.81],
        count: 2,
      );
      expect(result.suggestions.length, 1);
      expect(result.suggestions.first.labelId, 'label.object.cup.v1');
    });

    test('caps at three suggestions and rejects malformed tensors', () {
      final many = _decode(
        boxes: <double>[
          0.0,
          0.0,
          0.1,
          0.1,
          0.2,
          0.2,
          0.3,
          0.3,
          0.4,
          0.4,
          0.5,
          0.5,
          0.6,
          0.6,
          0.7,
          0.7,
        ],
        classes: <double>[46, 36, 15, 17],
        scores: <double>[0.99, 0.96, 0.85, 0.80],
        count: 4,
      );
      expect(many.suggestions.length, detectorMaxSuggestions);
      expect(many.suggestions.map((s) => s.labelId), <String>[
        'label.object.cup.v1',
        'label.object.ball.v1',
        'label.animal.bird.v1',
      ]);
      expect(
          _decode(
                  boxes: <double>[0],
                  classes: <double>[46],
                  scores: <double>[0.9],
                  count: 1)
              .valid,
          isFalse);
      expect(
          _decode(
                  boxes: <double>[0, 0, 0, 0],
                  classes: <double>[46],
                  scores: <double>[0.9],
                  count: double.nan)
              .valid,
          isFalse);
    });
  });

  group('bundled model contract', () {
    test(
        'loads on-device with the expected tensors and fails closed on garbage',
        () async {
      final interpreter = await Interpreter.fromAsset(detectorAsset);
      addTearDown(interpreter.close);

      final inputs = interpreter.getInputTensors();
      expect(inputs.length, 1);
      expect(inputs.first.shape, <int>[1, 320, 320, 3]);
      expect(inputs.first.type, TensorType.uint8);

      final outputs = interpreter.getOutputTensors();
      expect(outputs.length, 4);
      expect(
          outputs.map((t) => t.type).toSet(), <TensorType>{TensorType.float32});
      expect(outputs[0].shape, <int>[1, 25, 4]);
      expect(outputs[1].shape, <int>[1, 25]);
      expect(outputs[2].shape, <int>[1, 25]);
      expect(outputs[3].shape, <int>[1]);

      final result = await ObjectDetectorService.instance
          .detect(Uint8List.fromList(<int>[1, 2, 3, 4]));
      expect(result.hasSuggestions, isFalse);
    });
  });

  group('multi-object UI', () {
    testWidgets('shows multiple suggestions and opens full details for each',
        (tester) async {
      final state = await _freshState();
      final cup = app.catalogueById('label.object.cup.v1')!;
      final dog = app.catalogueById('label.animal.dog.v1')!;

      await tester.pumpWidget(
        MaterialApp(
          home: app.DetectedObjectsScreen(
            state: state,
            items: <app.LabelItem>[cup, dog],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Things we spotted'), findsWidgets);
      expect(find.text('Cup'), findsOneWidget);
      expect(find.text('Dog'), findsOneWidget);
      expect(find.text('I’m not sure yet.'), findsNothing);

      await tester.tap(find.text('Dog'));
      await tester.pumpAndSettle();

      expect(
          find.text('A gentle guess from the on-device helper.'), findsNothing);
      expect(
        find.text(
          'A gentle guess from the on-device helper. Check it together with a grown-up.',
        ),
        findsOneWidget,
      );
      expect(find.text('A little fact'), findsOneWidget);
      expect(find.text('Source for grown-ups'), findsOneWidget);
      expect(find.text('Ask a grown-up'), findsOneWidget);
      expect(find.text('Save discovery'), findsNothing);
      expect(find.text('Other things we spotted'), findsOneWidget);

      await tester.tap(find.text('Cup'));
      await tester.pumpAndSettle();

      expect(find.text('Cup'), findsWidgets);
      expect(find.text('Save discovery'), findsOneWidget);
      expect(find.text('A little fact'), findsOneWidget);
      expect(find.text('Source for grown-ups'), findsOneWidget);
    });

    testWidgets('unknown result offers retry, catalogue, and ask a grown-up',
        (tester) async {
      final state = await _freshState();

      await tester.pumpWidget(
        MaterialApp(
          home: app.DetectedObjectsScreen(
            state: state,
            items: const <app.LabelItem>[],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('I’m not sure yet.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Choose from list'), findsOneWidget);
      expect(find.text('Ask a grown-up'), findsOneWidget);
      expect(find.text('Save discovery'), findsNothing);
    });
  });
}
