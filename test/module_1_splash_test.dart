import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/core/theme/app_colors.dart';
import 'package:aqentra/core/widgets/aqentra_logo.dart';
import 'package:aqentra/features/splash/splash_screen.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Module 1 — Splash & Auth Gate Tests', () {
    testWidgets('SplashScreen renders AqentraLogo and campus tagline', (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: SplashScreen(
              totalDelay: const Duration(milliseconds: 50),
              animationDuration: const Duration(milliseconds: 20),
              onNavigate: (_) {},
            ),
          ),
        ),
      );

      // Verify AqentraLogo is rendered
      expect(find.byType(AqentraLogo), findsOneWidget);
      expect(find.text('Campus Peer Tutoring'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 60));
    });

    testWidgets('SplashScreen background color is AppColors.blurple', (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: SplashScreen(
              totalDelay: const Duration(milliseconds: 50),
              animationDuration: const Duration(milliseconds: 20),
              onNavigate: (_) {},
            ),
          ),
        ),
      );

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, equals(AppColors.blurple));

      await tester.pump(const Duration(milliseconds: 60));
    });

    testWidgets('SplashScreen navigates to /onboarding on first launch without session', (WidgetTester tester) async {
      final appState = AppState();
      appState.hasSeenOnboarding = false;
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: SplashScreen(
              totalDelay: const Duration(milliseconds: 50),
              animationDuration: const Duration(milliseconds: 20),
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 60));
      expect(navigatedRoute, equals('/onboarding'));
    });

    testWidgets('SplashScreen navigates to /login when seen onboarding but no session', (WidgetTester tester) async {
      final appState = AppState();
      appState.hasSeenOnboarding = true;
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: SplashScreen(
              totalDelay: const Duration(milliseconds: 50),
              animationDuration: const Duration(milliseconds: 20),
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 60));
      expect(navigatedRoute, equals('/login'));
    });

    testWidgets('SplashScreen navigates to /home when session exists and setup completed', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: SplashScreen(
              totalDelay: const Duration(milliseconds: 50),
              animationDuration: const Duration(milliseconds: 20),
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 60));
      expect(navigatedRoute, equals('/home'));
    });
  });
}
