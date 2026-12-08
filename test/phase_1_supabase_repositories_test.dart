import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/core/repositories/auth_repository.dart';
import 'package:aqentra/core/repositories/question_repository.dart';
import 'package:aqentra/core/repositories/tutoring_repository.dart';
import 'package:aqentra/core/repositories/resource_repository.dart';
import 'package:aqentra/core/repositories/notification_repository.dart';
import 'package:aqentra/state/app_state.dart';

void main() {
  group('Phase 1 — Supabase Repositories & Cloud Architecture Tests', () {
    test('Repositories handle disconnected offline state gracefully', () async {
      final authRepo = AuthRepository(client: null);
      final questionRepo = QuestionRepository(client: null);
      final tutoringRepo = TutoringRepository(client: null);
      final resourceRepo = ResourceRepository(client: null);
      final notificationRepo = NotificationRepository(client: null);

      expect(authRepo.isConnected, isFalse);
      expect(questionRepo.isConnected, isFalse);
      expect(tutoringRepo.isConnected, isFalse);
      expect(resourceRepo.isConnected, isFalse);
      expect(notificationRepo.isConnected, isFalse);

      expect(await authRepo.signIn(email: 'a@b.com', password: '123'), isNull);
      expect(await authRepo.signUp(email: 'a@b.com', password: '123', displayName: 'A'), isNull);
      expect(await authRepo.fetchProfile('user_test'), isNull);

      expect(await questionRepo.fetchQuestions(), isEmpty);
      expect(await questionRepo.fetchAnswers('q_test'), isEmpty);
      expect(await questionRepo.createQuestion(
        title: 'T',
        body: 'B',
        subject: 'Math',
        authorId: 'u1',
      ), isNull);
      expect(await questionRepo.toggleQuestionLike('q1', 'u1'), isFalse);

      expect(await tutoringRepo.fetchTutors(), isEmpty);
      expect(await tutoringRepo.fetchUserSessions('u1'), isEmpty);
      expect(await tutoringRepo.fetchChatMessages('s1'), isEmpty);

      expect(await resourceRepo.fetchResources(), isEmpty);
      expect(await notificationRepo.fetchNotifications('u1'), isEmpty);
    });

    test('AuthRepository validates email format and @umindanao.edu.ph campus domain', () {
      expect(AuthRepository.isValidEmailFormat('a.rivera.551204@umindanao.edu.ph'), isTrue);
      expect(AuthRepository.isValidEmailFormat('  user@gmail.com  '), isTrue);
      expect(AuthRepository.isValidEmailFormat('not-an-email'), isFalse);
      expect(AuthRepository.isValidEmailFormat('missing@domain'), isFalse);
      expect(AuthRepository.isValidEmailFormat('has space@umindanao.edu.ph'), isFalse);

      expect(AuthRepository.isUmindanaoEmail('a.rivera.551204@umindanao.edu.ph'), isTrue);
      expect(AuthRepository.isUmindanaoEmail('  A.RIVERA@UMINDANAO.EDU.PH '), isTrue);
      expect(AuthRepository.isUmindanaoEmail('@umindanao.edu.ph'), isFalse);
      expect(AuthRepository.isUmindanaoEmail('user@gmail.com'), isFalse);
      expect(AuthRepository.isUmindanaoEmail('user@sub.umindanao.edu.ph'), isFalse);
      expect(AuthRepository.isUmindanaoEmail('user@campus.edu'), isFalse);
    });

    test('AppState offline auth helpers handle verifyEmailCode, sendPasswordReset, resendVerificationCode, and signInWithGoogle', () async {
      final state = AppState(authRepository: AuthRepository(client: null))
        ..pendingVerificationEmail = 'a.rivera.551204@umindanao.edu.ph';

      // verifyEmailCode rejects malformed and demo invalid code 000000
      expect(
        await state.verifyEmailCode(email: 'a.rivera.551204@umindanao.edu.ph', code: '123'),
        isFalse,
      );
      expect(state.errorMessage, isNotNull);

      expect(
        await state.verifyEmailCode(email: 'a.rivera.551204@umindanao.edu.ph', code: '000000'),
        isFalse,
      );
      expect(state.errorMessage, equals('Invalid confirmation code. Please try again.'));
      expect(state.pendingVerificationEmail, isNotNull);

      // Valid 6-digit code clears pendingVerificationEmail
      expect(
        await state.verifyEmailCode(email: 'a.rivera.551204@umindanao.edu.ph', code: '551204'),
        isTrue,
      );
      expect(state.pendingVerificationEmail, isNull);
      expect(state.errorMessage, isNull);

      // sendPasswordReset rejects non-UM email and accepts UM email
      expect(await state.sendPasswordReset('user@gmail.com'), isFalse);
      expect(state.errorMessage, contains('@umindanao.edu.ph'));
      expect(await state.sendPasswordReset('a.rivera.551204@umindanao.edu.ph'), isTrue);
      expect(state.errorMessage, isNull);

      // resendVerificationCode rejects non-UM email and accepts UM email
      expect(await state.resendVerificationCode('user@gmail.com'), isFalse);
      expect(await state.resendVerificationCode('a.rivera.551204@umindanao.edu.ph'), isTrue);

      // signInWithGoogle offline loads demo user
      expect(await state.signInWithGoogle(), isTrue);
      expect(state.currentUserId, isNotNull);
      expect(state.currentUser, isNotNull);
    });

    test('AppState properly instantiates repositories and maintains local state', () {
      final state = AppState(loadInitialSeed: true);

      expect(state.authRepo, isNotNull);
      expect(state.questionRepo, isNotNull);
      expect(state.tutoringRepo, isNotNull);
      expect(state.resourceRepo, isNotNull);
      expect(state.notificationRepo, isNotNull);

      final initialXp = state.currentUser?.xp ?? 0;
      final initialCount = state.questions.length;

      state.addQuestion(
        subject: 'Computer Science',
        title: 'What is an ACID transaction?',
        body: 'Looking for a clear explanation of Atomicity, Consistency, Isolation, and Durability.',
      );

      expect(state.questions.length, equals(initialCount + 1));
      expect(state.questions.first.title, equals('What is an ACID transaction?'));
      expect(state.currentUser?.xp, equals(initialXp + 15));
    });

    test('AppState answer, like, and notification actions operate optimistically', () {
      final state = AppState(loadInitialSeed: true);
      final targetQ = state.questions.first;
      final initiallyLiked = targetQ.isLiked;
      final initialLikes = targetQ.likeCount;

      state.toggleLikeQuestion(targetQ.id);
      expect(state.questions.first.isLiked, equals(!initiallyLiked));
      expect(
        state.questions.first.likeCount,
        equals(initiallyLiked ? initialLikes - 1 : initialLikes + 1),
      );

      state.toggleLikeQuestion(targetQ.id);
      expect(state.questions.first.isLiked, equals(initiallyLiked));
      expect(state.questions.first.likeCount, equals(initialLikes));

      final initialAnswers = state.answers.length;
      state.addAnswer(
        questionId: targetQ.id,
        body: 'An ACID transaction guarantees Atomicity, Consistency, Isolation, and Durability.',
      );
      expect(state.answers.length, equals(initialAnswers + 1));
    });
  });
}
