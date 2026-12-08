import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/features/notifications/notifications_screen.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Module 16 — Notifications Tests', () {
    testWidgets('Notification items render with actor name and action text', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: NotificationsScreen(),
          ),
        ),
      );

      expect(find.textContaining('Sarah Chen'), findsWidgets);
      expect(find.textContaining('answered your question'), findsOneWidget);
      expect(find.textContaining('accepted your tutoring session request'), findsOneWidget);
    });

    testWidgets('Unread items display blue unread indicator dot', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: NotificationsScreen(),
          ),
        ),
      );

      // notif_1 and notif_2 are unread
      expect(find.byKey(const Key('unread_dot_notif_1')), findsOneWidget);
      expect(find.byKey(const Key('unread_dot_notif_2')), findsOneWidget);

      // notif_3 is read -> no dot
      expect(find.byKey(const Key('unread_dot_notif_3')), findsNothing);
    });

    testWidgets('Mark all read action updates state and removes unread dots', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: NotificationsScreen(),
          ),
        ),
      );

      final markAllBtn = find.byKey(const Key('mark_all_read_button'));
      expect(markAllBtn, findsOneWidget);

      await tester.tap(markAllBtn);
      await tester.pumpAndSettle();

      // All user notifications are now marked read
      expect(appState.unreadNotificationCount, 0);
      expect(find.byKey(const Key('unread_dot_notif_1')), findsNothing);
      expect(find.byKey(const Key('unread_dot_notif_2')), findsNothing);
    });

    testWidgets('Empty state renders when user has no notifications', (WidgetTester tester) async {
      final appState = AppState();
      appState.currentUserId = 'user_empty';
      appState.notifications = [];

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: NotificationsScreen(),
          ),
        ),
      );

      expect(find.text("You're all caught up!"), findsOneWidget);
      expect(find.text('No new notifications in this section.'), findsOneWidget);
    });
  });
}
