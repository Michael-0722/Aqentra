import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/features/feed/feed_screen.dart';
import 'package:aqentra/features/feed/widgets/question_card.dart';
import 'package:aqentra/core/widgets/aqentra_bottom_nav.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Module 7 — Community Feed Tests', () {
    testWidgets('At least 1 QuestionCard renders from seed data', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: FeedScreen(),
          ),
        ),
      );

      expect(find.byType(QuestionCard), findsWidgets);
      expect(find.textContaining('Dijkstra'), findsOneWidget);
    });

    testWidgets('Subject filter chip filters visible cards', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: FeedScreen(),
          ),
        ),
      );

      // Initially Computer Science question is visible at the top
      expect(find.textContaining('Dijkstra'), findsOneWidget);

      // Tap on #Mathematics filter pill at the top
      final mathFilterFinder = find.text('#Mathematics').first;
      await tester.ensureVisible(mathFilterFinder);
      await tester.pumpAndSettle();
      await tester.tap(mathFilterFinder);
      await tester.pumpAndSettle();

      // Math question is now visible at top, Dijkstra is filtered out
      expect(find.textContaining('Taylor'), findsOneWidget);
      expect(find.textContaining('Dijkstra'), findsNothing);

      // Tap 'All' to restore
      final allFilterFinder = find.text('All').first;
      await tester.ensureVisible(allFilterFinder);
      await tester.pumpAndSettle();
      await tester.tap(allFilterFinder);
      await tester.pumpAndSettle();

      expect(find.textContaining('Dijkstra'), findsOneWidget);
    });

    testWidgets('Pull-to-refresh triggers reload', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: FeedScreen(),
          ),
        ),
      );

      // Trigger pull to refresh
      await tester.fling(find.byType(CustomScrollView), const Offset(0, 300), 1000);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(find.byType(QuestionCard), findsWidgets);
    });

    testWidgets('Center nav Ask button navigates to /ask without duplicate FAB', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: FeedScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      expect(find.byType(FloatingActionButton), findsNothing);
      final centerAskFinder = find.byKey(const Key('nav_item_Ask'));
      expect(centerAskFinder, findsOneWidget);

      await tester.tap(centerAskFinder);
      await tester.pumpAndSettle();

      expect(navigatedRoute, equals('/ask'));
    });

    testWidgets('Level filters contain 1st Year to 4th Year and do not contain High School', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: FeedScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1st Year'), findsWidgets);
      expect(find.text('2nd Year'), findsWidgets);
      expect(find.text('3rd Year'), findsWidgets);
      expect(find.text('4th Year'), findsWidgets);
      expect(find.text('High School'), findsNothing);
      expect(find.text('College'), findsNothing);
    });

    testWidgets('Bottom nav has core tabs with centered Ask CTA and no Materials tab', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: FeedScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      final bottomNav = find.byType(AqentraBottomNav);
      expect(bottomNav, findsOneWidget);
      expect(find.descendant(of: bottomNav, matching: find.text('Feed')), findsOneWidget);
      expect(find.descendant(of: bottomNav, matching: find.text('Ask')), findsOneWidget);
      expect(find.descendant(of: bottomNav, matching: find.text('Tutors')), findsOneWidget);
      expect(find.descendant(of: bottomNav, matching: find.text('Chats')), findsOneWidget);
      expect(find.descendant(of: bottomNav, matching: find.text('Materials')), findsNothing);

      // Tapping center Ask navigates to /ask
      await tester.tap(find.byKey(const Key('nav_item_Ask')));
      await tester.pumpAndSettle();
      expect(navigatedRoute, equals('/ask'));

      // Tapping Tutors navigates to /tutoring
      await tester.tap(find.descendant(of: bottomNav, matching: find.text('Tutors')));
      await tester.pumpAndSettle();
      expect(navigatedRoute, equals('/tutoring'));

      // Tapping Chats navigates to /messages
      await tester.tap(find.descendant(of: bottomNav, matching: find.text('Chats')));
      await tester.pumpAndSettle();
      expect(navigatedRoute, equals('/messages'));
    });

    testWidgets('Empty state renders actionable tactile button when filtered', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: FeedScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      // Search for non-existent query
      await tester.enterText(find.byType(TextField), 'xyznonexistentquestion123');
      await tester.pumpAndSettle();

      // Verify empty state is displayed with CTA button
      expect(find.text('No questions found'), findsOneWidget);
      final ctaFinder = find.text('Ask the First Question (+15 XP)');
      expect(ctaFinder, findsOneWidget);

      // Tap CTA button
      await tester.tap(ctaFinder);
      await tester.pumpAndSettle();

      expect(navigatedRoute, equals('/ask'));
    });

    testWidgets('QuestionCard adapts to dark mode theme', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: const FeedScreen(),
          ),
        ),
      );

      final cardFinder = find.byType(Card).first;
      expect(cardFinder, findsOneWidget);
      final cardWidget = tester.widget<Card>(cardFinder);
      expect(cardWidget.color, equals(const Color(0xFF1E293B))); // AppColors.darkCardBg
    });

    testWidgets('Reporting a question from feed adds report to appState', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      final initialReportsCount = appState.reports.length;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: FeedScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the first question's 3-dots menu button
      final menuButton = find.byType(PopupMenuButton<String>).first;
      expect(menuButton, findsOneWidget);

      await tester.tap(menuButton);
      await tester.pumpAndSettle();

      // Tap 'Report' option in popup menu
      final reportOption = find.text('Report');
      expect(reportOption, findsOneWidget);
      await tester.tap(reportOption);
      await tester.pumpAndSettle();

      // Verify ReportModal dialog is visible
      expect(find.text('Report Content'), findsOneWidget);
      expect(find.text('Why are you reporting this?'), findsOneWidget);

      // Select 'Academic dishonesty or cheating'
      final reasonOption = find.byKey(const Key('report_reason_Academic'));
      expect(reasonOption, findsOneWidget);
      await tester.tap(reasonOption);
      await tester.pumpAndSettle();

      // Tap 'Submit Report'
      final submitBtn = find.byKey(const Key('submit_report_button'));
      expect(submitBtn, findsOneWidget);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Verify report was added to state
      expect(appState.reports.length, equals(initialReportsCount + 1));
      expect(appState.reports.first.reason, contains('Academic dishonesty'));
      expect(appState.reports.first.status, equals('pending'));
      expect(find.textContaining('Report submitted'), findsOneWidget);
    });
  });
}
