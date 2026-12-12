import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/core/theme/app_theme.dart';
import 'package:aqentra/core/widgets/aqentra_bottom_nav.dart';
import 'package:aqentra/features/tutoring/tutoring_directory_screen.dart';
import 'package:aqentra/features/tutoring/widgets/tutor_card.dart';
import 'package:aqentra/core/widgets/verified_badge.dart';
import 'package:aqentra/models/person_model.dart';
import 'package:aqentra/models/tutoring_model.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Module 11 — Tutoring Directory & Tutor Desk Tests', () {
    testWidgets('Tutor cards render with name, schedule, and subject pills', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: TutoringDirectoryScreen(),
          ),
        ),
      );

      // Verify TutorCards exist from seed data
      expect(find.byType(TutorCard), findsWidgets);
      expect(find.text('Sarah Chen'), findsOneWidget);
      expect(find.textContaining('Mon, Wed, Fri'), findsWidgets);
      // Student-only user sees Apply card and no Tutor Desk switcher
      expect(find.byKey(const Key('find_tutors_apply_card')), findsOneWidget);
      expect(find.byKey(const Key('tutors_segment_bar')), findsNothing);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -320));
      await tester.pumpAndSettle();
      expect(find.text('Marcus Brody'), findsOneWidget);
    });

    testWidgets('Verified badge shows only for isVerified: true', (WidgetTester tester) async {
      final appState = AppState();
      appState.tutors = [
        const Person(
          id: 't_verified',
          displayName: 'Dr. Turing',
          isVerified: true,
          subjects: ['Computer Science'],
        ),
        const Person(
          id: 't_unverified',
          displayName: 'Novice Peer',
          isVerified: false,
          subjects: ['Mathematics'],
        ),
      ];

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: TutoringDirectoryScreen(),
          ),
        ),
      );

      // Only 1 verified badge rendered
      expect(find.byType(VerifiedBadge), findsOneWidget);
    });

    testWidgets('Filter chip filters tutors by subject', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: TutoringDirectoryScreen(),
          ),
        ),
      );

      expect(find.text('Sarah Chen'), findsOneWidget);

      final csFilter = find.text('#Computer Science').first;
      await tester.tap(csFilter);
      await tester.pumpAndSettle();

      expect(find.text('Sarah Chen'), findsOneWidget);
      expect(find.text('Marcus Brody'), findsNothing);
    });

    testWidgets('Request button triggers request bottom sheet', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      Person? requestedTutor;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: TutoringDirectoryScreen(
              onRequestTutor: (tutor) => requestedTutor = tutor,
            ),
          ),
        ),
      );

      final requestBtns = find.text('Request Tutoring');
      expect(requestBtns, findsWidgets);

      await tester.tap(requestBtns.first);
      await tester.pumpAndSettle();

      expect(requestedTutor, isNotNull);
      expect(requestedTutor?.displayName, equals('Sarah Chen'));
    });

    testWidgets('Request sheet lets student select supported duration and schedule shows',
        (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: TutoringDirectoryScreen(),
          ),
        ),
      );

      await tester.tap(find.text('Request Tutoring').first);
      await tester.pumpAndSettle();

      expect(find.textContaining('1 hr per session · Mon, Wed, Fri'), findsOneWidget);
      expect(find.text('Escrow Hold via GCash (1 hr @ ₱200/hr)'), findsOneWidget);
      expect(find.text('₱200.00'), findsOneWidget);
      expect(find.byKey(const Key('tutor_hourly_slot_list')), findsOneWidget);
      expect(find.byKey(const Key('hourly_slot_0')), findsOneWidget);

      await tester.tap(find.byKey(const Key('request_pay_Maya')));
      await tester.pump();
      expect(find.text('Escrow Hold via Maya (1 hr @ ₱200/hr)'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField).last,
        'Need help with Dijkstra algorithm runtime proof.',
      );
      final confirmBtn = find.text('Pay ₱200.00 via Maya & Confirm →');
      await tester.ensureVisible(confirmBtn);
      await tester.pumpAndSettle();
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(appState.sessions.first.durationMinutes, 60);
      expect(appState.sessions.first.totalAmount, 200.0);
    });

    testWidgets('Verified Tutor sees Find Tutors / My Tutor Desk switcher and can customize schedule & pricing',
        (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      final tutorUser = appState.currentUser!.copyWith(
        isTutor: true,
        isVerified: true,
        hourlyRate: 200.0,
        availableDays: const ['Mon', 'Wed', 'Fri'],
        availableWindow: '2:00 PM - 6:00 PM',
        supportedDurations: const [30, 45, 60],
      );
      appState.currentUser = tutorUser;

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: TutoringDirectoryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Segment bar visible & My Tutor Desk active by default
      expect(find.byKey(const Key('tutors_segment_bar')), findsOneWidget);
      expect(find.byKey(const Key('tutor_desk_schedule_card')), findsOneWidget);
      expect(find.text('₱200/hr'), findsOneWidget);
      expect(find.text('Mon, Wed, Fri'), findsOneWidget);

      // Open Customize modal sheet
      await tester.tap(find.byKey(const Key('tutor_desk_customize_btn')));
      await tester.pumpAndSettle();

      // Set custom coin rate to 240
      await tester.enterText(find.byKey(const Key('customize_rate_input')), '240');
      await tester.pump();
      expect(find.textContaining('₱204/hr (85%)'), findsOneWidget);

      // Toggle Saturday on
      final satBtn = find.byKey(const Key('customize_day_Sat'));
      await tester.ensureVisible(satBtn);
      await tester.tap(satBtn);
      await tester.pump();

      // Save customization
      final saveBtn = find.byKey(const Key('customize_save_btn'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(appState.currentUser!.hourlyRate, 240.0);
      expect(appState.currentUser!.availableDays, contains('Sat'));
      expect(appState.currentUser!.supportedDurations, equals([60]));
      expect(find.text('₱240/hr'), findsOneWidget);
      expect(find.text('Mon, Wed, Fri, Sat'), findsOneWidget);

      // Switch to Find Tutors segment
      await tester.tap(find.byKey(const Key('tutors_seg_find')));
      await tester.pumpAndSettle();
      expect(find.byType(TutorCard), findsWidgets);
    });

    testWidgets('Verified Tutor can Accept and Decline & Refund incoming requests on My Tutor Desk',
        (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);
      appState.currentUser = appState.currentUser!.copyWith(
        isTutor: true,
        isVerified: true,
        hourlyRate: 200.0,
      );
      appState.tutors.add(const Person(
        id: 'student_marco',
        displayName: 'Marco Santos',
        walletBalance: 100.0,
        pendingEscrow: 200.0,
      ));
      appState.sessions.insert(
        0,
        TutoringSession(
          id: 'req_accept_1',
          tutorId: appState.currentUser!.id,
          tutorName: appState.currentUser!.displayName,
          studentId: 'student_marco',
          studentName: 'Marco Santos',
          subject: 'Computer Science',
          description: 'Need help with Dijkstra trees.',
          scheduledAt: DateTime.now().add(const Duration(days: 1)),
          status: 'pending',
          durationMinutes: 60,
          hourlyRate: 200.0,
          feePercent: 15.0,
          totalAmount: 200.0,
          platformFee: 30.0,
          tutorPayout: 170.0,
          paymentStatus: 'held_in_escrow',
        ),
      );
      appState.sessions.insert(
        1,
        TutoringSession(
          id: 'req_decline_2',
          tutorId: appState.currentUser!.id,
          tutorName: appState.currentUser!.displayName,
          studentId: 'student_marco',
          studentName: 'Marco Santos',
          subject: 'Mathematics',
          description: 'Calculus quiz review.',
          scheduledAt: DateTime.now().add(const Duration(days: 2)),
          status: 'pending',
          durationMinutes: 60,
          hourlyRate: 200.0,
          feePercent: 15.0,
          totalAmount: 200.0,
          platformFee: 30.0,
          tutorPayout: 170.0,
          paymentStatus: 'held_in_escrow',
        ),
      );

      String? openedChatRoute;
      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            home: TutoringDirectoryScreen(
              onNavigate: (r) => openedChatRoute = r,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('tutors_desk_pending_badge')), findsOneWidget);
      expect(find.text('INCOMING REQUESTS (2)'), findsOneWidget);

      // Accept first request
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -360));
      await tester.pumpAndSettle();
      final acceptBtn = find.byKey(const Key('tutor_req_accept_req_accept_1'));
      await tester.tap(acceptBtn);
      await tester.pumpAndSettle();

      expect(appState.sessions.firstWhere((s) => s.id == 'req_accept_1').status, 'accepted');
      expect(find.byKey(const Key('tutor_req_chat_req_accept_1')), findsOneWidget);

      // Open chat from accepted request
      await tester.tap(find.byKey(const Key('tutor_req_chat_req_accept_1')));
      await tester.pump();
      expect(openedChatRoute, '/chat/req_accept_1');

      // Decline & Refund second request (now sorted to top as pending)
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 120));
      await tester.pumpAndSettle();
      final declineBtn = find.byKey(const Key('tutor_req_decline_req_decline_2'));
      await tester.tap(declineBtn);
      await tester.pumpAndSettle();

      final declinedSession = appState.sessions.firstWhere((s) => s.id == 'req_decline_2');
      expect(declinedSession.status, 'declined');
      expect(declinedSession.paymentStatus, 'refunded');
      expect(appState.tutors.firstWhere((t) => t.id == 'student_marco').walletBalance, 300.0);
    });

    testWidgets('My Tutor Desk renders in Dark Mode on 360px narrow screen without overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final appState = AppState(loadInitialSeed: true)..setDarkMode(true);
      appState.currentUser = appState.currentUser!.copyWith(
        isTutor: true,
        isVerified: true,
        hourlyRate: 0.0,
      );

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const TutoringDirectoryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Free volunteer'), findsOneWidget);
      expect(find.text('My Schedule & Pricing'), findsOneWidget);
      expect(find.byKey(const Key('tutor_desk_feedback_card')), findsOneWidget);
      expect(find.text('STUDENT FEEDBACK'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Bottom nav renders core module tabs with centered Ask and no Materials', (WidgetTester tester) async {
      final appState = AppState(loadInitialSeed: true);

      await tester.pumpWidget(
        AqentraScope(
          notifier: appState,
          child: const MaterialApp(
            home: TutoringDirectoryScreen(),
          ),
        ),
      );

      final bottomNav = find.byType(AqentraBottomNav);
      expect(bottomNav, findsOneWidget);
      expect(find.descendant(of: bottomNav, matching: find.text('Home')), findsOneWidget);
      expect(find.descendant(of: bottomNav, matching: find.text('Feed')), findsOneWidget);
      expect(find.descendant(of: bottomNav, matching: find.text('Ask')), findsOneWidget);
      expect(find.descendant(of: bottomNav, matching: find.text('Tutors')), findsOneWidget);
      expect(find.descendant(of: bottomNav, matching: find.text('Chats')), findsOneWidget);
      expect(find.descendant(of: bottomNav, matching: find.text('Materials')), findsNothing);
    });
  });
}
