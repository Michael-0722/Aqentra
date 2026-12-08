import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/core/theme/app_theme.dart';
import 'package:aqentra/core/widgets/aqentra_avatar.dart';
import 'package:aqentra/core/widgets/subject_pill.dart';
import 'package:aqentra/features/profile/own_profile_screen.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Module 17 — Own Profile Tests', () {
    testWidgets('Name, avatar, school, subject pills, and clean profile sections render without header pencil',
        (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: OwnProfileScreen(),
          ),
        ),
      );

      expect(find.byKey(const Key('edit_profile_icon_button')), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsOneWidget); // Only inside Edit Profile button
      expect(find.text('Alex Rivera'), findsOneWidget);
      expect(find.textContaining('UM • College of Computing Education'), findsOneWidget);
      expect(find.byType(AqentraAvatar), findsOneWidget);
      expect(find.byType(SubjectPill), findsWidgets);
      expect(find.text('Wallet & Perks'), findsOneWidget);
      expect(find.text('Activity'), findsOneWidget);
      expect(find.text('Account'), findsOneWidget);
      expect(find.text('Tutoring Chats & Files'), findsOneWidget);
    });

    testWidgets('XP progress bar and total XP render correctly', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: OwnProfileScreen(),
          ),
        ),
      );

      expect(find.byKey(const Key('profile_xp_text')), findsOneWidget);
      expect(find.text('420 XP total'), findsOneWidget);
      expect(find.byKey(const Key('profile_xp_progress_bar')), findsOneWidget);
    });

    testWidgets('Stats grid shows correct values for answers, questions, streak, and rating', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: OwnProfileScreen(),
          ),
        ),
      );

      expect(find.text('5 days 🔥'), findsOneWidget);
      expect(find.textContaining('★ 5.0'), findsOneWidget);
      expect(find.text('Answers'), findsOneWidget);
      expect(find.text('Questions'), findsOneWidget);
    });

    testWidgets('Sign Out triggers auth signOut and navigates to /login', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: OwnProfileScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      final signOutTile = find.byKey(const Key('profile_sign_out_tile'));
      await tester.ensureVisible(signOutTile);
      await tester.tap(signOutTile);
      await tester.pumpAndSettle();

      expect(appState.currentUser, isNull);
      expect(appState.currentUserId, isNull);
      expect(navigatedRoute, '/login');
    });

    testWidgets('Edit Profile button triggers navigation to /me/edit', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: OwnProfileScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      final editBtn = find.byKey(const Key('edit_profile_button'));
      await tester.tap(editBtn);
      await tester.pumpAndSettle();

      expect(navigatedRoute, '/me/edit');
    });

    testWidgets('Admin Panel tile is visible only for platform admin users', (WidgetTester tester) async {
      final adminState = AppState(loadInitialSeed: true);
      adminState.currentUser = adminState.currentUser!.copyWith(isAdmin: true);
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: adminState,
          child: MaterialApp(
            home: OwnProfileScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      final adminTile = find.byKey(const Key('profile_admin_tile'));
      expect(adminTile, findsOneWidget);
      await tester.ensureVisible(adminTile);
      await tester.tap(adminTile);
      await tester.pumpAndSettle();
      expect(navigatedRoute, '/admin');

      // Non-admin user does not see Admin Panel tile
      final studentState = AppState(loadInitialSeed: true);
      studentState.currentUser = studentState.currentUser!.copyWith(isAdmin: false);

      await tester.pumpWidget(
        AqentraScope(
          notifier: studentState,
          child: MaterialApp(
            key: UniqueKey(),
            home: const OwnProfileScreen(),
          ),
        ),
      );

      expect(find.byKey(const Key('profile_admin_tile')), findsNothing);
    });

    testWidgets('Obsidian Dark Mode renders cleanly on 360px narrow phone without overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final appState = AppState(loadInitialSeed: true)..setDarkMode(true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const OwnProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Alex Rivera'), findsOneWidget);
      expect(find.text('Wallet & Perks'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Obsidian Dark'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Appearance selector switches between Clean Light and Obsidian Dark mode',
        (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      expect(appState.isDarkMode, isFalse);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: OwnProfileScreen(),
          ),
        ),
      );

      expect(find.text('Clean Light'), findsOneWidget);

      final darkBtn = find.byKey(const Key('profile_theme_dark_btn'));
      await tester.ensureVisible(darkBtn);
      await tester.tap(darkBtn);
      await tester.pumpAndSettle();

      expect(appState.isDarkMode, isTrue);
      expect(find.text('Obsidian Dark'), findsOneWidget);

      final lightBtn = find.byKey(const Key('profile_theme_light_btn'));
      await tester.tap(lightBtn);
      await tester.pumpAndSettle();

      expect(appState.isDarkMode, isFalse);
      expect(find.text('Clean Light'), findsOneWidget);
    });
  });
}
