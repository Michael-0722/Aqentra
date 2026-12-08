import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/features/profile/public_profile_screen.dart';
import 'package:aqentra/core/widgets/aqentra_avatar.dart';
import 'package:aqentra/core/widgets/subject_pill.dart';
import 'package:aqentra/models/person_model.dart';
import 'package:aqentra/models/question_model.dart';
import 'package:aqentra/models/answer_model.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Module 12 — Public Profile Tests', () {
    testWidgets('Name, avatar, and subject pills render', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: PublicProfileScreen(userId: 'tutor_sarah'),
          ),
        ),
      );

      // Verify name, avatar, and subjects
      expect(find.text('Sarah Chen'), findsWidgets);
      expect(find.byType(AqentraAvatar), findsOneWidget);
      expect(find.byType(SubjectPill), findsWidgets);
      expect(find.text('#Computer Science'), findsWidgets);
    });

    testWidgets('Stats row renders correct XP, answers, and rating', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: PublicProfileScreen(userId: 'tutor_sarah'),
          ),
        ),
      );

      expect(find.text('⭐ 1840'), findsOneWidget);
      expect(find.text('Campus XP'), findsOneWidget);
      expect(find.text('★ 5.0'), findsOneWidget); // 4.95 rounded to 1 decimal: 5.0
      expect(find.text('Rating'), findsOneWidget);
    });

    testWidgets('Request button is visible for tutors but hidden for non-tutors', (WidgetTester tester) async {
      final appState = AppState();
      appState.tutors = [
        const Person(
          id: 't_tutor',
          displayName: 'Tutor Alice',
          isTutor: true,
          subjects: ['Physics'],
        ),
        const Person(
          id: 'u_student',
          displayName: 'Student Bob',
          isTutor: false,
          subjects: ['Physics'],
        ),
      ];

      // 1. For Tutor: Request button is present
      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: PublicProfileScreen(userId: 't_tutor'),
          ),
        ),
      );
      expect(find.text('Request Tutoring →'), findsOneWidget);

      // 2. For non-tutor Student: Request button is hidden
      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: PublicProfileScreen(userId: 'u_student'),
          ),
        ),
      );
      expect(find.text('Request Tutoring →'), findsNothing);
    });

    testWidgets('Both Questions and Answers tabs render user content', (WidgetTester tester) async {
      final appState = AppState();
      appState.tutors = [
        const Person(
          id: 'u_active',
          displayName: 'Active Peer',
          isTutor: false,
          subjects: ['Math'],
        ),
      ];
      appState.questions = [
        Question(
          id: 'q_active_1',
          authorId: 'u_active',
          authorName: 'Active Peer',
          subject: 'Math',
          title: 'Active Peer Question Title',
          body: 'Active Peer Question Body text here...',
          createdAt: DateTime.now(),
        ),
      ];
      appState.answers = [
        Answer(
          id: 'a_active_1',
          questionId: 'q_other',
          authorId: 'u_active',
          authorName: 'Active Peer',
          body: 'Here is my peer solution to the calculus question.',
          likeCount: 4,
          createdAt: DateTime.now(),
        ),
      ];

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: PublicProfileScreen(userId: 'u_active'),
          ),
        ),
      );

      // On Questions tab: question title is displayed
      expect(find.text('Active Peer Question Title'), findsOneWidget);

      // Switch to Answers tab
      await tester.tap(find.text('Answers (1)'));
      await tester.pumpAndSettle();

      // On Answers tab: answer body is displayed
      expect(find.text('Here is my peer solution to the calculus question.'), findsOneWidget);
      // Non-tutor without reviews hides Reviews tab
      expect(find.textContaining('Reviews ('), findsNothing);
    });

    testWidgets('Verified tutor shows Reviews tab with verified student feedback', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: PublicProfileScreen(userId: 'tutor_sarah'),
          ),
        ),
      );

      final reviewsTab = find.text('Reviews (2)');
      expect(reviewsTab, findsOneWidget);
      await tester.tap(reviewsTab);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('public_profile_reviews_summary')), findsOneWidget);
      expect(find.text('5★'), findsOneWidget);
      expect(find.text('1★'), findsOneWidget);

      await tester.drag(find.byType(ListView).last, const Offset(0, -180));
      await tester.pumpAndSettle();

      expect(find.text('Jordan Smith'), findsOneWidget);
      expect(find.text('Walked me through tree DP step-by-step until edge cases clicked.'), findsOneWidget);
      expect(find.text('✓ Verified Session'), findsWidgets);

      await tester.drag(find.byType(ListView).last, const Offset(0, -220));
      await tester.pumpAndSettle();

      expect(find.text('Emily Vance'), findsOneWidget);
      expect(find.text('4.5'), findsOneWidget);
      expect(find.byIcon(Icons.star_half_rounded), findsOneWidget);
    });
  });
}
