import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/features/setup/academic_setup_screen.dart';
import 'package:aqentra/state/app_state.dart';
import 'package:aqentra/models/person_model.dart';

void main() {
  group('Module 6 — Academic Setup Tests', () {
    testWidgets('3 pages can be navigated through sequentially', (WidgetTester tester) async {
      final appState = AppState();
      appState.currentUser = const Person(
        id: 'u_test',
        displayName: 'Alex Rivera',
      );

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: AcademicSetupScreen(),
          ),
        ),
      );

      // Step 1 title
      expect(find.text('What level are you?'), findsOneWidget);

      // Select '2nd Year'
      await tester.tap(find.text('2nd Year'));
      await tester.pumpAndSettle();

      // Tap Next
      await tester.tap(find.text('Next →'));
      await tester.pumpAndSettle();

      // Step 2 title
      expect(find.text('Choose your subjects'), findsOneWidget);

      // Select 'Computer Science'
      await tester.tap(find.text('Computer Science'));
      await tester.pumpAndSettle();

      // Tap Next
      await tester.tap(find.text('Next →'));
      await tester.pumpAndSettle();

      // Step 3 title & photo upload controls
      expect(find.text('Your campus identity'), findsOneWidget);
      expect(find.byKey(const Key('setup_avatar_picker')), findsOneWidget);
      expect(find.byKey(const Key('setup_upload_photo_button')), findsOneWidget);
      expect(find.text('Complete Setup →'), findsOneWidget);
    });

    testWidgets('Next on step 1 without selection shows error', (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: AcademicSetupScreen(),
          ),
        ),
      );

      // Tap Next without selecting any level
      await tester.tap(find.text('Next →'));
      await tester.pumpAndSettle();

      expect(find.text('Please select your academic level'), findsOneWidget);
    });

    testWidgets('Subject pills toggle selected state correctly', (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: AcademicSetupScreen(),
          ),
        ),
      );

      // Go to Step 2
      await tester.tap(find.text('2nd Year'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next →'));
      await tester.pumpAndSettle();

      // Try tapping Next without selecting subject
      await tester.tap(find.text('Next →'));
      await tester.pumpAndSettle();
      expect(find.text('Please select at least 1 subject'), findsOneWidget);

      // Select Mathematics
      await tester.ensureVisible(find.text('Mathematics').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mathematics').last);
      await tester.pumpAndSettle();

      // Error clears
      expect(find.text('Please select at least 1 subject'), findsNothing);

      // Tap again to unselect
      await tester.ensureVisible(find.text('Mathematics').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mathematics').last);
      await tester.pumpAndSettle();

      // Next again shows error
      await tester.tap(find.text('Next →'));
      await tester.pumpAndSettle();
      expect(find.text('Please select at least 1 subject'), findsOneWidget);
    });

    testWidgets('Progress bar updates at each step', (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: AcademicSetupScreen(),
          ),
        ),
      );

      // Step 1: 1/3 (33%)
      FractionallySizedBox bar = tester.widget<FractionallySizedBox>(find.byKey(const Key('setupProgressBar')));
      expect(bar.widthFactor, closeTo(1 / 3, 0.01));

      // Advance to Step 2
      await tester.tap(find.text('2nd Year'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next →'));
      await tester.pumpAndSettle();

      // Step 2: 2/3 (66%)
      bar = tester.widget<FractionallySizedBox>(find.byKey(const Key('setupProgressBar')));
      expect(bar.widthFactor, closeTo(2 / 3, 0.01));

      // Advance to Step 3
      await tester.tap(find.text('Computer Science'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next →'));
      await tester.pumpAndSettle();

      // Step 3: 3/3 (100%)
      bar = tester.widget<FractionallySizedBox>(find.byKey(const Key('setupProgressBar')));
      expect(bar.widthFactor, closeTo(1.0, 0.01));
    });

    testWidgets('Submit calls completeSetup and navigates to /feed', (WidgetTester tester) async {
      final appState = AppState();
      appState.currentUser = const Person(
        id: 'u_123',
        displayName: 'Jordan Lee',
        setupComplete: false,
      );
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: AcademicSetupScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      // Step 1
      await tester.tap(find.text('2nd Year'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next →'));
      await tester.pumpAndSettle();

      // Step 2
      await tester.ensureVisible(find.text('Physics'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Physics'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next →'));
      await tester.pumpAndSettle();

      // Step 3: Fill school name and submit
      await tester.enterText(find.byType(TextFormField), 'UM • College of Computing Education');
      await tester.tap(find.text('Complete Setup →'));
      await tester.pumpAndSettle();

      expect(navigatedRoute, equals('/feed'));
      expect(appState.currentUser?.setupComplete, isTrue);
      expect(appState.currentUser?.schoolName, equals('UM • College of Computing Education'));
      expect(appState.currentUser?.academicLevel, equals('2nd Year'));
      expect(appState.currentUser?.subjects, contains('Physics'));
    });
  });
}
