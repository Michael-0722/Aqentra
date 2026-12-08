import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/core/theme/app_theme.dart';
import 'package:aqentra/core/widgets/aqentra_button.dart';
import 'package:aqentra/features/auth/login_screen.dart';
import 'package:aqentra/features/auth/widgets/gmail_icon.dart';
import 'package:aqentra/state/app_state.dart';

void _setPhoneViewport(WidgetTester tester, {Size size = const Size(360, 800)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('Module 3 — Login Tests', () {
    testWidgets('Redesigned login screen layout, labels, hierarchy, and buttons render correctly',
        (WidgetTester tester) async {
      _setPhoneViewport(tester);
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const LoginScreen(),
          ),
        ),
      );

      // No back button and no UM Campus badge
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsNothing);
      expect(find.textContaining('UM Campus'), findsNothing);

      // Field labels & CTAs
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Campus Email'), findsNothing);
      expect(find.text('Password'), findsOneWidget);

      final signInButton = find.widgetWithText(AqentraButton, 'Sign in →');
      final forgotButton = find.byKey(const Key('forgot_password_button'));
      final googleButton = find.byKey(const Key('google_signin_button'));
      final createAccountLink = find.byKey(const Key('login_create_account_link'));

      expect(signInButton, findsOneWidget);
      expect(forgotButton, findsOneWidget);
      expect(find.descendant(of: forgotButton, matching: find.text('Forgot password?')), findsOneWidget);
      expect(googleButton, findsOneWidget);
      expect(find.descendant(of: googleButton, matching: find.byType(GmailIcon)), findsOneWidget);
      expect(find.descendant(of: googleButton, matching: find.text('Continue with Google')), findsOneWidget);
      expect(createAccountLink, findsOneWidget);
      expect(find.descendant(of: createAccountLink, matching: find.text('Create account')), findsOneWidget);

      // Forgot password appears directly BELOW Sign in button
      expect(
        tester.getTopLeft(forgotButton).dy,
        greaterThan(tester.getBottomLeft(signInButton).dy),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Empty submit shows validation errors', (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const LoginScreen(),
          ),
        ),
      );

      await tester.tap(find.widgetWithText(AqentraButton, 'Sign in →'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
    });

    testWidgets('Invalid format and non-UM email show domain-specific errors',
        (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const LoginScreen(),
          ),
        ),
      );

      final emailField = find.descendant(
        of: find.byKey(const Key('login_email_field')),
        matching: find.byType(TextFormField),
      );
      final passwordField = find.descendant(
        of: find.byKey(const Key('login_password_field')),
        matching: find.byType(TextFormField),
      );

      // Invalid email format
      await tester.enterText(emailField, 'invalidemail');
      await tester.enterText(passwordField, 'password123');
      await tester.tap(find.widgetWithText(AqentraButton, 'Sign in →'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter a valid email address'), findsOneWidget);

      // Non-UM domain
      await tester.enterText(emailField, 'user@gmail.com');
      await tester.tap(find.widgetWithText(AqentraButton, 'Sign in →'));
      await tester.pumpAndSettle();

      expect(find.text('Please use your UM email (@umindanao.edu.ph)'), findsOneWidget);
    });

    testWidgets('Forgot password sheet validates email, keeps open on error, and sends reset link',
        (WidgetTester tester) async {
      _setPhoneViewport(tester);
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const LoginScreen(),
          ),
        ),
      );

      // Open Forgot Password sheet
      await tester.tap(find.byKey(const Key('forgot_password_button')));
      await tester.pumpAndSettle();

      expect(find.text('Reset Password'), findsOneWidget);
      final sheetEmailField = find.descendant(
        of: find.byKey(const Key('forgot_email_field')),
        matching: find.byType(TextFormField),
      );
      final sendResetBtn = find.byKey(const Key('send_reset_link_button'));

      // Submit empty email
      await tester.tap(sendResetBtn);
      await tester.pumpAndSettle();
      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Reset Password'), findsOneWidget);

      // Submit non-UM email -> shows domain error without closing sheet
      await tester.enterText(sheetEmailField, 'user@gmail.com');
      await tester.tap(sendResetBtn);
      await tester.pumpAndSettle();
      expect(find.text('Please use your UM email (@umindanao.edu.ph)'), findsOneWidget);
      expect(find.text('Reset Password'), findsOneWidget);

      // Submit valid UM email -> closes sheet and shows confirmation SnackBar
      await tester.enterText(sheetEmailField, 'a.rivera.551204@umindanao.edu.ph');
      await tester.tap(sendResetBtn);
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Reset Password'), findsNothing);
      expect(
        find.text('Password reset link sent to a.rivera.551204@umindanao.edu.ph'),
        findsOneWidget,
      );
    });

    testWidgets('Password visibility toggle toggles obscureText', (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const LoginScreen(),
          ),
        ),
      );

      final passwordFieldFinder = find.descendant(
        of: find.byKey(const Key('login_password_field')),
        matching: find.byType(TextFormField),
      );

      EditableText editable = tester.widget<EditableText>(
        find.descendant(of: passwordFieldFinder, matching: find.byType(EditableText)),
      );
      expect(editable.obscureText, isTrue);

      final iconButtonFinder = find.descendant(
        of: passwordFieldFinder,
        matching: find.byType(IconButton),
      );
      await tester.tap(iconButtonFinder);
      await tester.pumpAndSettle();

      editable = tester.widget<EditableText>(
        find.descendant(of: passwordFieldFinder, matching: find.byType(EditableText)),
      );
      expect(editable.obscureText, isFalse);
    });

    testWidgets('Valid submit executes sign-in flow and navigates to /home',
        (WidgetTester tester) async {
      final appState = AppState();
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: LoginScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('login_email_field')),
          matching: find.byType(TextFormField),
        ),
        'a.rivera.551204@umindanao.edu.ph',
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('login_password_field')),
          matching: find.byType(TextFormField),
        ),
        'password123',
      );

      await tester.tap(find.widgetWithText(AqentraButton, 'Sign in →'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(navigatedRoute, equals('/home'));
      expect(appState.currentUserId, isNotNull);
    });

    testWidgets('Google Sign-In button executes offline sign-in and navigates to /home',
        (WidgetTester tester) async {
      _setPhoneViewport(tester);
      final appState = AppState();
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: LoginScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      final googleBtn = find.byKey(const Key('google_signin_button'));
      await tester.ensureVisible(googleBtn);
      await tester.pumpAndSettle();

      await tester.tap(googleBtn);
      await tester.pump();
      await tester.pumpAndSettle();

      expect(navigatedRoute, equals('/home'));
      expect(appState.currentUserId, isNotNull);
    });

    testWidgets('Create account link navigates to /register', (WidgetTester tester) async {
      final appState = AppState();
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: LoginScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      final createAccountFinder = find.byKey(const Key('login_create_account_link'));
      await tester.ensureVisible(createAccountFinder);
      await tester.pumpAndSettle();

      await tester.tap(createAccountFinder);
      await tester.pumpAndSettle();

      expect(navigatedRoute, equals('/register'));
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
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.widgetWithText(AqentraButton, 'Sign in →'), findsOneWidget);
      expect(find.byKey(const Key('google_signin_button')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
