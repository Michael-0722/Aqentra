import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/features/chat/tutoring_chat_screen.dart';
import 'package:aqentra/models/chat_message_model.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Phase 3 — Live Realtime Chat & WebSockets Tests', () {
    test('ChatMessage model deserializes both body and text schema fields', () {
      final msgFromSupabase = ChatMessage.fromJson({
        'id': 'msg_sb_1',
        'session_id': 'session_1',
        'sender_id': 'user_alex',
        'text': 'Postgres insert payload text',
        'is_code_snippet': true,
        'created_at': '2026-11-21T10:00:00.000Z',
      });

      expect(msgFromSupabase.id, 'msg_sb_1');
      expect(msgFromSupabase.body, 'Postgres insert payload text');
      expect(msgFromSupabase.messageType, 'code');

      final msgFromSeed = ChatMessage.fromJson({
        'id': 'msg_seed_1',
        'sessionId': 'session_1',
        'senderId': 'user_alex',
        'body': 'Seed data body text',
        'messageType': 'text',
        'createdAt': '2026-11-21T10:00:00.000Z',
      });

      expect(msgFromSeed.id, 'msg_seed_1');
      expect(msgFromSeed.body, 'Seed data body text');
      expect(msgFromSeed.messageType, 'text');
    });

    test('AppState tracks peer typing and online presence state', () {
      final appState = AppState(loadInitialSeed: true);

      expect(appState.isPeerTyping('session_1', 'tutor_sarah'), isFalse);

      // Simulate peer starts typing
      appState.simulatePeerTyping('session_1', 'tutor_sarah', true);
      expect(appState.isPeerTyping('session_1', 'tutor_sarah'), isTrue);

      // Simulate peer stops typing
      appState.simulatePeerTyping('session_1', 'tutor_sarah', false);
      expect(appState.isPeerTyping('session_1', 'tutor_sarah'), isFalse);
    });

    test('AppState deduplicates incoming realtime messages', () {
      final appState = AppState(loadInitialSeed: true);
      final initialCount = appState.chatMessages.length;

      final testMsg = ChatMessage(
        id: 'msg_realtime_unique_1',
        sessionId: 'session_1',
        senderId: 'tutor_sarah',
        body: 'Realtime incoming payload test',
        createdAt: DateTime.now(),
      );

      // First delivery
      appState.simulateIncomingMessage(testMsg);
      expect(appState.chatMessages.length, initialCount + 1);

      // Duplicate delivery (should be ignored)
      appState.simulateIncomingMessage(testMsg);
      expect(appState.chatMessages.length, initialCount + 1);
    });

    testWidgets('TutoringChatScreen displays online presence and reactive typing bubble', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: TutoringChatScreen(sessionId: 'session_1'),
          ),
        ),
      );
      await tester.pump();

      // Check online presence indicator is rendered
      final onlineTextFinder = find.byKey(const Key('peer_online_status_text'));
      expect(onlineTextFinder, findsOneWidget);

      // Verify typing indicator bubble is initially absent
      expect(find.byKey(const Key('typing_indicator_bubble')), findsNothing);

      // Trigger peer typing in state
      appState.simulatePeerTyping('session_1', 'tutor_sarah', true);
      await tester.pump();

      // Verify typing indicator bubble is now visible
      expect(find.byKey(const Key('typing_indicator_bubble')), findsOneWidget);
      expect(find.textContaining('is typing'), findsOneWidget);

      // Peer stops typing
      appState.simulatePeerTyping('session_1', 'tutor_sarah', false);
      await tester.pump();

      // Verify typing bubble is dismissed
      expect(find.byKey(const Key('typing_indicator_bubble')), findsNothing);
    });

    testWidgets('TutoringChatScreen renders incoming realtime message live', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: TutoringChatScreen(sessionId: 'session_1'),
          ),
        ),
      );
      await tester.pump();

      const liveText = 'Live WebSocket message arrived from tutor!';
      expect(find.text(liveText), findsNothing);

      // Simulate incoming message over realtime channel
      appState.simulateIncomingMessage(
        ChatMessage(
          id: 'live_msg_999',
          sessionId: 'session_1',
          senderId: 'tutor_sarah',
          body: liveText,
          createdAt: DateTime.now(),
        ),
      );
      await tester.pump();

      // Verify message immediately visible on screen
      expect(find.text(liveText), findsOneWidget);
      expect(find.byKey(const Key('chat_bubble_live_msg_999')), findsOneWidget);
    });
  });
}
