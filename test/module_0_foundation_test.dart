import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/core/theme/app_colors.dart';
import 'package:aqentra/core/widgets/aqentra_button.dart';
import 'package:aqentra/core/widgets/aqentra_text_field.dart';
import 'package:aqentra/core/widgets/subject_pill.dart';
import 'package:aqentra/core/config/supabase_config.dart';
import 'package:aqentra/core/utils/scholar_level.dart';
import 'package:aqentra/state/app_state.dart';
import 'package:aqentra/models/person_model.dart';
import 'package:aqentra/models/question_model.dart';
import 'package:aqentra/models/answer_model.dart';
import 'package:aqentra/models/tutoring_model.dart';
import 'package:aqentra/models/resource_model.dart';
import 'package:aqentra/models/chat_message_model.dart';
import 'package:aqentra/models/notification_model.dart';
import 'package:aqentra/models/admin_model.dart';
import 'package:aqentra/models/shop_item_model.dart';
import 'package:aqentra/models/achievement_model.dart';

void main() {
  group('Module 0 — Foundation (Core Layer) Tests', () {
    test('AppColors.blurple equals Color(0xFF5865F2)', () {
      expect(AppColors.blurple, equals(const Color(0xFF5865F2)));
      expect(AppColors.blurpleBevel, equals(const Color(0xFF4752C4)));
      expect(AppColors.emerald, equals(const Color(0xFF10B981)));
      expect(AppColors.coral, equals(const Color(0xFFFF4757)));
      expect(AppColors.amber, equals(const Color(0xFFFFB800)));
      expect(AppColors.obsidian, equals(const Color(0xFF0F172A)));
      expect(AppColors.canvas, equals(const Color(0xFFF8FAFC)));
      expect(AppColors.cardBg, equals(const Color(0xFFFFFFFF)));
      expect(AppColors.borderRadius, equals(16.0));
    });

    testWidgets('AqentraButton renders with correct label text', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AqentraButton(
              label: 'Test Button',
              onPressed: () {},
            ),
          ),
        ),
      );

      expect(find.text('Test Button'), findsOneWidget);
    });

    testWidgets('ButtonVariant.primary has blurple background', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AqentraButton(
              label: 'Primary Button',
              variant: ButtonVariant.primary,
              onPressed: () {},
            ),
          ),
        ),
      );

      final animatedContainerFinder = find.byType(AnimatedContainer);
      expect(animatedContainerFinder, findsOneWidget);

      final animatedContainer = tester.widget<AnimatedContainer>(animatedContainerFinder);
      final decoration = animatedContainer.decoration as BoxDecoration;
      expect(decoration.color, equals(AppColors.blurple));
    });

    testWidgets('AqentraTextField accepts input and shows label', (WidgetTester tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AqentraTextField(
              label: 'Campus Email',
              hint: 'm.chan.555842@umindanao.edu.ph',
              controller: controller,
            ),
          ),
        ),
      );

      expect(find.text('Campus Email'), findsOneWidget);
      expect(find.text('m.chan.555842@umindanao.edu.ph'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'a.rivera.551204@umindanao.edu.ph');
      await tester.pump();

      expect(controller.text, equals('a.rivera.551204@umindanao.edu.ph'));
      expect(find.text('a.rivera.551204@umindanao.edu.ph'), findsOneWidget);
    });

    test('AppState initializes with empty lists and no error', () {
      final state = AppState(loadInitialSeed: false);
      expect(state.questions, isEmpty);
      expect(state.tutors, isEmpty);
      expect(state.sessions, isEmpty);
      expect(state.resources, isEmpty);
      expect(state.notifications, isEmpty);
      expect(state.chatMessages, isEmpty);
      expect(state.currentUserId, isNull);
      expect(state.currentUser, isNull);
      expect(state.isLoading, isFalse);
      expect(state.errorMessage, isNull);
    });

    test('SupabaseConfig.isConfigured returns bool without throwing', () {
      expect(() => SupabaseConfig.isConfigured, returnsNormally);
      expect(SupabaseConfig.isConfigured, isA<bool>());
    });

    test('All models construct from JSON without throwing', () {
      // 1. Person
      final person = Person.fromJson({
        'id': 'u1',
        'display_name': 'Test User',
        'email': 'a.rivera.551204@umindanao.edu.ph',
        'academic_level': '2nd Year',
        'subjects': ['Math'],
        'school_name': 'UM • College of Computing Education',
        'is_tutor': true,
        'is_verified': true,
        'is_admin': true,
        'xp': 100,
        'streak': 3,
        'rating': 4.8,
        'session_count': 5,
        'setup_complete': true,
      });
      expect(person.id, equals('u1'));
      expect(person.displayName, equals('Test User'));
      expect(person.isVerified, isTrue);
      expect(person.isAdmin, isTrue);
      expect(person.role, equals('admin'));
      expect(person.toJson()['display_name'], equals('Test User'));
      expect(person.toJson()['is_admin'], isTrue);

      // 2. Question
      final question = Question.fromJson({
        'id': 'q1',
        'author_id': 'u1',
        'author_name': 'Test User',
        'subject': 'Mathematics',
        'title': 'Sample Question Title Here',
        'body': 'Sample body content for this question.',
        'image_urls': ['https://example.com/img.png'],
        'is_anonymous': false,
        'view_count': 10,
        'like_count': 3,
        'answer_count': 1,
        'is_liked': true,
        'created_at': DateTime.now().toIso8601String(),
      });
      expect(question.id, equals('q1'));
      expect(question.subject, equals('Mathematics'));
      expect(question.toJson()['title'], equals('Sample Question Title Here'));

      // 3. Answer
      final answer = Answer.fromJson({
        'id': 'a1',
        'question_id': 'q1',
        'author_id': 'u2',
        'author_name': 'Tutor User',
        'body': 'Here is the detailed answer.',
        'is_best': true,
        'like_count': 5,
        'is_liked': true,
        'created_at': DateTime.now().toIso8601String(),
      });
      expect(answer.id, equals('a1'));
      expect(answer.isBest, isTrue);

      // 4. TutoringSession
      final session = TutoringSession.fromJson({
        'id': 's1',
        'tutor_id': 't1',
        'student_id': 'u1',
        'subject': 'Physics',
        'description': 'Thermodynamics help',
        'scheduled_at': DateTime.now().toIso8601String(),
        'status': 'accepted',
      });
      expect(session.id, equals('s1'));
      expect(session.status, equals('accepted'));

      // 5. StudyResource
      final resource = StudyResource.fromJson({
        'id': 'r1',
        'uploader_id': 'u1',
        'title': 'Formula Sheet',
        'subject': 'Physics',
        'resource_type': 'PDFs',
        'file_url': 'https://example.com/sheet.pdf',
        'download_count': 42,
        'rating': 4.9,
        'created_at': DateTime.now().toIso8601String(),
      });
      expect(resource.id, equals('r1'));
      expect(resource.resourceType, equals('PDFs'));

      // 6. ChatMessage
      final chatMessage = ChatMessage.fromJson({
        'id': 'm1',
        'session_id': 's1',
        'sender_id': 'u1',
        'body': 'Hello tutor!',
        'message_type': 'text',
        'created_at': DateTime.now().toIso8601String(),
      });
      expect(chatMessage.id, equals('m1'));
      expect(chatMessage.body, equals('Hello tutor!'));

      // 7. AppNotification
      final notification = AppNotification.fromJson({
        'id': 'n1',
        'recipient_id': 'u1',
        'actor_id': 'u2',
        'actor_name': 'Sarah',
        'type': 'answer',
        'payload': {'question_id': 'q1'},
        'is_read': false,
        'created_at': DateTime.now().toIso8601String(),
      });
      expect(notification.id, equals('n1'));
      expect(notification.isRead, isFalse);

      // 8. Admin models
      final app = TutorApplication.fromJson({
        'id': 'app1',
        'user_id': 'u1',
        'user_name': 'Candidate',
        'subjects': ['Biology'],
        'experience': '3 years tutoring experience in college.',
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      });
      expect(app.id, equals('app1'));
      expect(app.subjects.first, equals('Biology'));

      final report = ReportItem.fromJson({
        'id': 'rep1',
        'reporter_id': 'u1',
        'target_type': 'question',
        'target_id': 'q1',
        'reason': 'Inappropriate content',
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      });
      expect(report.id, equals('rep1'));
      expect(report.targetType, equals('question'));
    });

    testWidgets('SubjectPill adapts colors in dark mode', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const Scaffold(
            body: SubjectPill(subject: 'Calculus', isSelected: false),
          ),
        ),
      );

      final containerFinder = find.byType(Container);
      expect(containerFinder, findsOneWidget);
      final container = tester.widget<Container>(containerFinder);
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, equals(AppColors.darkCardBg));
    });

    testWidgets('AqentraButton secondary variant adapts in dark mode', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: AqentraButton(
              label: 'Secondary Action',
              variant: ButtonVariant.secondary,
              onPressed: () {},
            ),
          ),
        ),
      );

      final animatedContainerFinder = find.byType(AnimatedContainer);
      expect(animatedContainerFinder, findsOneWidget);
      final animatedContainer = tester.widget<AnimatedContainer>(animatedContainerFinder);
      final decoration = animatedContainer.decoration as BoxDecoration;
      expect(decoration.color, equals(AppColors.darkCardBg));
    });

    testWidgets('AqentraTextField adapts text and label color in dark mode', (WidgetTester tester) async {
      final controller = TextEditingController(text: 'Dark mode input');

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: AqentraTextField(
              label: 'Dark Mode Field',
              controller: controller,
            ),
          ),
        ),
      );

      final labelFinder = find.text('Dark Mode Field');
      expect(labelFinder, findsOneWidget);
      final labelText = tester.widget<Text>(labelFinder);
      expect(labelText.style?.color, equals(AppColors.darkText));

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.style?.color, equals(AppColors.darkText));
    });

    test('ShopItem and Achievement models deserialize correctly', () {
      final item = ShopItem.fromJson({
        'id': 'freeze_1',
        'name': 'Streak Freeze',
        'description': 'Protect your daily login streak',
        'costCoins': 25,
        'icon': '❄️',
        'category': 'booster',
        'badgeText': 'Popular',
      });
      expect(item.id, equals('freeze_1'));
      expect(item.costCoins, equals(25));
      expect(item.category, equals(ShopCategory.booster));

      final ach = Achievement.fromJson({
        'id': 'streak_3',
        'title': '3-Day Fire',
        'description': 'Study 3 consecutive days',
        'icon': '🔥',
        'rewardCoins': 15,
        'rewardXp': 50,
        'category': 'streak',
        'targetProgress': 3,
        'currentProgress': 3,
        'isClaimed': false,
      });
      expect(ach.canClaim, isTrue);
      expect(ach.rewardCoins, equals(15));
    });

    test('AppState handles Coin Top-up, Shop item purchase, and Achievement claiming', () {
      final state = AppState(loadInitialSeed: true);
      final initialCoins = state.coinsBalance;
      final initialPoints = state.campusPointsBalance;

      // Top up 100 coins
      state.topUpCoins(100);
      expect(state.coinsBalance, equals(initialCoins + 100));

      // Buy a shop item (Streak Freeze costs 25 Campus Points)
      final freezeItem = state.shopItems.firstWhere((item) => item.id == 'item_streak_freeze');
      final success = state.buyShopItem(freezeItem);
      expect(success, isTrue);
      expect(state.campusPointsBalance, equals(initialPoints - freezeItem.costCoins));
      expect(state.coinsBalance, equals(initialCoins + 100));
      expect(state.userInventory.contains('item_streak_freeze'), isTrue);

      // Buy a shop item with Study Coins (useCoins: true)
      final xpBooster = state.shopItems.firstWhere((item) => item.id == 'item_xp_booster');
      final coinsBeforeShop = state.coinsBalance;
      final boughtWithCoins = state.buyShopItem(xpBooster, useCoins: true);
      expect(boughtWithCoins, isTrue);
      expect(state.coinsBalance, equals(coinsBeforeShop - xpBooster.costCoins));
      expect(state.userInventory.contains('item_xp_booster'), isTrue);

      // Claim claimable achievement (grants Campus Points, not withdrawable Study Coins)
      final claimable = state.achievements.where((a) => a.canClaim).firstOrNull;
      if (claimable != null) {
        final pointsBefore = state.campusPointsBalance;
        final coinsAfterShop = state.coinsBalance;
        final claimed = state.claimAchievement(claimable.id);
        expect(claimed, isTrue);
        expect(state.campusPointsBalance, equals(pointsBefore + claimable.rewardCoins));
        expect(state.coinsBalance, equals(coinsAfterShop));
      }

      // Expanded achievements & public profile badge showcase (max 3)
      expect(state.achievements.length, equals(18));
      final claimedIds = state.achievements.where((a) => a.isClaimed).map((a) => a.id).toList();
      expect(claimedIds.length, greaterThanOrEqualTo(3));
      expect(state.toggleEquippedBadge(claimedIds[0]), isTrue);
      expect(state.toggleEquippedBadge(claimedIds[1]), isTrue);
      expect(state.toggleEquippedBadge(claimedIds[2]), isTrue);
      expect(state.currentUser!.equippedBadges.length, equals(3));
      expect(state.toggleEquippedBadge(claimedIds[0]), isTrue); // unequip
      expect(state.currentUser!.equippedBadges.length, equals(2));

      // Cosmetic equip & lookup + inventory sync on Person
      final gradCap = state.shopItems.firstWhere((item) => item.id == 'item_archie_grad_cap');
      expect(state.buyShopItem(gradCap), isTrue);
      expect(state.currentUser!.inventory.contains('item_archie_grad_cap'), isTrue);
      expect(state.cosmeticForUser(state.currentUserId), equals('item_archie_grad_cap'));
      state.equipCosmetic('item_archie_grad_cap'); // toggle off
      expect(state.cosmeticForUser(state.currentUserId), isNull);

      // Progressive ScholarLevel curve & Double XP booster
      expect(ScholarLevelInfo.fromXp(0).level, equals(1));
      expect(ScholarLevelInfo.fromXp(99).level, equals(1));
      expect(ScholarLevelInfo.fromXp(100).level, equals(2));
      expect(ScholarLevelInfo.fromXp(250).level, equals(3));
      expect(ScholarLevelInfo.fromXp(250).rankTitle, equals('Campus Contributor'));
      expect(state.hasDoubleXpActive, isTrue); // activated by item_xp_booster above

      // Auto-flagging after 3 reports & Moderator capability
      final targetQ = state.questions.first;
      state.submitReport(targetType: 'question', targetId: targetQ.id, reason: 'Spam');
      state.submitReport(targetType: 'question', targetId: targetQ.id, reason: 'Spam');
      expect(state.questions.firstWhere((q) => q.id == targetQ.id).isFlagged, isFalse);
      state.submitReport(targetType: 'question', targetId: targetQ.id, reason: 'Spam');
      expect(state.questions.firstWhere((q) => q.id == targetQ.id).isFlagged, isTrue);
      expect(const Person(id: 'm1', isModerator: true).canModerate, isTrue);
    });
  });
}
