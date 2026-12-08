import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/core/widgets/aqentra_bottom_nav.dart';
import 'package:aqentra/features/chat/tutoring_chat_screen.dart';
import 'package:aqentra/main.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Module 15 — In-Chat Study Materials Tests', () {
    testWidgets('Standalone /materials route and Materials bottom nav tab are removed', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(AqentraApp(appState: appState));
      // Allow SplashScreen (1200ms) to finish and navigate to /feed
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pumpAndSettle();

      // Bottom nav contains core tabs + centered Ask, without Materials
      final bottomNav = find.byType(AqentraBottomNav);
      expect(bottomNav, findsOneWidget);
      expect(find.descendant(of: bottomNav, matching: find.text('Feed')), findsOneWidget);
      expect(find.descendant(of: bottomNav, matching: find.text('Ask')), findsOneWidget);
      expect(find.descendant(of: bottomNav, matching: find.text('Tutors')), findsOneWidget);
      expect(find.descendant(of: bottomNav, matching: find.text('Chats')), findsOneWidget);
      expect(find.descendant(of: bottomNav, matching: find.text('Materials')), findsNothing);

      // Navigating to /materials falls back to unknown route placeholder instead of StudyMaterialsScreen
      final navState = tester.state<NavigatorState>(find.byType(Navigator));
      navState.pushNamed('/materials');
      await tester.pumpAndSettle();

      expect(find.text('Route: /materials'), findsOneWidget);
      expect(find.text('Study Materials'), findsNothing);
    });

    testWidgets('Shared material bubble renders in TutoringChatScreen and download shows feedback', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: TutoringChatScreen(sessionId: 'session_1'),
          ),
        ),
      );

      final materialBubble = find.byKey(const Key('chat_bubble_msg_4'));
      expect(materialBubble, findsOneWidget);
      expect(find.descendant(of: materialBubble, matching: find.text('PDFS')), findsOneWidget);
      expect(
        find.descendant(
          of: materialBubble,
          matching: find.text('Dijkstra & PriorityQueue Cheat Sheet'),
        ),
        findsOneWidget,
      );

      final downloadBtn = find.descendant(
        of: materialBubble,
        matching: find.byIcon(Icons.download_rounded),
      );
      expect(downloadBtn, findsOneWidget);
      await tester.tap(downloadBtn);
      await tester.pump();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        find.text('📥 Downloading "Dijkstra & PriorityQueue Cheat Sheet"...'),
        findsOneWidget,
      );
    });

    testWidgets('Session Study Materials drawer lists session attachments and handles empty sessions', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: TutoringChatScreen(sessionId: 'session_1'),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('chat_session_files_button')));
      await tester.pumpAndSettle();

      expect(find.text('Session Study Materials (1)'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Dijkstra & PriorityQueue Cheat Sheet'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('PDFs • Shared by Sarah Chen'),
        ),
        findsOneWidget,
      );

      // Close drawer before checking empty session state
      Navigator.of(tester.element(find.text('Session Study Materials (1)'))).pop();
      await tester.pumpAndSettle();

      // Verify empty state on session with no attached materials
      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            key: UniqueKey(),
            home: const TutoringChatScreen(sessionId: 'session_2'),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('chat_session_files_button')));
      await tester.pumpAndSettle();

      expect(find.text('Session Study Materials (0)'), findsOneWidget);
      expect(find.text('No study materials shared yet'), findsOneWidget);
    });

    testWidgets('Attach material sheet validates title, defaults to UM URL, shares in chat, and grants +25 XP', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      final initialXp = appState.currentUser!.xp;
      final initialResourcesCount = appState.resources.length;
      final initialMessagesCount = appState.chatMessages.length;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: TutoringChatScreen(sessionId: 'session_1'),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('chat_attach_material_button')));
      await tester.pumpAndSettle();

      expect(find.text('Share Study Material'), findsOneWidget);
      expect(find.byKey(const Key('chat_material_type_Notes')), findsOneWidget);
      expect(find.byKey(const Key('chat_material_type_PDFs')), findsOneWidget);
      expect(find.byKey(const Key('chat_material_type_Slides')), findsOneWidget);

      final sheetFields = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      );
      expect(sheetFields, findsNWidgets(2));
      final urlField = tester.widget<TextField>(sheetFields.at(1));
      expect(urlField.controller?.text, 'https://umindanao.edu.ph/files/session-notes.pdf');

      // Submitting without a valid title shows validation error
      await tester.tap(find.text('Share in Chat (+25 XP) →'));
      await tester.pump();
      expect(find.text('Title must be at least 4 characters'), findsOneWidget);
      expect(appState.chatMessages.length, initialMessagesCount);

      // Select Slides and submit valid material
      await tester.tap(find.byKey(const Key('chat_material_type_Slides')));
      await tester.pump();
      await tester.enterText(sheetFields.at(0), 'Graph Theory Lecture Slides');
      await tester.tap(find.text('Share in Chat (+25 XP) →'));
      await tester.pump();

      expect(find.text('+25 Campus XP!'), findsOneWidget);
      expect(find.text('Study Material Shared!'), findsOneWidget);

      await tester.pumpAndSettle();

      expect(appState.chatMessages.length, initialMessagesCount + 1);
      expect(appState.chatMessages.last.messageType, 'material');
      expect(appState.chatMessages.last.attachmentTitle, 'Graph Theory Lecture Slides');
      expect(appState.chatMessages.last.attachmentType, 'Slides');
      expect(
        appState.chatMessages.last.attachmentUrl,
        'https://umindanao.edu.ph/files/session-notes.pdf',
      );

      expect(appState.resources.length, initialResourcesCount + 1);
      expect(appState.resources.first.title, 'Graph Theory Lecture Slides');
      expect(appState.resources.first.resourceType, 'Slides');
      expect(appState.currentUser?.xp, initialXp + 25);
      expect(find.text('Graph Theory Lecture Slides'), findsOneWidget);
    });
  });
}
