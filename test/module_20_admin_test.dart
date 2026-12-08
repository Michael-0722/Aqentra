import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/features/admin/admin_screen.dart';
import 'package:aqentra/models/person_model.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Module 20 — Admin Panel Tests', () {
    testWidgets('Non-admin user sees 403 Access Denied screen', (WidgetTester tester) async {
      final appState = AppState();
      appState.currentUser = const Person(
        id: 'user_regular',
        displayName: 'Regular Student',
        isAdmin: false,
      );
      appState.currentUserId = 'user_regular';

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: AdminScreen(),
          ),
        ),
      );

      expect(find.text('Access Denied (403)'), findsOneWidget);
      expect(
        find.text('This area is restricted to Aqentra platform administrators.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('forbidden_feed_button')), findsOneWidget);
      expect(find.text('Admin & Moderation'), findsNothing);
    });

    testWidgets('Unauthenticated user sees 403 Access Denied screen', (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: AdminScreen(),
          ),
        ),
      );

      expect(find.text('Access Denied (403)'), findsOneWidget);
      expect(
        find.text('This area is restricted to Aqentra platform administrators.'),
        findsOneWidget,
      );
      expect(find.text('Admin & Moderation'), findsNothing);
    });

    AppState _adminSeedState() {
      final s = AppState(loadInitialSeed: true);
      s.currentUser = s.currentUser!.copyWith(isAdmin: true);
      return s;
    }

    testWidgets('Applications tab lists pending tutor applications for authorized admin', (WidgetTester tester) async {
      final appState = _adminSeedState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: AdminScreen(),
          ),
        ),
      );

      expect(find.text('Admin & Moderation'), findsOneWidget);
      expect(find.text('Applications'), findsOneWidget);
      expect(find.text('Lucas Miller'), findsOneWidget);
      expect(find.textContaining('Teaching assistant for CS 101'), findsOneWidget);
      expect(find.byKey(const Key('approve_app_app_1')), findsOneWidget);
      expect(find.byKey(const Key('deny_app_app_1')), findsOneWidget);
    });

    testWidgets('Approve action updates tutor application status to approved', (WidgetTester tester) async {
      final appState = _adminSeedState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: AdminScreen(),
          ),
        ),
      );

      await tester.tap(find.text('Applications'));
      await tester.pumpAndSettle();

      final approveBtn = find.byKey(const Key('approve_app_app_1'));
      expect(approveBtn, findsOneWidget);

      await tester.ensureVisible(approveBtn);
      await tester.pumpAndSettle();
      await tester.tap(approveBtn);
      await tester.pump();

      // Check state
      final app = appState.tutorApplications.firstWhere((a) => a.id == 'app_1');
      expect(app.status, 'approved');

      // Check feedback
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('Lucas Miller approved as campus tutor'), findsOneWidget);
    });

    testWidgets('Flags tab lists reported content with moderation actions', (WidgetTester tester) async {
      final appState = _adminSeedState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: AdminScreen(),
          ),
        ),
      );

      // Tap on Flags tab
      final flagsTab = find.text('Flags');
      await tester.tap(flagsTab);
      await tester.pumpAndSettle();

      // Verify reported item from seed data
      expect(find.textContaining('Reason: Spam / Commercial solicitation'), findsOneWidget);
      expect(find.textContaining('Promotional essay writing service'), findsOneWidget);
      expect(find.byKey(const Key('remove_report_rep_1')), findsOneWidget);
      expect(find.byKey(const Key('dismiss_report_rep_1')), findsOneWidget);
    });

    testWidgets('Users tab displays Admin, Tutor, and Student roles without Moderator', (WidgetTester tester) async {
      final appState = _adminSeedState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: AdminScreen(),
          ),
        ),
      );

      await tester.tap(find.text('Users'));
      await tester.pumpAndSettle();

      expect(find.text('Alex Rivera'), findsOneWidget);
      expect(find.text('Admin'), findsWidgets);
      expect(find.text('Tutor'), findsWidgets);
      expect(find.text('Moderator'), findsNothing);
    });

    testWidgets('Finance tab updates platform fee and approves pending withdrawal', (WidgetTester tester) async {
      final appState = _adminSeedState();
      appState.currentUser = appState.currentUser!.copyWith(
        isTutor: true,
        isVerified: true,
        withdrawableBalance: 250.0,
      );
      final requested = appState.requestTutorWithdrawal(100.0, account: 'GCash');
      expect(requested, isTrue);
      expect(appState.pendingWithdrawals.length, 1);
      final txId = appState.pendingWithdrawals.first.id;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: AdminScreen(),
          ),
        ),
      );

      await tester.tap(find.text('Finance'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('admin_collected_fees_text')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('admin_fee_input')), '12');
      await tester.tap(find.byKey(const Key('admin_save_fee_button')));
      await tester.pump();
      expect(appState.platformFeePercent, 12.0);

      await tester.ensureVisible(find.byKey(Key('approve_withdrawal_$txId')));
      await tester.tap(find.byKey(Key('approve_withdrawal_$txId')));
      await tester.pumpAndSettle();
      expect(appState.pendingWithdrawals, isEmpty);
    });

    testWidgets('Dedicated Admin interface has sign out, refresh, and theme toggle', (WidgetTester tester) async {
      final appState = _adminSeedState();
      String? lastRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: AdminScreen(
              onNavigate: (r) => lastRoute = r,
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('admin_refresh_button')), findsOneWidget);
      expect(find.byKey(const Key('admin_theme_button')), findsOneWidget);
      expect(find.byKey(const Key('admin_sign_out_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('admin_theme_button')));
      await tester.pump();
      expect(appState.isDarkMode, isTrue);

      await tester.tap(find.byKey(const Key('admin_sign_out_button')));
      await tester.pump();
      expect(appState.currentUser, isNull);
      expect(lastRoute, '/login');
    });

    testWidgets('Admin can open Review Reported Content dialog from Flags tab', (WidgetTester tester) async {
      final appState = _adminSeedState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: AdminScreen(),
          ),
        ),
      );

      await tester.tap(find.text('Flags'));
      await tester.pumpAndSettle();

      final reviewBtn = find.byKey(const Key('review_report_rep_1'));
      expect(reviewBtn, findsOneWidget);
      await tester.tap(reviewBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('report_review_dialog_rep_1')), findsOneWidget);
      expect(find.textContaining('Review Reported'), findsOneWidget);
      expect(find.textContaining('Promotional essay writing service'), findsWidgets);
    });
  });
}
