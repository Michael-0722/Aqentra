import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/core/theme/app_colors.dart';
import 'package:aqentra/core/theme/app_theme.dart';
import 'package:aqentra/core/widgets/aqentra_button.dart';
import 'package:aqentra/features/auth/register_screen.dart';
import 'package:aqentra/state/app_state.dart';

void _setPhoneViewport(WidgetTester tester, {Size size = const Size(360, 820)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('Module 4 — Register Tests', () {
    testWidgets('All 4 input fields and redesigned CTAs render correctly',
        (WidgetTester tester) async {
      _setPhoneViewport(tester);
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const RegisterScreen(),
          ),
        ),
      );

      expect(find.text('First Name'), findsOneWidget);
      expect(find.text('Last Name'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Campus Email'), findsNothing);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Confirm Password'), findsOneWidget);
      expect(find.widgetWithText(AqentraButton, 'Create Account →'), findsOneWidget);
      expect(find.text('Sign in →'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Empty submit shows all field errors', (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const RegisterScreen(),
          ),
        ),
      );

      final createBtn = find.widgetWithText(AqentraButton, 'Create Account →');
      await tester.ensureVisible(createBtn);
      await tester.pumpAndSettle();

      await tester.tap(createBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please enter your first name'), findsOneWidget);
      expect(find.text('Please enter your last name'), findsOneWidget);
      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter a password'), findsOneWidget);
      expect(find.text('Please confirm your password'), findsOneWidget);
    });

    testWidgets('Password mismatch shows confirm error and live Matches badge tracks equality',
        (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const RegisterScreen(),
          ),
        ),
      );

      final firstNameField = find.descendant(
        of: find.byKey(const Key('register_first_name_field')),
        matching: find.byType(TextFormField),
      );
      final lastNameField = find.descendant(
        of: find.byKey(const Key('register_last_name_field')),
        matching: find.byType(TextFormField),
      );
      final emailField = find.descendant(
        of: find.byKey(const Key('register_email_field')),
        matching: find.byType(TextFormField),
      );
      final passwordField = find.descendant(
        of: find.byKey(const Key('register_password_field')),
        matching: find.byType(TextFormField),
      );
      final confirmField = find.descendant(
        of: find.byKey(const Key('register_confirm_password_field')),
        matching: find.byType(TextFormField),
      );

      await tester.enterText(firstNameField, 'Alex');
      await tester.enterText(lastNameField, 'Rivera');
      await tester.enterText(emailField, 'a.rivera.551204@umindanao.edu.ph');
      await tester.enterText(passwordField, 'Pass1234');
      await tester.enterText(confirmField, 'Pass9999');
      await tester.pumpAndSettle();

      // Badge is not shown while mismatched
      expect(find.byKey(const Key('confirm_password_match_badge')), findsNothing);

      final createBtn = find.widgetWithText(AqentraButton, 'Create Account →');
      await tester.ensureVisible(createBtn);
      await tester.pumpAndSettle();

      await tester.tap(createBtn);
      await tester.pumpAndSettle();
      expect(find.text('Passwords do not match'), findsOneWidget);

      // Entering matching confirm password immediately reveals live ✓ Matches badge
      await tester.enterText(confirmField, 'Pass1234');
      await tester.pumpAndSettle();

      final badgeFinder = find.byKey(const Key('confirm_password_match_badge'));
      expect(badgeFinder, findsOneWidget);
      expect(find.text('✓ Matches'), findsOneWidget);
      expect(find.text('Passwords do not match'), findsNothing);
    });

    testWidgets('Unchecked Honor Code blocks registration with explicit error',
        (WidgetTester tester) async {
      final appState = AppState();
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: RegisterScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('register_first_name_field')),
          matching: find.byType(TextFormField),
        ),
        'Alex',
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('register_last_name_field')),
          matching: find.byType(TextFormField),
        ),
        'Rivera',
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('register_email_field')),
          matching: find.byType(TextFormField),
        ),
        'a.rivera.551204@umindanao.edu.ph',
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('register_password_field')),
          matching: find.byType(TextFormField),
        ),
        'CampusPass123!',
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('register_confirm_password_field')),
          matching: find.byType(TextFormField),
        ),
        'CampusPass123!',
      );

      // Uncheck the Honor Code checkbox
      final checkbox = find.byKey(const Key('honor_code_checkbox'));
      await tester.ensureVisible(checkbox);
      await tester.pumpAndSettle();
      await tester.tap(checkbox);
      await tester.pumpAndSettle();

      final createBtn = find.widgetWithText(AqentraButton, 'Create Account →');
      await tester.ensureVisible(createBtn);
      await tester.pumpAndSettle();
      await tester.tap(createBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please agree to the UM Student Honor Code'), findsOneWidget);
      expect(navigatedRoute, isNull);
    });

    testWidgets('3-segment strength bar color and label change with input',
        (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const RegisterScreen(),
          ),
        ),
      );

      final passwordField = find.descendant(
        of: find.byKey(const Key('register_password_field')),
        matching: find.byType(TextFormField),
      );

      // 1. Weak password (short, no number)
      await tester.enterText(passwordField, 'abc');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('passwordStrengthLabel')), findsOneWidget);
      expect(find.text('Weak'), findsOneWidget);
      Container strengthBar =
          tester.widget<Container>(find.byKey(const Key('passwordStrengthBar')));
      expect(strengthBar.color, equals(AppColors.coral));

      // 2. Medium password (8+ chars with number)
      await tester.enterText(passwordField, 'campuspass123');
      await tester.pumpAndSettle();

      expect(find.text('Medium'), findsOneWidget);
      strengthBar =
          tester.widget<Container>(find.byKey(const Key('passwordStrengthBar')));
      expect(strengthBar.color, equals(AppColors.amber));

      // 3. Strong password (12+ chars with number and special symbol)
      await tester.enterText(passwordField, 'CampusPass123!@#');
      await tester.pumpAndSettle();

      expect(find.text('Strong'), findsOneWidget);
      strengthBar =
          tester.widget<Container>(find.byKey(const Key('passwordStrengthBar')));
      expect(strengthBar.color, equals(AppColors.emerald));
    });

    testWidgets('Sign in link navigates to /login', (WidgetTester tester) async {
      final appState = AppState();
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: RegisterScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      final signInFinder = find.byKey(const Key('register_sign_in_link'));
      await tester.ensureVisible(signInFinder);
      await tester.pumpAndSettle();

      await tester.tap(signInFinder);
      await tester.pumpAndSettle();

      expect(navigatedRoute, equals('/login'));
    });

    testWidgets(
        'Non-@umindanao.edu.ph emails fail registration and @umindanao.edu.ph sets pendingVerificationEmail and navigates to /confirm-email',
        (WidgetTester tester) async {
      final appState = AppState();
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: RegisterScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      final firstNameField = find.descendant(
        of: find.byKey(const Key('register_first_name_field')),
        matching: find.byType(TextFormField),
      );
      final lastNameField = find.descendant(
        of: find.byKey(const Key('register_last_name_field')),
        matching: find.byType(TextFormField),
      );
      final emailField = find.descendant(
        of: find.byKey(const Key('register_email_field')),
        matching: find.byType(TextFormField),
      );
      final passwordField = find.descendant(
        of: find.byKey(const Key('register_password_field')),
        matching: find.byType(TextFormField),
      );
      final confirmField = find.descendant(
        of: find.byKey(const Key('register_confirm_password_field')),
        matching: find.byType(TextFormField),
      );

      await tester.enterText(firstNameField, 'Alex');
      await tester.enterText(lastNameField, 'Rivera');
      await tester.enterText(passwordField, 'CampusPass123!');
      await tester.enterText(confirmField, 'CampusPass123!');

      final createBtn = find.widgetWithText(AqentraButton, 'Create Account →');

      // 1. Generic Gmail fails UM email check
      await tester.enterText(emailField, 'alex@gmail.com');
      await tester.ensureVisible(createBtn);
      await tester.pumpAndSettle();
      await tester.tap(createBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please use your UM email (@umindanao.edu.ph)'), findsOneWidget);
      expect(navigatedRoute, isNull);
      expect(appState.currentUser, isNull);
      expect(appState.pendingVerificationEmail, isNull);

      // 2. Legacy @campus.edu fails UM email check
      await tester.enterText(emailField, 'alex@campus.edu');
      await tester.ensureVisible(createBtn);
      await tester.pumpAndSettle();
      await tester.tap(createBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please use your UM email (@umindanao.edu.ph)'), findsOneWidget);
      expect(navigatedRoute, isNull);
      expect(appState.currentUser, isNull);

      // 3. Valid @umindanao.edu.ph succeeds
      await tester.enterText(emailField, 'm.chan.555842@umindanao.edu.ph');
      await tester.ensureVisible(createBtn);
      await tester.pumpAndSettle();
      await tester.tap(createBtn);
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Please use your UM email (@umindanao.edu.ph)'), findsNothing);
      expect(navigatedRoute, equals('/confirm-email'));
      expect(appState.pendingVerificationEmail, equals('m.chan.555842@umindanao.edu.ph'));
      expect(appState.currentUser?.email, equals('m.chan.555842@umindanao.edu.ph'));
      expect(appState.currentUser?.displayName, equals('Alex Rivera'));
    });

    testWidgets('Obsidian Dark Mode renders cleanly on 360px viewport without overflow',
        (WidgetTester tester) async {
      _setPhoneViewport(tester, size: const Size(360, 740));
      final appState = AppState()..setDarkMode(true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const RegisterScreen(),
          ),
        ),
      );

      // Trigger strength meter + match badge on narrow 360px screen as well
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('register_password_field')),
          matching: find.byType(TextFormField),
        ),
        'CampusPass123!@#',
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('register_confirm_password_field')),
          matching: find.byType(TextFormField),
        ),
        'CampusPass123!@#',
      );
      await tester.pumpAndSettle();

      expect(find.text('Join Campus'), findsOneWidget);
      expect(find.text('Strong'), findsOneWidget);
      expect(find.byKey(const Key('confirm_password_match_badge')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
