import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/core/theme/app_theme.dart';
import 'package:aqentra/core/widgets/aqentra_bottom_nav.dart';
import 'package:aqentra/features/feed/widgets/question_card.dart';
import 'package:aqentra/features/home/home_screen.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Redesigned HomeScreen Tests', () {
    testWidgets('renders editorial greeting, streak pill, split bento, session, tutors, and question', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final appState = AppState(loadInitialSeed: true);
      final navigatedRoutes = <String>[];

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: HomeScreen(
              onNavigate: navigatedRoutes.add,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Editorial greeting & streak pill
      expect(find.textContaining('Alex'), findsWidgets);
      expect(find.byKey(const Key('home_streak_pill')), findsOneWidget);
      expect(find.text('5d'), findsOneWidget);

      // Quick Ask bar removed from Home body; centered Ask lives in bottom nav
      expect(find.byKey(const Key('home_quick_ask')), findsNothing);
      await tester.tap(find.byKey(const Key('nav_item_Ask')));
      await tester.pump();
      expect(navigatedRoutes, contains('/ask'));

      // Option D bento: Unanswered Q&A & My Week
      expect(find.byKey(const Key('home_unanswered_qa_card')), findsOneWidget);
      expect(find.byKey(const Key('home_my_week_card')), findsOneWidget);
      expect(find.text('Unanswered Q&A'), findsOneWidget);
      expect(find.text('+30 XP per answer'), findsOneWidget);
      expect(find.text('My Week'), findsOneWidget);

      await tester.tap(find.byKey(const Key('home_unanswered_qa_card')));
      await tester.pump();
      expect(navigatedRoutes, contains('/feed'));

      await tester.tap(find.byKey(const Key('home_my_week_card')));
      await tester.pump();
      expect(navigatedRoutes, contains('/messages'));

      // Up next session & Peer tutors carousel
      expect(find.text('Up next'), findsOneWidget);
      expect(find.text('Peer tutors'), findsOneWidget);
      expect(find.byKey(const Key('home_tutor_card_tutor_sarah')), findsOneWidget);

      // Scroll down slightly and check featured QuestionCard
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.byType(QuestionCard), findsOneWidget);

      // 4-module bottom nav
      expect(find.byType(AqentraBottomNav), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Feed'), findsOneWidget);
      expect(find.text('Tutors'), findsOneWidget);
      expect(find.text('Chats'), findsOneWidget);
    });

    testWidgets('navigates directly to session chat, tutor profile, and question detail', (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final appState = AppState(loadInitialSeed: true);
      String? lastRoute;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: HomeScreen(
              onNavigate: (r) => lastRoute = r,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open upcoming session chat directly
      await tester.ensureVisible(find.text('Open chat'));
      await tester.tap(find.text('Open chat'));
      await tester.pump();
      expect(lastRoute, '/chat/session_1');

      // Tap a peer tutor card
      await tester.ensureVisible(find.byKey(const Key('home_tutor_card_tutor_sarah')));
      await tester.tap(find.byKey(const Key('home_tutor_card_tutor_sarah')));
      await tester.pump();
      expect(lastRoute, '/profile/tutor_sarah');

      // Tap featured QuestionCard
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(QuestionCard));
      await tester.pump();
      expect(lastRoute, startsWith('/question/'));
    });

    testWidgets('app bar coins pill adds coins and shop icon buys item on narrow phone', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final appState = AppState(loadInitialSeed: true);
      final initialCoins = appState.coinsBalance;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify top bar coins pill and shop icon render cleanly without overflow
      expect(find.byKey(const Key('app_bar_coins_pill')), findsOneWidget);
      expect(find.byKey(const Key('app_bar_shop_button')), findsOneWidget);
      expect(find.byKey(const Key('app_bar_notifications_button')), findsOneWidget);

      // Tap top bar coins pill -> opens Top Up Dialog and adds coins
      await tester.tap(find.byKey(const Key('app_bar_coins_pill')));
      await tester.pumpAndSettle();
      expect(find.text('Top Up Campus Coins'), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirm_topup_button')));
      await tester.pumpAndSettle();
      expect(appState.coinsBalance, equals(initialCoins + 110));

      // Tap top bar shop icon -> opens Campus Shop and purchases item
      await tester.tap(find.byKey(const Key('app_bar_shop_button')));
      await tester.pumpAndSettle();
      expect(find.text('Aqentra Campus Shop'), findsOneWidget);

      final initialPoints = appState.campusPointsBalance;
      final buyBtn = find.byKey(const Key('buy_item_item_streak_freeze'));
      await tester.ensureVisible(buyBtn);
      await tester.pumpAndSettle();
      await tester.tap(buyBtn);
      await tester.pumpAndSettle();
      expect(appState.campusPointsBalance, equals(initialPoints - 25));
      expect(appState.coinsBalance, equals(initialCoins + 110));
    });

    testWidgets('new account with empty sessions, tutors, and questions still shows helpful cards', (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final appState = AppState();
      final navigatedRoutes = <String>[];

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: HomeScreen(
              onNavigate: navigatedRoutes.add,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home_unanswered_qa_card')), findsOneWidget);
      expect(find.byKey(const Key('home_my_week_card')), findsOneWidget);
      expect(find.byKey(const Key('home_empty_session_card')), findsOneWidget);
      expect(find.byKey(const Key('home_empty_tutors_card')), findsOneWidget);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home_empty_question_card')), findsOneWidget);
    });
  });
}
