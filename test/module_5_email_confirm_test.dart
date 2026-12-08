import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/core/theme/app_theme.dart';
import 'package:aqentra/features/auth/email_confirm_screen.dart';
import 'package:aqentra/models/person_model.dart';
import 'package:aqentra/state/app_state.dart';

void _setPhoneViewport(WidgetTester tester, {Size size = const Size(360, 800)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('Module 5 — Email Confirm (Confirmation Link) Tests', () {
    testWidgets('Displays header, 3-step guide, and email from pendingVerificationEmail',
        (WidgetTester tester) async {
      final appState = AppState()
        ..pendingVerificationEmail = 'pending.student@umindanao.edu.ph';

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const EmailConfirmScreen(),
          ),
        ),
      );

      expect(find.text('Check your UM inbox'), findsOneWidget);
      expect(find.text('We sent a confirmation link to:'), findsOneWidget);
      expect(find.text('pending.student@umindanao.edu.ph'), findsOneWidget);
      expect(find.text('How to finish verification'), findsOneWidget);
      expect(find.byKey(const Key('confirm_via_link_button')), findsOneWidget);
      expect(find.byKey(const Key('otp_box_0')), findsNothing);
    });

    testWidgets('Email address displays correctly from currentUser.email fallback',
        (WidgetTester tester) async {
      final appState = AppState()
        ..currentUser = const Person(
          id: 'u_test',
          displayName: 'Test User',
          email: 'student.verified@umindanao.edu.ph',
        );

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const EmailConfirmScreen(),
          ),
        ),
      );

      expect(find.text('student.verified@umindanao.edu.ph'), findsOneWidget);
    });

    testWidgets('Email address displays correctly from explicit email parameter',
        (WidgetTester tester) async {
      final appState = AppState()
        ..pendingVerificationEmail = 'pending.other@umindanao.edu.ph'
        ..currentUser = const Person(
          id: 'u_test',
          displayName: 'Test User',
          email: 'user.other@umindanao.edu.ph',
        );

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const EmailConfirmScreen(
              email: 'explicit.param@umindanao.edu.ph',
            ),
          ),
        ),
      );

      expect(find.text('explicit.param@umindanao.edu.ph'), findsOneWidget);
    });

    testWidgets('Tapping I\'ve Confirmed My Email navigates to /setup in offline mode',
        (WidgetTester tester) async {
      final appState = AppState()
        ..pendingVerificationEmail = 'student@umindanao.edu.ph';
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: EmailConfirmScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      final cta = find.byKey(const Key('confirm_via_link_button'));
      await tester.ensureVisible(cta);
      await tester.pumpAndSettle();
      await tester.tap(cta);
      await tester.pumpAndSettle();

      expect(navigatedRoute, equals('/setup'));
    });

    testWidgets('Resend link button triggers 60s -> 59s countdown after async resend completes',
        (WidgetTester tester) async {
      final appState = AppState()
        ..pendingVerificationEmail = 'student@umindanao.edu.ph';

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const EmailConfirmScreen(),
          ),
        ),
      );

      final resendFinder = find.byKey(const Key('resend_code_button'));
      expect(find.descendant(of: resendFinder, matching: find.text('Resend link')), findsOneWidget);

      await tester.ensureVisible(resendFinder);
      await tester.pumpAndSettle();
      await tester.tap(resendFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Resend link (60s)'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Resend link (59s)'), findsOneWidget);
    });

    testWidgets('Obsidian Dark Mode renders cleanly on 360px narrow phone without overflow',
        (WidgetTester tester) async {
      _setPhoneViewport(tester, size: const Size(360, 720));
      final appState = AppState()
        ..setDarkMode(true)
        ..pendingVerificationEmail = 'student@umindanao.edu.ph';

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const EmailConfirmScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Check your UM inbox'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
