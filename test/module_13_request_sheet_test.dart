import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/features/tutoring/sheets/request_tutoring_sheet.dart';
import 'package:aqentra/models/person_model.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Module 13 — Request Tutoring Sheet Tests', () {
    const testTutor = Person(
      id: 'tutor_sarah',
      displayName: 'Sarah Chen',
      schoolName: 'MIT • Senior',
      isTutor: true,
      isVerified: true,
      subjects: ['Computer Science', 'Mathematics'],
    );

    testWidgets('Sheet shows tutor name and school info', (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: Scaffold(
              body: RequestTutoringSheet(tutor: testTutor),
            ),
          ),
        ),
      );

      expect(find.text('Sarah Chen'), findsOneWidget);
      expect(find.text('MIT • Senior'), findsOneWidget);
    });

    testWidgets('Subject selector is present and lists tutor subjects', (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: Scaffold(
              body: RequestTutoringSheet(tutor: testTutor),
            ),
          ),
        ),
      );

      expect(find.byType(ChoiceChip), findsNWidgets(2));
      expect(find.text('Computer Science'), findsOneWidget);
      expect(find.text('Mathematics'), findsOneWidget);
    });

    testWidgets('Submit without selecting a subject shows error message', (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: Scaffold(
              body: RequestTutoringSheet(tutor: testTutor),
            ),
          ),
        ),
      );

      final submitBtn = find.text('Send Tutoring Request');
      await tester.tap(submitBtn);
      await tester.pump();

      expect(find.text('Please select a subject'), findsOneWidget);
      expect(appState.tutoringSessions.length, 0);
    });

    testWidgets('Valid submit adds session to state and shows success SnackBar', (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: Scaffold(
              body: RequestTutoringSheet(tutor: testTutor),
            ),
          ),
        ),
      );

      // Select Computer Science chip
      final csChip = find.text('Computer Science');
      await tester.tap(csChip);
      await tester.pump();

      // Submit
      final submitBtn = find.text('Send Tutoring Request');
      await tester.tap(submitBtn);
      await tester.pump();

      // Check session added
      expect(appState.tutoringSessions.length, 1);
      expect(appState.tutoringSessions.first.tutorId, 'tutor_sarah');
      expect(appState.tutoringSessions.first.subject, 'Computer Science');

      // Check SnackBar
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('🎉 Tutoring request sent to Sarah Chen!'), findsOneWidget);
    });
  });
}
