// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quiz_app/main.dart';
import 'package:quiz_app/screens/advanced_screen.dart';
import 'package:quiz_app/screens/beginner_screen.dart';
import 'package:quiz_app/screens/intermediate_screen.dart';
import 'package:quiz_app/screens/progress_screen.dart';
import 'package:quiz_app/screens/quiz_screen.dart';

void main() {
  testWidgets('Quiz app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const EnglishQuizApp());

    expect(find.text('English Fun Quiz!'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Alex');
    await tester.tap(find.text('Beginner'));

    expect(find.text('Years 1 and 2'), findsOneWidget);
    expect(find.text('Intermediate'), findsOneWidget);
    expect(find.text('Years 3 and 4'), findsOneWidget);
    expect(find.text('Advanced'), findsOneWidget);
    expect(find.text('Years 5 and 6'), findsOneWidget);
  });

  testWidgets('learning level pages can scroll', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final pages = [
      const KeyStage1Screen(username: 'Alex'),
      const KeyStage2Screen(username: 'Alex'),
      const AdvancedScreen(username: 'Alex'),
    ];

    for (final page in pages) {
      await tester.pumpWidget(MaterialApp(home: page));
      expect(find.text('Spelling'), findsOneWidget);

      final scrollable = tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.byType(Scrollable),
        ),
      );
      expect(scrollable.position.maxScrollExtent, greaterThan(0));

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      expect(scrollable.position.pixels, greaterThan(0));
    }
  });

  testWidgets('beginner spelling opens the word adventures', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: KeyStage1Screen(username: 'Alex')),
    );

    await tester.tap(find.text('Spelling'));
    await tester.pumpAndSettle();

    expect(find.text('Choose a word adventure, Alex!'), findsOneWidget);
    expect(find.text('Little Learners  ·  10 words  ·  Easy'), findsOneWidget);
  });

  testWidgets('spelling adventure shows game rewards', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: KeyStage1Screen(username: 'Alex')),
    );

    await tester.tap(find.text('Spelling'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Little Learners  ·  10 words  ·  Easy'));
    await tester.pumpAndSettle();

    expect(find.text('Streak'), findsOneWidget);
    expect(find.text('Star power'), findsOneWidget);
    expect(find.text('PLAY WORD'), findsOneWidget);
  });

  testWidgets('quiz magic wand removes two wrong answers once per quiz', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      const MaterialApp(
        home: QuizScreen(username: 'Alex', keyStage: 'KS1'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Question 1 of 10'), findsOneWidget);

    int visibleOptionCount() => List.generate(
      8,
      (index) => find.byKey(ValueKey('quiz-option-$index')),
    ).where((finder) => finder.evaluate().isNotEmpty).length;

    final visibleBefore = visibleOptionCount();
    expect(visibleBefore, greaterThan(2));

    await tester.tap(find.byKey(const ValueKey('magic-wand-button')));
    await tester.pumpAndSettle();

    expect(visibleOptionCount(), visibleBefore - 2);
    expect(find.text('Magic wand used!'), findsOneWidget);
    expect(find.byKey(const ValueKey('magic-wand-button')), findsNothing);
  });

  testWidgets('progress awards include spelling milestones', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      const MaterialApp(
        home: ProgressScreen(username: 'Alex', keyStage: 'KS1'),
      ),
    );
    await tester.pumpAndSettle();

    final awardsList = find.byWidgetPredicate(
      (widget) =>
          widget is ListView && widget.scrollDirection == Axis.horizontal,
    );
    await tester.drag(awardsList, const Offset(-1200, 0));
    await tester.pumpAndSettle();

    expect(find.text('Spelling Starter'), findsOneWidget);
    expect(find.text('Word Explorer'), findsOneWidget);
    expect(find.text('Perfect Speller'), findsOneWidget);
  });
}
