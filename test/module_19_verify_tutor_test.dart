import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/features/tutor_verification/verify_tutor_screen.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Module 19 — Verify Tutor Flow Tests', () {
    testWidgets('Step 1 renders with subjects to teach', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: VerifyTutorScreen(),
          ),
        ),
      );

      expect(find.byKey(const Key('step_1_subjects_view')), findsOneWidget);
      expect(find.text('What subjects do you want to teach?'), findsOneWidget);
      expect(find.byKey(const Key('subject_chip_Computer Science')), findsOneWidget);
    });

    testWidgets('Next without required fields displays step validation errors', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: VerifyTutorScreen(),
          ),
        ),
      );

      // On Step 1 without selecting subject:
      final continueBtn = find.byKey(const Key('verify_next_button'));
      await tester.tap(continueBtn);
      await tester.pump();

      expect(find.text('Please select at least one subject to teach.'), findsOneWidget);

      // Select subject
      final csChip = find.byKey(const Key('subject_chip_Computer Science'));
      await tester.tap(csChip);
      await tester.pump();

      // Proceed to Step 2
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('step_2_experience_view')), findsOneWidget);

      // Attempt to advance Step 2 with < 50 chars
      await tester.tap(continueBtn);
      await tester.pump();

      expect(
        find.text('Please describe your tutoring experience (at least 50 characters).'),
        findsOneWidget,
      );
    });

    testWidgets('Valid multi-step submission sets tutor pending in AppState', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      final initialApps = appState.tutorApplications.length;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: VerifyTutorScreen(),
          ),
        ),
      );

      final continueBtn = find.byKey(const Key('verify_next_button'));

      // Step 1: Select Mathematics
      final mathChip = find.byKey(const Key('subject_chip_Mathematics'));
      await tester.ensureVisible(mathChip);
      await tester.pumpAndSettle();
      await tester.tap(mathChip);
      await tester.pump();
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      // Step 2: Enter 60 chars of experience
      final expField = find.byKey(const Key('experience_text_field'));
      await tester.enterText(
        expField,
        'I received an A+ in Linear Algebra and have tutored 40 undergrad students.',
      );
      await tester.pump();
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      // Step 3: Attach simulated proof document
      expect(find.byKey(const Key('step_3_proof_view')), findsOneWidget);
      await tester.tap(find.byKey(const Key('upload_document_button')));
      await tester.pump();
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      // Step 4: Review and submit
      expect(find.byKey(const Key('step_4_review_view')), findsOneWidget);
      final submitBtn = find.byKey(const Key('verify_submit_button'));
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // State check
      expect(appState.currentUser?.isTutorPending, isTrue);
      expect(appState.tutorApplications.length, initialApps + 1);
      expect(appState.tutorApplications.first.subjects, contains('Mathematics'));
    });

    testWidgets('Confirmation screen renders with CTA buttons after submit', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: VerifyTutorScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      final continueBtn = find.byKey(const Key('verify_next_button'));

      // Step 1
      final physicsChip = find.byKey(const Key('subject_chip_Physics'));
      await tester.ensureVisible(physicsChip);
      await tester.pumpAndSettle();
      await tester.tap(physicsChip);
      await tester.pump();
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      // Step 2
      final expField = find.byKey(const Key('experience_text_field'));
      await tester.enterText(
        expField,
        'Passionate physics major with research experience in electromagnetism and optics.',
      );
      await tester.pump();
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      // Step 3
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      // Step 4 Submit
      await tester.tap(find.byKey(const Key('verify_submit_button')));
      await tester.pumpAndSettle();

      // Confirmation screen verification
      expect(find.text('Application Submitted! 🎉'), findsOneWidget);
      expect(find.byKey(const Key('confirmation_feed_button')), findsOneWidget);
      expect(find.byKey(const Key('confirmation_profile_button')), findsOneWidget);

      // Return to feed CTA
      await tester.tap(find.byKey(const Key('confirmation_feed_button')));
      await tester.pumpAndSettle();
      expect(navigatedRoute, '/feed');
    });
  });
}
