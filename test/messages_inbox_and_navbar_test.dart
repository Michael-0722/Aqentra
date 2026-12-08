import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/core/widgets/aqentra_bottom_nav.dart';
import 'package:aqentra/features/chat/messages_inbox_screen.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('5-Item Center-Ask Navbar Tests', () {
    testWidgets('renders symmetric 4-module tabs plus centered Ask CTA (Home, Feed, Ask, Tutors, Chats)', (tester) async {
      int tappedIndex = -1;
      bool askTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: AqentraBottomNav(
              currentIndex: 0,
              unreadChats: 3,
              onTap: (idx) => tappedIndex = idx,
              onAskTap: () => askTapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Feed'), findsOneWidget);
      expect(find.text('Ask'), findsOneWidget);
      expect(find.text('Tutors'), findsOneWidget);
      expect(find.text('Chats'), findsOneWidget);
      expect(find.text('Materials'), findsNothing);
      expect(find.text('3'), findsOneWidget); // unread chats badge

      // Verify Ask is positioned centered horizontally between Feed and Tutors
      final feedX = tester.getCenter(find.byKey(const Key('nav_item_Feed'))).dx;
      final askX = tester.getCenter(find.byKey(const Key('nav_item_Ask'))).dx;
      final tutorsX = tester.getCenter(find.byKey(const Key('nav_item_Tutors'))).dx;
      expect(askX, greaterThan(feedX));
      expect(askX, lessThan(tutorsX));

      // Tap Center Ask
      await tester.tap(find.byKey(const Key('nav_item_Ask')));
      await tester.pump();
      expect(askTapped, isTrue);

      // Tap Feed
      await tester.tap(find.text('Feed'));
      await tester.pump();
      expect(tappedIndex, 1);

      // Tap Tutors
      await tester.tap(find.text('Tutors'));
      await tester.pump();
      expect(tappedIndex, 2);

      // Tap Chats
      await tester.tap(find.text('Chats'));
      await tester.pump();
      expect(tappedIndex, 3);
    });
  });

  group('MessagesInboxScreen Tests', () {
    testWidgets('renders search, filters, and active tutoring conversations', (tester) async {
      final appState = AppState(loadInitialSeed: true);
      String? navigatedRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: MessagesInboxScreen(
              onNavigate: (route) => navigatedRoute = route,
            ),
          ),
        ),
      );

      // Check header and tabs
      expect(find.text('Chats & Sessions'), findsWidgets);
      expect(find.byKey(const Key('chat_filter_All')), findsOneWidget);
      expect(find.byKey(const Key('chat_filter_Active')), findsOneWidget);
      expect(find.byKey(const Key('chat_filter_Completed')), findsOneWidget);

      // Check session with Sarah Chen exists
      expect(find.text('Sarah Chen'), findsOneWidget);
      expect(find.byKey(const Key('chat_card_session_1')), findsOneWidget);

      // Tap conversation to open chat
      await tester.tap(find.byKey(const Key('chat_card_session_1')));
      await tester.pumpAndSettle();
      expect(navigatedRoute, '/chat/session_1');
    });

    testWidgets('filters conversations by search query', (tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: MessagesInboxScreen(),
          ),
        ),
      );

      expect(find.text('Sarah Chen'), findsOneWidget);

      // Enter search query that matches Marcus Brody
      await tester.enterText(find.byType(TextField), 'Marcus');
      await tester.pumpAndSettle();

      expect(find.text('Marcus Brody'), findsOneWidget);
      expect(find.text('Sarah Chen'), findsNothing);

      // Enter search query with no matches
      await tester.enterText(find.byType(TextField), 'Nonexistent Peer');
      await tester.pumpAndSettle();

      expect(find.text('No conversations yet'), findsOneWidget);
      expect(find.byKey(const Key('inbox_explore_tutors_button')), findsOneWidget);
    });

    testWidgets('Completed session shows Rate button and updates to Rated badge after submission',
        (tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: MessagesInboxScreen(),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('chat_filter_Completed')));
      await tester.pumpAndSettle();

      final rateBtn = find.byKey(const Key('inbox_rate_btn_session_2'));
      expect(rateBtn, findsOneWidget);

      await tester.tap(rateBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('rate_minus_half_btn')));
      await tester.pump();
      expect(find.text('4.5 ★'), findsOneWidget);

      final submitBtn = find.byKey(const Key('rate_submit_btn'));
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(appState.sessions.firstWhere((s) => s.id == 'session_2').studentRating, 4.5);
      expect(find.byKey(const Key('inbox_rated_pill_session_2')), findsOneWidget);
      expect(find.text('Rated ★ 4.5'), findsOneWidget);
    });
  });
}
