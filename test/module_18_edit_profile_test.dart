import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/features/profile/edit_profile_screen.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Module 18 — Edit Profile Tests', () {
    testWidgets('Fields are pre-filled with current profile data', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: EditProfileScreen(),
          ),
        ),
      );

      // Check pre-filled text in controllers
      expect(find.text('Alex'), findsOneWidget);
      expect(find.text('Rivera'), findsOneWidget);
      expect(find.text('UM • College of Computing Education'), findsOneWidget);
      expect(find.byKey(const Key('edit_level_chip_2nd Year')), findsOneWidget);
      expect(find.byKey(const Key('edit_subject_chip_Computer Science')), findsOneWidget);
    });

    testWidgets('Bio character counter updates and enforces max 200 chars', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: EditProfileScreen(),
          ),
        ),
      );

      final counterFinder = find.byKey(const Key('edit_bio_counter'));
      expect(counterFinder, findsOneWidget);

      // Enter 205 characters into bio
      final longBio = 'A' * 205;
      final bioField = find.byKey(const Key('edit_bio_field'));
      await tester.enterText(bioField, longBio);
      await tester.pump();

      expect(find.text('205 / 200'), findsOneWidget);

      // Tap save
      final saveBtn = find.byKey(const Key('edit_profile_save_button'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pump();

      // Error message should appear
      expect(find.text('Bio cannot exceed 200 characters.'), findsOneWidget);
    });

    testWidgets('Save triggers profile update in AppState and pops', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      bool didSave = false;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: EditProfileScreen(
              onSaveSuccess: () => didSave = true,
            ),
          ),
        ),
      );

      // Modify first name and school
      final firstField = find.byKey(const Key('edit_first_name_field'));
      await tester.enterText(firstField, 'Alexandro');

      final schoolField = find.byKey(const Key('edit_school_field'));
      await tester.enterText(schoolField, 'Stanford University');

      final saveBtn = find.byKey(const Key('edit_profile_save_button'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(didSave, isTrue);
      expect(appState.currentUser?.displayName, 'Alexandro Rivera');
      expect(appState.currentUser?.schoolName, 'Stanford University');
    });

    testWidgets('Cancel button pops without saving changes', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: EditProfileScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      // Modify first name without saving
      final firstField = find.byKey(const Key('edit_first_name_field'));
      await tester.enterText(firstField, 'Unsaved');

      // Tap Cancel button
      final cancelBtn = find.byKey(const Key('edit_profile_cancel_text_button'));
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();

      expect(appState.currentUser?.displayName, 'Alex Rivera');
      expect(navigatedRoute, '/me');
    });
  });
}
