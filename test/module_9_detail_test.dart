import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/features/questions/question_detail_screen.dart';
import 'package:aqentra/core/widgets/status_pill.dart';
import 'package:aqentra/core/widgets/aqentra_button.dart';
import 'package:aqentra/state/app_state.dart';

void _setLargeViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  group('Module 9 — Question Detail Tests', () {
    testWidgets('Question title and body render correctly', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );

      expect(find.textContaining('Dijkstra'), findsOneWidget);
      expect(find.textContaining('dense graphs'), findsOneWidget);
      expect(find.text('Computer Science'), findsWidgets);
    });

    testWidgets('Answer cards show with author and body', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );

      // Answers header
      expect(find.text('Answers (2)'), findsOneWidget);

      // Answers from Sarah Chen and Marcus Brody
      expect(find.text('Sarah Chen'), findsOneWidget);
      expect(find.textContaining('Definitely switch'), findsOneWidget);
      expect(find.text('Marcus Brody'), findsOneWidget);
    });

    testWidgets('Best Answer badge shows on isBest: true answers', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );

      // StatusPill with 'Best Answer' label
      final bestAnswerPill = find.byWidgetPredicate((widget) {
        return widget is StatusPill && widget.label == 'Best Answer';
      });
      expect(bestAnswerPill, findsOneWidget);
    });

    testWidgets('Answer composer validates minimum length (min 20 chars)', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );

      // Tap Answer without text
      final answerBtn = find.text('Answer');
      await tester.tap(answerBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please type an answer'), findsOneWidget);

      // Enter short text (< 20 chars)
      await tester.enterText(find.byType(TextField).last, 'Too short');
      await tester.tap(answerBtn);
      await tester.pumpAndSettle();

      expect(find.text('Answer must be at least 20 characters'), findsOneWidget);
    });

    testWidgets('Valid answer submission adds answer to list and clears composer', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);
      final initialAnswersCount = appState.answers.where((a) => a.questionId == 'q_dijkstra').length;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );

      // Enter valid answer (>= 20 chars)
      await tester.enterText(
        find.byType(TextField).last,
        'You can also utilize Fibonacci heaps if you have a massive amount of decrease-key operations!',
      );

      final answerBtn = find.text('Answer');
      await tester.tap(answerBtn);
      await tester.pumpAndSettle();

      final updatedCount = appState.answers.where((a) => a.questionId == 'q_dijkstra').length;
      expect(updatedCount, equals(initialAnswersCount + 1));
      expect(find.text('Answers (3)'), findsOneWidget);
    });

    testWidgets('Report option exists in overflow menu', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );

      // Open popup menu
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();

      expect(find.text('Report'), findsOneWidget);
      expect(find.text('Share Question'), findsNothing);
    });

    testWidgets('Reporting an answer submits report with answer targetType', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);
      final initialReportsCount = appState.reports.length;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the first answer's quick report flag button
      final answerReportBtn = find.byKey(const Key('report_answer_button_ans_1'));
      expect(answerReportBtn, findsOneWidget);

      await tester.tap(answerReportBtn);
      await tester.pumpAndSettle();

      // Verify ReportModal opened
      expect(find.text('Report Content'), findsOneWidget);
      expect(find.text('Why are you reporting this?'), findsOneWidget);

      // Select 'Incorrect or misleading information'
      final reasonFinder = find.byKey(const Key('report_reason_Incorrect'));
      expect(reasonFinder, findsOneWidget);
      await tester.tap(reasonFinder);
      await tester.pumpAndSettle();

      // Submit report
      final submitBtn = find.byKey(const Key('submit_report_button'));
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Verify report was added to state
      expect(appState.reports.length, equals(initialReportsCount + 1));
      expect(appState.reports.first.targetType, equals('answer'));
      expect(appState.reports.first.targetId, equals('ans_1'));
      expect(appState.reports.first.reason, contains('Incorrect or misleading'));
    });

    testWidgets('Replies are hidden by default and dropdown trigger displays replier summary', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify replies are hidden by default
      expect(find.byKey(const Key('reply_item_reply_1')), findsNothing);
      expect(find.byKey(const Key('reply_item_reply_2')), findsNothing);

      // Verify dropdown trigger exists and displays who replied
      final dropdownTrigger = find.byKey(const Key('replies_dropdown_trigger_ans_1'));
      expect(dropdownTrigger, findsOneWidget);
      expect(find.textContaining('4 replies'), findsOneWidget);

      // Tap dropdown trigger to expand replies
      await tester.tap(dropdownTrigger);
      await tester.pumpAndSettle();

      final viewPrev = find.byKey(const Key('view_previous_replies_ans_1'));
      if (viewPrev.evaluate().isNotEmpty) {
        await tester.tap(viewPrev);
        await tester.pumpAndSettle();
      }

      // Verify replies are now visible
      expect(find.byKey(const Key('reply_item_reply_1')), findsOneWidget);
      expect(find.textContaining('Does PriorityQueue from package:collection support decrease-key'), findsOneWidget);
      expect(find.byKey(const Key('reply_item_reply_2')), findsOneWidget);
      expect(find.textContaining('inserting duplicates combined with a visited/settled set'), findsOneWidget);
    });

    testWidgets('Tapping dropdown trigger opens composer and submitting adds reply to state', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);
      final initialRepliesCount = appState.getRepliesForAnswer('ans_1').length;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap dropdown trigger to expand thread and composer
      final dropdownTrigger = find.byKey(const Key('replies_dropdown_trigger_ans_1'));
      expect(dropdownTrigger, findsOneWidget);
      await tester.tap(dropdownTrigger);
      await tester.pumpAndSettle();

      // Verify composer field is visible
      final replyInput = find.byKey(const Key('reply_input_ans_1'));
      expect(replyInput, findsOneWidget);

      // Enter reply text and submit
      await tester.enterText(replyInput, 'Thanks for clarifying the duplicate visited set pattern!');
      final submitReplyBtn = find.byKey(const Key('submit_reply_button_ans_1'));
      await tester.tap(submitReplyBtn);
      await tester.pumpAndSettle();

      // Verify reply added to state and rendered in thread
      final updatedReplies = appState.getRepliesForAnswer('ans_1');
      expect(updatedReplies.length, equals(initialRepliesCount + 1));
      expect(updatedReplies.last.body, equals('Thanks for clarifying the duplicate visited set pattern!'));
      expect(find.text('Thanks for clarifying the duplicate visited set pattern!'), findsOneWidget);
    });

    testWidgets('Liking a reply inside expanded dropdown toggles like state and count', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Expand dropdown
      await tester.tap(find.byKey(const Key('replies_dropdown_trigger_ans_1')));
      await tester.pumpAndSettle();

      final viewPrev = find.byKey(const Key('view_previous_replies_ans_1'));
      if (viewPrev.evaluate().isNotEmpty) {
        await tester.tap(viewPrev);
        await tester.pumpAndSettle();
      }

      final reply2 = appState.answerReplies.firstWhere((r) => r.id == 'reply_2');
      final initialLikeCount = reply2.likeCount;
      final initialIsLiked = reply2.isLiked;

      // Tap like on reply_2
      final likeBtn = find.byKey(const Key('like_reply_button_reply_2'));
      expect(likeBtn, findsOneWidget);
      await tester.tap(likeBtn);
      await tester.pumpAndSettle();

      final updatedReply2 = appState.answerReplies.firstWhere((r) => r.id == 'reply_2');
      expect(updatedReply2.isLiked, equals(!initialIsLiked));
      expect(updatedReply2.likeCount, equals(initialLikeCount + 1));
    });

    testWidgets('Reporting a reply inside expanded dropdown submits report with reply targetType', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);
      final initialReportsCount = appState.reports.length;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Expand dropdown
      await tester.tap(find.byKey(const Key('replies_dropdown_trigger_ans_1')));
      await tester.pumpAndSettle();

      final viewPrev = find.byKey(const Key('view_previous_replies_ans_1'));
      if (viewPrev.evaluate().isNotEmpty) {
        await tester.tap(viewPrev);
        await tester.pumpAndSettle();
      }

      // Tap report flag on reply_1
      final reportReplyBtn = find.byKey(const Key('report_reply_button_reply_1'));
      expect(reportReplyBtn, findsOneWidget);
      await tester.tap(reportReplyBtn);
      await tester.pumpAndSettle();

      // Verify modal opened
      expect(find.text('Report Content'), findsOneWidget);

      // Select reason
      final reasonFinder = find.byKey(const Key('report_reason_Spam'));
      expect(reasonFinder, findsOneWidget);
      await tester.tap(reasonFinder);
      await tester.pumpAndSettle();

      // Submit
      final submitBtn = find.byKey(const Key('submit_report_button'));
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Verify report saved
      expect(appState.reports.length, equals(initialReportsCount + 1));
      expect(appState.reports.first.targetType, equals('reply'));
      expect(appState.reports.first.targetId, equals('reply_1'));
    });

    testWidgets('Answer with zero replies displays quick Reply button and transitions to dropdown upon posting', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_taylor'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // ans_3 has no replies initially
      expect(find.byKey(const Key('replies_dropdown_trigger_ans_3')), findsNothing);
      final quickReplyBtn = find.byKey(const Key('reply_toggle_button_ans_3'));
      expect(quickReplyBtn, findsOneWidget);

      // Tap quick reply button to expand composer
      await tester.tap(quickReplyBtn);
      await tester.pumpAndSettle();

      expect(find.text('No replies yet. Be the first to start the discussion!'), findsOneWidget);
      final replyInput = find.byKey(const Key('reply_input_ans_3'));
      expect(replyInput, findsOneWidget);

      // Submit reply
      await tester.enterText(replyInput, 'This geometric intuition makes Taylor series so much clearer!');
      await tester.tap(find.byKey(const Key('submit_reply_button_ans_3')));
      await tester.pumpAndSettle();

      // Now ans_3 has 1 reply -> dropdown trigger appears
      expect(find.byKey(const Key('replies_dropdown_trigger_ans_3')), findsOneWidget);
      expect(find.textContaining('1 reply'), findsOneWidget);
    });

    testWidgets('Answer section does not show redundant sorting filter chips', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify redundant filter chips are removed
      expect(find.byKey(const Key('answer_filter_most_relevant')), findsNothing);
      expect(find.byKey(const Key('answer_filter_newest')), findsNothing);
      expect(find.byKey(const Key('answer_filter_all')), findsNothing);
    });

    testWidgets('Replies limit shows View previous replies button and expands full thread on tap', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // ans_1 has 4 replies in seed data
      final dropdownTrigger = find.byKey(const Key('replies_dropdown_trigger_ans_1'));
      expect(dropdownTrigger, findsOneWidget);
      expect(find.textContaining('4 replies'), findsOneWidget);

      // Expand replies thread
      await tester.tap(dropdownTrigger);
      await tester.pumpAndSettle();

      // "View previous replies (2)" button must be present
      final viewPreviousBtn = find.byKey(const Key('view_previous_replies_ans_1'));
      expect(viewPreviousBtn, findsOneWidget);
      expect(find.text('View previous replies (2)'), findsOneWidget);

      // Initially, the earliest reply (reply_1) is hidden
      expect(find.text('Thanks Sarah! Does PriorityQueue from package:collection support decrease-key directly or do we insert duplicates?'), findsNothing);
      // The latest reply (reply_1c) is visible
      expect(find.text('Just make sure to break early as soon as the target vertex is popped from the queue!'), findsOneWidget);

      // Tap "View previous replies (2)" to expand all
      await tester.tap(viewPreviousBtn);
      await tester.pumpAndSettle();

      // Now all 4 replies are visible including reply_1
      expect(find.text('Thanks Sarah! Does PriorityQueue from package:collection support decrease-key directly or do we insert duplicates?'), findsOneWidget);
      expect(find.byKey(const Key('hide_previous_replies_ans_1')), findsOneWidget);

      // Tap "Show fewer replies" to collapse back
      await tester.tap(find.byKey(const Key('hide_previous_replies_ans_1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('view_previous_replies_ans_1')), findsOneWidget);
    });

    testWidgets('Facebook-style sort dropdown modal allows selecting sort modes with descriptions', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final fbDropdown = find.byKey(const Key('facebook_sort_dropdown_trigger'));
      expect(fbDropdown, findsOneWidget);
      expect(find.text('Most relevant'), findsOneWidget);

      // Tap Facebook dropdown
      await tester.tap(fbDropdown);
      await tester.pumpAndSettle();

      // Modal bottom sheet appears
      expect(find.text('Sort answers by'), findsOneWidget);
      expect(find.text('Verified tutors, best solutions, and highest upvoted peer answers appear first.'), findsOneWidget);

      // Select 'Newest' from bottom sheet
      await tester.tap(find.text('Newest').last);
      await tester.pumpAndSettle();

      // Trigger text updates to 'Newest'
      expect(find.text('Newest'), findsWidgets);
    });

    testWidgets('Replying to a reply sets target banner and posts nested reply with parentReplyId', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Expand replies dropdown
      await tester.tap(find.byKey(const Key('replies_dropdown_trigger_ans_1')));
      await tester.pumpAndSettle();

      // Tap Reply button on reply_1c (Elena Rostova)
      final replyBtn = find.byKey(const Key('reply_to_reply_button_reply_1c'));
      expect(replyBtn, findsOneWidget);
      await tester.tap(replyBtn);
      await tester.pumpAndSettle();

      // Verify "Replying to Elena Rostova" banner is visible
      expect(find.text('Replying to Elena Rostova'), findsOneWidget);

      // Verify input text has @Elena Rostova
      final inputFinder = find.byKey(const Key('reply_input_ans_1'));
      expect(find.textContaining('@Elena Rostova'), findsOneWidget);

      // Enter sub-reply text
      await tester.enterText(inputFinder, '@Elena Rostova Good point, will do!');
      await tester.pumpAndSettle();

      // Tap Post
      await tester.tap(find.byKey(const Key('submit_reply_button_ans_1')));
      await tester.pumpAndSettle();

      // Verify new nested reply is added
      final latestReply = appState.answerReplies.last;
      expect(latestReply.body, equals('@Elena Rostova Good point, will do!'));
      expect(latestReply.parentReplyId, equals('reply_1c'));
      expect(latestReply.replyingToName, equals('Elena Rostova'));
    });

    testWidgets('Deleting a reply removes it and cascadingly removes its sub-replies from state', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);
      // Current user is user_alex, who is the author of reply_1

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Expand replies dropdown and view previous replies
      await tester.tap(find.byKey(const Key('replies_dropdown_trigger_ans_1')));
      await tester.pumpAndSettle();
      final viewPrev = find.byKey(const Key('view_previous_replies_ans_1'));
      if (viewPrev.evaluate().isNotEmpty) {
        await tester.tap(viewPrev);
        await tester.pumpAndSettle();
      }

      // Find delete button on reply_1 (Alex Rivera)
      final deleteBtn = find.byKey(const Key('delete_reply_button_reply_1'));
      expect(deleteBtn, findsOneWidget);
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();

      // Confirmation dialog appears
      expect(find.text('Delete Reply?'), findsOneWidget);
      await tester.tap(find.widgetWithText(AqentraButton, 'Delete'));
      await tester.pumpAndSettle();

      // reply_1 should be removed from appState
      expect(appState.answerReplies.any((r) => r.id == 'reply_1'), isFalse);
      // reply_2 (which has parentReplyId 'reply_1') is also removed
      expect(appState.answerReplies.any((r) => r.id == 'reply_2'), isFalse);
    });

    testWidgets('Deleting an answer removes it from state and decrements question answer count', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);
      // Set current user as tutor_sarah, author of ans_1
      appState.currentUserId = 'tutor_sarah';

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find delete button on ans_1
      final deleteAnswerBtn = find.byKey(const Key('delete_answer_button_ans_1'));
      expect(deleteAnswerBtn, findsOneWidget);
      await tester.tap(deleteAnswerBtn);
      await tester.pumpAndSettle();

      // Confirmation dialog appears
      expect(find.text('Delete Answer?'), findsOneWidget);
      await tester.tap(find.widgetWithText(AqentraButton, 'Delete'));
      await tester.pumpAndSettle();

      // ans_1 should be removed
      expect(appState.answers.any((a) => a.id == 'ans_1'), isFalse);
      // ans_1 replies should also be removed
      expect(appState.answerReplies.any((r) => r.answerId == 'ans_1'), isFalse);
    });

    testWidgets('Deleting a question as author removes question and its answers/replies', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);
      // Set current user as user_alex, author of q_dijkstra
      appState.currentUserId = 'user_alex';

      bool navigatedBack = false;
      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: QuestionDetailScreen(
              questionId: 'q_dijkstra',
              onNavigate: (route) {
                if (route == '/feed') navigatedBack = true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap AppBar overflow menu
      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();

      // Verify Delete Question menu item exists
      expect(find.text('Delete Question'), findsOneWidget);
      await tester.tap(find.text('Delete Question'));
      await tester.pumpAndSettle();

      // Confirmation dialog appears
      expect(find.text('Delete Question?'), findsOneWidget);
      await tester.tap(find.widgetWithText(AqentraButton, 'Delete'));
      await tester.pumpAndSettle();

      // q_dijkstra is removed from questions
      expect(appState.questions.any((q) => q.id == 'q_dijkstra'), isFalse);
      // Cascading answers are removed
      expect(appState.answers.any((a) => a.questionId == 'q_dijkstra'), isFalse);
      expect(navigatedBack, isTrue);
    });

    testWidgets('Editing a question as author updates title and body in state', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);
      appState.currentUserId = 'user_alex';

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open menu
      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();

      // Tap Edit Question
      expect(find.text('Edit Question'), findsOneWidget);
      await tester.tap(find.text('Edit Question'));
      await tester.pumpAndSettle();

      // Edit fields
      await tester.enterText(find.byKey(const Key('edit_question_title_field')), 'Updated Dijkstra Title');
      await tester.enterText(find.byKey(const Key('edit_question_body_field')), 'Updated question description body text.');
      await tester.pumpAndSettle();

      // Save
      await tester.tap(find.byKey(const Key('save_edit_question_button')));
      await tester.pumpAndSettle();

      final updatedQ = appState.questions.firstWhere((q) => q.id == 'q_dijkstra');
      expect(updatedQ.title, equals('Updated Dijkstra Title'));
      expect(updatedQ.body, equals('Updated question description body text.'));
    });

    testWidgets('Editing an answer updates body in state', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);
      appState.currentUserId = 'tutor_sarah';

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Edit Answer button
      final editAnswerBtn = find.byKey(const Key('edit_answer_button_ans_1'));
      expect(editAnswerBtn, findsOneWidget);
      await tester.tap(editAnswerBtn);
      await tester.pumpAndSettle();

      // Enter new body
      await tester.enterText(find.byKey(const Key('edit_answer_body_field')), 'Updated answer text explaining Dijkstra algorithm.');
      await tester.pumpAndSettle();

      // Save
      await tester.tap(find.byKey(const Key('save_edit_answer_button')));
      await tester.pumpAndSettle();

      final updatedAns = appState.answers.firstWhere((a) => a.id == 'ans_1');
      expect(updatedAns.body, equals('Updated answer text explaining Dijkstra algorithm.'));
    });

    testWidgets('Editing a reply updates body in state', (WidgetTester tester) async {
      _setLargeViewport(tester);
      final appState = AppState(loadInitialSeed: true);
      // user_alex is author of reply_1

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: QuestionDetailScreen(questionId: 'q_dijkstra'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Expand replies
      await tester.tap(find.byKey(const Key('replies_dropdown_trigger_ans_1')));
      await tester.pumpAndSettle();
      final viewPrev = find.byKey(const Key('view_previous_replies_ans_1'));
      if (viewPrev.evaluate().isNotEmpty) {
        await tester.tap(viewPrev);
        await tester.pumpAndSettle();
      }

      // Tap Edit Reply button on reply_1
      final editReplyBtn = find.byKey(const Key('edit_reply_button_reply_1'));
      expect(editReplyBtn, findsOneWidget);
      await tester.tap(editReplyBtn);
      await tester.pumpAndSettle();

      // Enter new reply text
      await tester.enterText(find.byKey(const Key('edit_reply_body_field')), 'Updated reply text clarifying duplicate vertices.');
      await tester.pumpAndSettle();

      // Save
      await tester.tap(find.byKey(const Key('save_edit_reply_button')));
      await tester.pumpAndSettle();

      final updatedReply = appState.answerReplies.firstWhere((r) => r.id == 'reply_1');
      expect(updatedReply.body, equals('Updated reply text clarifying duplicate vertices.'));
    });
  });
}
