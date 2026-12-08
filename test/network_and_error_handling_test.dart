import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aqentra/core/repositories/auth_repository.dart';
import 'package:aqentra/core/repositories/question_repository.dart';
import 'package:aqentra/core/services/app_error_mapper.dart';
import 'package:aqentra/core/services/network_service.dart';
import 'package:aqentra/core/widgets/network_status_widgets.dart';
import 'package:aqentra/features/feed/feed_screen.dart';
import 'package:aqentra/features/home/widgets/top_up_dialog.dart';
import 'package:aqentra/features/questions/question_detail_screen.dart';
import 'package:aqentra/features/splash/splash_screen.dart';
import 'package:aqentra/models/person_model.dart';
import 'package:aqentra/models/question_model.dart';
import 'package:aqentra/state/app_state.dart';

class _FakeOfflineQuestionRepo extends QuestionRepository {
  bool shouldFail = true;

  @override
  bool get isConnected => true;

  @override
  Future<List<Question>> fetchQuestions({
    String? subject,
    String? query,
    bool rethrowOnError = false,
  }) async {
    if (shouldFail) {
      if (rethrowOnError) {
        throw Exception('SocketException: Failed host lookup: supabase.co');
      }
      return [];
    }
    return [
      Question(
        id: 'q_live_1',
        authorId: 'u_1',
        authorName: 'Sarah Chen',
        subject: 'CS 101',
        title: 'Binary search tree balancing?',
        body: 'How do rotations maintain AVL height invariants?',
        createdAt: DateTime(2026, 12, 1),
      ),
    ];
  }
}

class _FakeFlakyAuthRepo extends AuthRepository {
  bool shouldFail = true;

  @override
  bool get isConnected => true;

  @override
  Future<Person?> fetchProfile(
    String userId, {
    bool rethrowOnError = false,
  }) async {
    if (shouldFail) {
      if (rethrowOnError) {
        throw TimeoutException('Profile fetch timed out');
      }
      return null;
    }
    return Person(
      id: userId,
      firstName: 'Alex',
      lastName: 'Rivera',
      displayName: 'Alex Rivera',
      email: 'a.rivera.551204@umindanao.edu.ph',
      setupComplete: true,
    );
  }
}

void main() {
  group('Error Handling & Network Loss Resilience Tests', () {
    test('AppErrorMapper translates socket, timeout, auth, and RLS errors cleanly', () {
      expect(
        AppErrorMapper.isNetworkError(
          Exception('ClientException with SocketException: Failed host lookup'),
        ),
        isTrue,
      );
      expect(
        AppErrorMapper.friendlyMessage(
          Exception('ClientException with SocketException: Failed host lookup'),
        ),
        AppErrorMapper.offlineMessage,
      );
      expect(
        AppErrorMapper.friendlyMessage(TimeoutException('Request timed out')),
        AppErrorMapper.timeoutMessage,
      );
      expect(
        AppErrorMapper.friendlyMessage(
          const AuthException('Invalid login credentials'),
        ),
        'Incorrect UM email or password.',
      );
      expect(
        AppErrorMapper.friendlyMessage(
          const PostgrestException(
            message: 'new row violates row-level security policy',
            code: '42501',
          ),
        ),
        'You do not have permission to perform this action.',
      );
    });

    test('Offline sync failure preserves cached questions instead of wiping them', () async {
      final fakeQuestionRepo = _FakeOfflineQuestionRepo()..shouldFail = true;
      final state = AppState(
        loadInitialSeed: true,
        questionRepository: fakeQuestionRepo,
        enableAutoReconnect: false,
      );

      final cachedCount = state.questions.length;
      expect(cachedCount, greaterThan(0));

      await state.syncWithSupabase();

      expect(state.isOffline, isTrue);
      expect(state.syncError, AppErrorMapper.offlineMessage);
      expect(state.questions.length, cachedCount);
    });

    testWidgets(
      'Full-screen AqentraNetworkLossScreen shows loading state and recovers on retry',
      (WidgetTester tester) async {
        var online = false;
        final completer = Completer<bool>();

        final state = AppState(
          networkService: NetworkService(
            probeOverride: () => online ? completer.future : Future.value(false),
          ),
          enableAutoReconnect: false,
        );
        state.currentUser = const Person(
          id: 'u_alex',
          displayName: 'Alex Rivera',
          setupComplete: true,
        );
        state.currentUserId = 'u_alex';
        state.isOffline = true;
        state.syncError = AppErrorMapper.offlineMessage;

        await tester.pumpWidget(
          AqentraScope(
            notifier: state,
            child: MaterialApp(
              builder: (context, child) => AqentraConnectivityShell(
                child: child ?? const SizedBox.shrink(),
              ),
              home: const Scaffold(body: Text('Campus Home Content')),
            ),
          ),
        );

        expect(find.byKey(const Key('network_loss_screen')), findsOneWidget);
        expect(find.text('Connection Lost'), findsOneWidget);
        expect(find.text('Campus Home Content'), findsNothing);

        online = true;
        await tester.tap(find.byKey(const Key('network_retry_button')));
        await tester.pump();

        expect(find.text('Reconnecting to Aqentra…'), findsOneWidget);
        expect(find.byKey(const Key('network_reconnecting_spinner')), findsOneWidget);

        completer.complete(true);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('network_loss_screen')), findsNothing);
        expect(find.text('Campus Home Content'), findsOneWidget);
      },
    );

    testWidgets(
      'In-app offline banner keeps cached data visible and shows reconnected confirmation',
      (WidgetTester tester) async {
        var online = false;
        final state = AppState(
          loadInitialSeed: true,
          networkService: NetworkService(
            probeOverride: () async => online,
          ),
          enableAutoReconnect: false,
        );
        state.isOffline = true;

        await tester.pumpWidget(
          AqentraScope(
            notifier: state,
            child: MaterialApp(
              builder: (context, child) => AqentraConnectivityShell(
                child: child ?? const SizedBox.shrink(),
              ),
              home: const FeedScreen(),
            ),
          ),
        );

        expect(find.byKey(const Key('global_offline_banner')), findsOneWidget);
        expect(find.textContaining('Showing saved campus data'), findsOneWidget);

        online = true;
        await tester.tap(find.byKey(const Key('global_offline_retry_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('global_offline_banner')), findsNothing);
        expect(find.byKey(const Key('global_reconnected_banner')), findsOneWidget);
      },
    );

    testWidgets(
      'Background write error surfaces dismissible global_action_error_banner',
      (WidgetTester tester) async {
        final state = AppState(loadInitialSeed: true, enableAutoReconnect: false);

        await tester.pumpWidget(
          AqentraScope(
            notifier: state,
            child: MaterialApp(
              builder: (context, child) => AqentraConnectivityShell(
                child: child ?? const SizedBox.shrink(),
              ),
              home: const Scaffold(body: Text('Feed Body')),
            ),
          ),
        );

        state.reportBackendWriteError(
          Exception('SocketException: Network is unreachable'),
          actionLabel: 'Question post',
        );
        await tester.pump();

        expect(find.byKey(const Key('global_action_error_banner')), findsOneWidget);
        expect(find.textContaining('Question post failed to sync'), findsOneWidget);
      },
    );

    testWidgets(
      'SplashScreen holds signed-in user on NetworkLossScreen during offline startup instead of kicking to /login',
      (WidgetTester tester) async {
        final flakyAuth = _FakeFlakyAuthRepo()..shouldFail = true;
        var networkRestored = false;
        String? routedTo;

        final state = AppState(
          authRepository: flakyAuth,
          networkService: NetworkService(
            probeOverride: () async => networkRestored,
          ),
          enableAutoReconnect: false,
        );
        state.currentUserId = 'u_alex';

        await tester.pumpWidget(
          AqentraScope(
            notifier: state,
            child: MaterialApp(
              home: SplashScreen(
                animationDuration: const Duration(milliseconds: 50),
                totalDelay: const Duration(milliseconds: 60),
                onNavigate: (r) => routedTo = r,
              ),
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump();

        expect(routedTo, isNull);
        expect(find.byKey(const Key('network_loss_screen')), findsOneWidget);

        flakyAuth.shouldFail = false;
        networkRestored = true;
        await tester.tap(find.byKey(const Key('network_retry_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(routedTo, '/home');
      },
    );

    testWidgets(
      'TopUpDialog keeps dialog open and shows inline topup_error_banner on failure',
      (WidgetTester tester) async {
        final state = AppState(enableAutoReconnect: false); // no signed-in user

        await tester.pumpWidget(
          AqentraScope(
            notifier: state,
            child: const MaterialApp(
              home: Scaffold(body: TopUpDialog()),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('confirm_topup_button')));
        await tester.pump();

        expect(find.byKey(const Key('topup_error_banner')), findsOneWidget);
      },
    );

    testWidgets(
      'Edit Question dialog shows inline validation error for short title/body instead of failing silently',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 1920);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final state = AppState(loadInitialSeed: true, enableAutoReconnect: false);
        state.currentUserId = 'user_alex';

        await tester.pumpWidget(
          AqentraScope(
            notifier: state,
            child: const MaterialApp(
              home: QuestionDetailScreen(questionId: 'q_dijkstra'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.more_vert_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit Question'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byKey(const Key('edit_question_title_field')), 'Short');
        await tester.enterText(find.byKey(const Key('edit_question_body_field')), 'Too short');
        await tester.tap(find.byKey(const Key('save_edit_question_button')));
        await tester.pump();

        expect(find.text('Title must be at least 10 characters'), findsOneWidget);
        expect(find.text('Description must be at least 20 characters'), findsOneWidget);
      },
    );

    test('PostgrestException is not treated as network loss and does not trigger offline/reconnecting state', () {
      expect(
        AppErrorMapper.isNetworkError(
          const PostgrestException(
            message: 'connection closed or schema mismatch on secondary query',
            code: '42703',
          ),
        ),
        isFalse,
      );
    });

    test('Wallet safeguards block top-up arbitrage, unverified tutors, <100 PHP, and duplicate pending withdrawals', () {
      final state = AppState(loadInitialSeed: true, enableAutoReconnect: false);
      // 1. Student cannot withdraw topped-up booking coins
      state.currentUser = state.currentUser!.copyWith(
        isTutor: false,
        isVerified: false,
        walletBalance: 500.0,
        withdrawableBalance: 0.0,
      );
      expect(state.requestTutorWithdrawal(100.0), isFalse);
      expect(state.errorMessage, contains('Only verified tutors'));

      // 2. Verified tutor cannot withdraw topped-up walletBalance if withdrawableBalance is 0
      state.currentUser = state.currentUser!.copyWith(
        isTutor: true,
        isVerified: true,
        walletBalance: 500.0,
        withdrawableBalance: 0.0,
      );
      state.topUpCoins(500, bonusPoints: 150);
      expect(state.currentUser!.walletBalance, 1000.0);
      expect(state.currentUser!.withdrawableBalance, 0.0);
      expect(state.requestTutorWithdrawal(100.0), isFalse);
      expect(state.errorMessage, contains('Top-up coins cannot be withdrawn'));

      // 3. Minimum withdrawal is 100 PHP
      state.currentUser = state.currentUser!.copyWith(withdrawableBalance: 300.0);
      expect(state.requestTutorWithdrawal(50.0), isFalse);
      expect(state.errorMessage, contains('Minimum withdrawal is ₱100'));

      // 4. Valid withdrawal succeeds and blocks duplicate pending request
      expect(state.requestTutorWithdrawal(150.0, account: 'GCash'), isTrue);
      expect(state.currentUser!.withdrawableBalance, 150.0);
      expect(state.requestTutorWithdrawal(100.0, account: 'GCash'), isFalse);
      expect(state.errorMessage, contains('already have a pending withdrawal'));

      // 5. Rejecting withdrawal refunds back to withdrawableBalance
      final txId = state.pendingWithdrawals.first.id;
      state.currentUser = state.currentUser!.copyWith(isAdmin: true);
      expect(state.rejectWithdrawal(txId), isTrue);
      expect(state.currentUser!.withdrawableBalance, 300.0);
    });
  });
}
