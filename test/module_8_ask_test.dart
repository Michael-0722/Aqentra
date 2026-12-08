import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/core/widgets/aqentra_button.dart';
import 'package:aqentra/features/questions/ask_question_screen.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Module 8 — Ask Question Tests', () {
    testWidgets('Subject selector is present and tappable', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: AskQuestionScreen(),
          ),
        ),
      );

      expect(find.text('Select Subject *'), findsOneWidget);
      expect(find.text('#Computer Science'), findsOneWidget);

      // Tap #Computer Science
      await tester.tap(find.text('#Computer Science'));
      await tester.pumpAndSettle();

      // Subject label displays chosen subject
      expect(find.text('Computer Science'), findsWidgets);
    });

    testWidgets('Submit without subject shows error', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: AskQuestionScreen(),
          ),
        ),
      );

      final postBtn = find.text('Post Question (+15 XP) →');
      await tester.ensureVisible(postBtn);
      await tester.pumpAndSettle();

      await tester.tap(postBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please select a subject'), findsOneWidget);
    });

    testWidgets('Title below minimum length shows char-count error', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: AskQuestionScreen(),
          ),
        ),
      );

      // Select subject
      await tester.ensureVisible(find.text('#Mathematics'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('#Mathematics'));
      await tester.pumpAndSettle();

      // Enter short title (less than 10 chars)
      final textFields = find.byType(TextFormField);
      await tester.enterText(textFields.first, 'Short');

      final postBtn = find.text('Post Question (+15 XP) →');
      await tester.ensureVisible(postBtn);
      await tester.pumpAndSettle();

      await tester.tap(postBtn);
      await tester.pumpAndSettle();

      expect(find.text('Title must be at least 10 characters'), findsOneWidget);
    });

    testWidgets('Anonymous toggle changes label text and updates state', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: AskQuestionScreen(),
          ),
        ),
      );

      // Initially posting with user's name
      expect(find.text('Posting as Alex Rivera'), findsOneWidget);

      // Toggle switch
      final switchFinder = find.byType(Switch);
      await tester.ensureVisible(switchFinder);
      await tester.pumpAndSettle();

      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      // Label updates to anonymous
      expect(find.text('Posting Anonymously'), findsOneWidget);
    });

    testWidgets('Post button is disabled while isLoading', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      appState.isLoading = true;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: AskQuestionScreen(),
          ),
        ),
      );

      final postBtn = find.byType(AqentraButton);
      final btnWidget = tester.widget<AqentraButton>(postBtn);
      expect(btnWidget.isLoading, isTrue);
      expect(btnWidget.onPressed, isNull);
    });

    testWidgets('Valid question submission adds to questions list and navigates', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      final initialCount = appState.questions.length;
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: AskQuestionScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      // Select subject
      await tester.ensureVisible(find.text('#Physics'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('#Physics'));
      await tester.pumpAndSettle();

      // Enter title and body
      final textFields = find.byType(TextFormField);
      await tester.enterText(textFields.at(0), 'How does quantum entanglement verify non-locality?');
      await tester.enterText(textFields.at(1), 'Here is the detailed context explaining Bell inequalities and CHSH game experiments.');

      final postBtn = find.text('Post Question (+15 XP) →');
      await tester.ensureVisible(postBtn);
      await tester.pumpAndSettle();

      await tester.tap(postBtn);
      await tester.pumpAndSettle();

      expect(appState.questions.length, equals(initialCount + 1));
      expect(appState.questions.first.title, equals('How does quantum entanglement verify non-locality?'));
      expect(navigatedRoute, equals('/feed'));
    });
  });
}
