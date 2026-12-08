import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/core/theme/app_colors.dart';
import 'package:aqentra/features/onboarding/onboarding_screen.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Module 2 — Onboarding Tests', () {
    testWidgets('3 pages exist in PageView and headlines render', (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: OnboardingScreen(),
          ),
        ),
      );

      // Verify PageView exists
      final pageViewFinder = find.byType(PageView);
      expect(pageViewFinder, findsOneWidget);

      // Slide 1 headline
      expect(find.text('Ask anything, learn faster'), findsOneWidget);

      // Swipe to Slide 2
      await tester.drag(pageViewFinder, const Offset(-450, 0));
      await tester.pumpAndSettle();
      expect(find.text('Get tutored by real peers'), findsOneWidget);

      // Swipe to Slide 3
      await tester.drag(pageViewFinder, const Offset(-450, 0));
      await tester.pumpAndSettle();
      expect(find.text('Build your campus rep'), findsOneWidget);
    });

    testWidgets('Skip navigates to /login and marks hasSeenOnboarding', (WidgetTester tester) async {
      final appState = AppState();
      appState.hasSeenOnboarding = false;
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: OnboardingScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      // Find and tap Skip
      final skipFinder = find.text('Skip');
      expect(skipFinder, findsWidgets);
      await tester.tap(skipFinder.first);
      await tester.pumpAndSettle();

      expect(navigatedRoute, equals('/login'));
      expect(appState.hasSeenOnboarding, isTrue);
    });

    testWidgets('Get Started on last page navigates to /register and marks hasSeenOnboarding', (WidgetTester tester) async {
      final appState = AppState();
      appState.hasSeenOnboarding = false;
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: OnboardingScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      // Swipe to page 2 (slide 3)
      final pageViewFinder = find.byType(PageView);
      await tester.drag(pageViewFinder, const Offset(-500, 0));
      await tester.pumpAndSettle();
      await tester.drag(pageViewFinder, const Offset(-500, 0));
      await tester.pumpAndSettle();

      // Find and tap "Get Started →"
      final getStartedFinder = find.text('Get Started →');
      expect(getStartedFinder, findsOneWidget);

      await tester.tap(getStartedFinder);
      await tester.pumpAndSettle();

      expect(navigatedRoute, equals('/register'));
      expect(appState.hasSeenOnboarding, isTrue);
    });

    testWidgets('Dot indicator updates on swipe', (WidgetTester tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: OnboardingScreen(),
          ),
        ),
      );

      // On initial page (0), first dot has width 24 and blurple color
      final containers = tester.widgetList<AnimatedContainer>(find.byType(AnimatedContainer)).toList();
      final dotContainers = containers.where((c) {
        final d = c.decoration as BoxDecoration?;
        return d != null && (c.constraints?.maxHeight == 8 || (c.margin != null && c.margin == const EdgeInsets.symmetric(horizontal: 4)));
      }).toList();

      expect(dotContainers.length, equals(3));
      final firstDotDeco = dotContainers[0].decoration as BoxDecoration;
      expect(firstDotDeco.color, equals(AppColors.blurple));

      // Swipe to next page
      await tester.drag(find.byType(PageView), const Offset(-500, 0));
      await tester.pumpAndSettle();

      final updatedContainers = tester.widgetList<AnimatedContainer>(find.byType(AnimatedContainer)).toList();
      final updatedDots = updatedContainers.where((c) {
        final d = c.decoration as BoxDecoration?;
        return d != null && (c.constraints?.maxHeight == 8 || (c.margin != null && c.margin == const EdgeInsets.symmetric(horizontal: 4)));
      }).toList();

      final secondDotDeco = updatedDots[1].decoration as BoxDecoration;
      expect(secondDotDeco.color, equals(AppColors.blurple));
    });
  });
}
