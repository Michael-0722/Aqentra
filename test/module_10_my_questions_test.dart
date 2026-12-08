import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/features/questions/my_questions_screen.dart';
import 'package:aqentra/features/feed/widgets/question_card.dart';
import 'package:aqentra/models/question_model.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Module 10 — My Questions Tests', () {
    testWidgets('Only current user questions are shown in All tab', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      // current user is 'user_alex'

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: MyQuestionsScreen(),
          ),
        ),
      );

      // Seed data has 1 question by 'user_alex' (Dijkstra) and other questions by Emily, Jordan, etc.
      expect(find.byType(QuestionCard), findsOneWidget);
      expect(find.textContaining('Dijkstra'), findsOneWidget);
      expect(find.textContaining('Taylor'), findsNothing);
    });

    testWidgets('Tabs filter between Answered and Open questions', (WidgetTester tester) async {
      final appState = AppState();
      appState.currentUserId = 'u_alex';

      // 1 answered question and 1 open question
      appState.questions = [
        Question(
          id: 'q_answered',
          authorId: 'u_alex',
          authorName: 'Alex Rivera',
          subject: 'Computer Science',
          title: 'Answered Question on Data Structures',
          body: 'Here is the detailed body for the answered question.',
          answerCount: 2,
          createdAt: DateTime.now(),
        ),
        Question(
          id: 'q_open',
          authorId: 'u_alex',
          authorName: 'Alex Rivera',
          subject: 'Mathematics',
          title: 'Open Question Waiting For Answer',
          body: 'Here is the detailed body for the open question waiting for help.',
          answerCount: 0,
          createdAt: DateTime.now(),
        ),
      ];

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: MyQuestionsScreen(),
          ),
        ),
      );

      // On 'All' tab: both cards are present
      expect(find.textContaining('Answered Question on Data Structures'), findsOneWidget);
      expect(find.textContaining('Open Question Waiting For Answer'), findsOneWidget);

      // Tap 'Answered (1)' tab
      await tester.tap(find.text('Answered (1)'));
      await tester.pumpAndSettle();

      // Only answered question is visible
      expect(find.textContaining('Answered Question on Data Structures'), findsOneWidget);
      expect(find.textContaining('Open Question Waiting For Answer'), findsNothing);

      // Tap 'Open (1)' tab
      await tester.tap(find.text('Open (1)'));
      await tester.pumpAndSettle();

      // Only open question is visible
      expect(find.textContaining('Open Question Waiting For Answer'), findsOneWidget);
      expect(find.textContaining('Answered Question on Data Structures'), findsNothing);
    });

    testWidgets('Empty state renders when user has no questions', (WidgetTester tester) async {
      final appState = AppState();
      appState.currentUserId = 'user_newbie';
      appState.questions = [];

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: MyQuestionsScreen(),
          ),
        ),
      );

      expect(find.text('You haven\'t asked any questions yet.'), findsOneWidget);
      expect(find.text('Ask a Question →'), findsOneWidget);
    });

    testWidgets('Empty state CTA navigates to /ask', (WidgetTester tester) async {
      final appState = AppState();
      appState.currentUserId = 'user_newbie';
      appState.questions = [];
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: MyQuestionsScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      final askCta = find.text('Ask a Question →');
      expect(askCta, findsOneWidget);

      await tester.tap(askCta);
      await tester.pumpAndSettle();

      expect(navigatedRoute, equals('/ask'));
    });
  });
}
