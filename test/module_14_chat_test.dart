import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/features/chat/tutoring_chat_screen.dart';
import 'package:aqentra/features/chat/widgets/code_block.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Module 14 — Tutoring Chat Tests', () {
    testWidgets('Student bubbles right-aligned, tutor bubbles left-aligned', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: TutoringChatScreen(sessionId: 'session_1'),
          ),
        ),
      );

      // msg_1 is sent by student (user_alex) -> right aligned
      final bubble1Finder = find.byKey(const Key('chat_bubble_msg_1'));
      expect(bubble1Finder, findsOneWidget);
      final align1 = tester.widget<Align>(
        find.ancestor(of: bubble1Finder, matching: find.byType(Align)).first,
      );
      expect(align1.alignment, Alignment.centerRight);

      // msg_2 is sent by tutor (tutor_sarah) -> left aligned
      final bubble2Finder = find.byKey(const Key('chat_bubble_msg_2'));
      expect(bubble2Finder, findsOneWidget);
      final align2 = tester.widget<Align>(
        find.ancestor(of: bubble2Finder, matching: find.byType(Align)).first,
      );
      expect(align2.alignment, Alignment.centerLeft);
    });

    testWidgets('Code block renders with monospace font and dark container', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: TutoringChatScreen(sessionId: 'session_1'),
          ),
        ),
      );

      // msg_3 contains code
      final codeBlockFinder = find.byType(CodeBlock);
      expect(codeBlockFinder, findsOneWidget);

      final textInCode = tester.widget<Text>(
        find.descendant(of: codeBlockFinder, matching: find.byType(Text)).first,
      );
      expect(textInCode.style?.fontFamily, 'Courier');
    });

    testWidgets('Send button posts message to state and clears input', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      final initialCount = appState.chatMessages.where((m) => m.sessionId == 'session_1').length;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: TutoringChatScreen(sessionId: 'session_1'),
          ),
        ),
      );

      const newMessage = 'I have analyzed the time complexity: O((V+E)logV)';
      final inputField = find.byKey(const Key('chat_input_field'));
      await tester.enterText(inputField, newMessage);
      await tester.pump();

      // Tap send
      final sendBtn = find.byKey(const Key('chat_send_button'));
      await tester.tap(sendBtn);
      await tester.pump();

      // Verify message added to appState
      final updatedCount = appState.chatMessages.where((m) => m.sessionId == 'session_1').length;
      expect(updatedCount, initialCount + 1);
      expect(appState.chatMessages.last.body, newMessage);

      // Verify input text field is cleared
      final fieldWidget = tester.widget<TextField>(inputField);
      expect(fieldWidget.controller?.text, '');
    });

    testWidgets('Session Files drawer shows shared materials and Attach Material shares new file', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: TutoringChatScreen(sessionId: 'session_1'),
          ),
        ),
      );

      // Seeded material msg_4 renders inside chat
      expect(find.byKey(const Key('chat_bubble_msg_4')), findsOneWidget);
      expect(find.text('Dijkstra & PriorityQueue Cheat Sheet'), findsOneWidget);

      // Open Session Files drawer
      await tester.tap(find.byKey(const Key('chat_session_files_button')));
      await tester.pumpAndSettle();
      expect(find.text('Session Study Materials (1)'), findsOneWidget);

      // Close drawer
      Navigator.of(tester.element(find.text('Session Study Materials (1)'))).pop();
      await tester.pumpAndSettle();

      // Attach Material directly via device file picker -> staged chip -> Send
      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: TutoringChatScreen(
              sessionId: 'session_1',
              onPickAttachment: () async => (
                name: 'Dynamic Programming Notes.pdf',
                path: '/tmp/Dynamic Programming Notes.pdf',
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('chat_attach_material_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chat_staged_attachment_chip')), findsOneWidget);

      await tester.tap(find.byKey(const Key('chat_send_button')));
      await tester.pumpAndSettle();

      expect(find.text('Dynamic Programming Notes'), findsOneWidget);
    });

    testWidgets('Completing session releases escrow and opens RateSessionSheet to submit verified rating',
        (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      final initialSessionsCount = appState.tutors.firstWhere((t) => t.id == 'tutor_sarah').sessionCount;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: TutoringChatScreen(sessionId: 'session_1'),
          ),
        ),
      );

      // Complete session -> hidden in AppBar overflow menu + requires confirmation dialog
      expect(find.byKey(const Key('chat_complete_session_btn')), findsNothing);
      await tester.tap(find.byKey(const Key('chat_session_menu_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chat_complete_session_btn')));
      await tester.pumpAndSettle();

      // Confirm dialog appears; cancelling keeps session accepted
      expect(find.text('Mark Session as Completed?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(appState.sessions.firstWhere((s) => s.id == 'session_1').status, 'accepted');

      // Re-open menu and confirm completion -> escrow released & RateSessionSheet appears
      await tester.tap(find.byKey(const Key('chat_session_menu_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chat_complete_session_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm ✓'));
      await tester.pumpAndSettle();

      expect(appState.sessions.firstWhere((s) => s.id == 'session_1').status, 'completed');
      expect(
        appState.tutors.firstWhere((t) => t.id == 'tutor_sarah').sessionCount,
        initialSessionsCount + 1,
      );
      expect(find.byKey(const Key('rate_submit_btn')), findsOneWidget);
      expect(find.text('Why did you give this rating?'), findsOneWidget);
      expect(find.text('What stood out? (Optional)'), findsNothing);

      // Verify low-rating requires an explanation (>= 8 chars) — left half of star 2 = 1.5 ★
      await tester.tapAt(tester.getTopLeft(find.byKey(const Key('rate_star_2'))) + const Offset(8, 20));
      await tester.pump();
      expect(find.text('1.5 ★'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rate_submit_btn')));
      await tester.pump();
      expect(find.textContaining('at least 8 characters'), findsOneWidget);

      // Select 3.5 half-stars via left-half tap on star 4 (or -½ nudge from 4.0)
      await tester.tapAt(tester.getTopLeft(find.byKey(const Key('rate_star_4'))) + const Offset(8, 20));
      await tester.pump();
      expect(find.text('3.5 ★'), findsOneWidget);
      expect(find.text('Helpful overall'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('rate_comment_input')),
        'Very clear explanations on tree DP, slightly rushed ending.',
      );
      final submitBtn = find.byKey(const Key('rate_submit_btn'));
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      final rated = appState.sessions.firstWhere((s) => s.id == 'session_1');
      expect(rated.studentRating, 3.5);
      expect(rated.reviewComment, 'Very clear explanations on tree DP, slightly rushed ending.');
      expect(find.byKey(const Key('chat_rated_badge')), findsOneWidget);
      expect(find.text('Rated ★ 3.5'), findsOneWidget);

      // Duplicate rating and invalid increments are blocked
      expect(appState.submitSessionRating(sessionId: 'session_1', rating: 5.0), isFalse);
      expect(appState.submitSessionRating(sessionId: 'session_2', rating: 4.3), isFalse);
    });

    testWidgets('Change Time button in chat reschedules session and logs system update',
        (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: TutoringChatScreen(sessionId: 'session_1'),
          ),
        ),
      );

      expect(find.byKey(const Key('chat_change_time_btn')), findsOneWidget);
      await tester.tap(find.byKey(const Key('chat_change_time_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('tutor_hourly_slot_list')), findsOneWidget);
      await tester.tap(find.byKey(const Key('hourly_slot_1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('clock_confirm_btn')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Schedule updated to'), findsWidgets);
    });

    testWidgets('Cancel & Refund is moved to AppBar menu with confirmation dialog',
        (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      appState.requestTutoring(
        tutorId: 'tutor_sarah',
        subject: 'Computer Science',
        description: 'Reviewing BST deletion',
        scheduledAt: DateTime.now().add(const Duration(days: 1)),
        durationMinutes: 60,
      );
      final pendingSession = appState.sessions.first;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: TutoringChatScreen(sessionId: pendingSession.id),
          ),
        ),
      );

      // Not in banner directly
      expect(find.byKey(const Key('chat_cancel_session_btn')), findsNothing);
      await tester.tap(find.byKey(const Key('chat_session_menu_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chat_cancel_session_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Cancel Tutoring Request?'), findsOneWidget);
      await tester.tap(find.text('Keep Request'));
      await tester.pumpAndSettle();
      expect(appState.sessions.firstWhere((s) => s.id == pendingSession.id).status, 'pending');
    });
  });
}
