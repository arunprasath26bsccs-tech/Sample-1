import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:curiocam/main.dart' as app;

Future<app.AppState> _freshState() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final state = app.AppState(prefs);
  await state.load();
  return state;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('home shows the grown-up note and explore entry', (tester) async {
    final state = await _freshState();

    await tester.pumpWidget(app.CurioCamApp(state: state));
    await tester.pumpAndSettle();

    expect(find.text('CurioCam'), findsOneWidget);
    expect(find.text('Explore with a grown-up'), findsOneWidget);
    expect(find.text('What shall we discover?'), findsOneWidget);
  });

  testWidgets('tapping the grown-up note opens the together guide',
      (tester) async {
    final state = await _freshState();

    await tester.pumpWidget(app.CurioCamApp(state: state));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Explore with a grown-up'));
    await tester.pumpAndSettle();

    expect(find.text('Explore together'), findsOneWidget);
    expect(
      find.text('CurioCam is made for a child and a grown-up to use together.'),
      findsOneWidget,
    );
    expect(find.text('Ready to explore'), findsOneWidget);

    await tester.tap(find.text('Ready to explore'));
    await tester.pumpAndSettle();

    expect(find.text('Explore together'), findsNothing);
  });

  testWidgets('browse the discovery list opens the catalogue', (tester) async {
    final state = await _freshState();

    await tester.pumpWidget(app.CurioCamApp(state: state));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Browse the discovery list'));
    await tester.pumpAndSettle();

    expect(find.text('Choose something'), findsOneWidget);
    expect(find.text('Cup'), findsOneWidget);
  });

  testWidgets('ask a grown-up offers to open the parent area', (tester) async {
    final state = await _freshState();
    final cat = app.catalogueById('label.animal.cat.v1')!;
    var openedParent = false;

    await tester.pumpWidget(
      MaterialApp(
        home: app.StoryScreen(
          item: cat,
          state: state,
          onOpenParent: () => openedParent = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ask a grown-up'), findsOneWidget);
    await tester.ensureVisible(find.text('Ask a grown-up'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ask a grown-up'));
    await tester.pumpAndSettle();

    expect(find.text('Open Parent area'), findsOneWidget);
    await tester.tap(find.text('Open Parent area'));
    await tester.pumpAndSettle();

    expect(openedParent, isTrue);
  });

  testWidgets('language toggle switches to Tamil', (tester) async {
    final state = await _freshState();

    await tester.pumpWidget(app.CurioCamApp(state: state));
    await tester.pumpAndSettle();

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(find.text('ஆராய்'), findsWidgets);
    expect(find.text('ஒரு பெரியவருடன் ஆராயுங்கள்'), findsOneWidget);
  });
}
