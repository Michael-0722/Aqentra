import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import '../models/admin_model.dart';
import '../models/answer_model.dart';
import '../models/chat_message_model.dart';
import '../models/notification_model.dart';
import '../models/person_model.dart';
import '../models/question_model.dart';
import '../models/resource_model.dart';
import '../models/tutoring_model.dart';
import '../models/wallet_transaction_model.dart';
import '../models/shop_item_model.dart';
import '../models/achievement_model.dart';
import '../core/config/supabase_config.dart';
import '../core/constants/app_constants.dart';
import '../core/repositories/admin_repository.dart';
import '../core/repositories/auth_repository.dart';
import '../core/repositories/question_repository.dart';
import '../core/repositories/tutoring_repository.dart';
import '../core/repositories/resource_repository.dart';
import '../core/repositories/notification_repository.dart';
import '../core/repositories/wallet_repository.dart';
import '../core/services/app_error_mapper.dart';
import '../core/services/network_service.dart';
import '../core/services/supabase_service.dart';
import 'seed_data.dart';

/// Central state management for Aqentra using native InheritedNotifier.
/// No third-party provider required.
class AppState extends ChangeNotifier {
  String? currentUserId;
  Person? currentUser;
  String? pendingVerificationEmail;
  String? _pendingSignupPassword;
  bool isLoading = false;
  bool isSyncing = false;
  bool isOffline = false;
  bool justReconnected = false;
  String? errorMessage;
  String? syncError;
  String? actionErrorMessage;
  List<Question> questions = [];
  List<Answer> answers = [];
  List<AnswerReply> answerReplies = [];
  List<Person> tutors = [];
  List<TutoringSession> sessions = [];
  List<TutoringSession> get tutoringSessions => sessions;
  List<StudyResource> resources = [];
  List<AppNotification> notifications = [];
  List<ChatMessage> chatMessages = [];
  final Map<String, Set<String>> _typingUsersBySession = {};
  final Map<String, Set<String>> _onlineUsersBySession = {};
  List<TutorApplication> tutorApplications = [];
  List<ReportItem> reports = [];
  List<Person> _adminUsers = [];
  List<Person> get allUsers => _adminUsers.isNotEmpty
      ? _adminUsers
      : <Person>[
          if (currentUser != null) currentUser!,
          ...tutors.where((t) => t.id != currentUser?.id),
        ];
  double platformFeePercent = 15.0;
  List<WalletTransaction> transactions = [];
  List<ShopItem> shopItems = [];
  List<String> userInventory = [];
  List<Achievement> achievements = [];
  int _idCounter = 0;
  int navIndex = 0;
  bool isDarkMode = false;

  int get coinsBalance => (currentUser?.walletBalance ?? 0.0).round();
  int get campusPointsBalance => currentUser?.campusPoints ?? 0;
  int get unreadAchievementsCount => achievements.where((a) => a.canClaim).length;

  bool hasSeenOnboarding = false;
  Future<void>? _syncInFlight;
  Timer? _reconnectTimer;
  Timer? _reconnectedBannerTimer;
  final Set<String> _viewedQuestionIds = {};
  final Duration syncTimeout;
  final bool enableAutoReconnect;

  bool get hasLoadedAnyData =>
      questions.isNotEmpty ||
      tutors.isNotEmpty ||
      resources.isNotEmpty ||
      sessions.isNotEmpty ||
      tutorApplications.isNotEmpty ||
      reports.isNotEmpty;

  late final AuthRepository authRepo;
  late final QuestionRepository questionRepo;
  late final TutoringRepository tutoringRepo;
  late final ResourceRepository resourceRepo;
  late final NotificationRepository notificationRepo;
  late final WalletRepository walletRepo;
  late final AdminRepository adminRepo;
  late final NetworkService networkService;

  AppState({
    bool loadInitialSeed = false,
    AuthRepository? authRepository,
    QuestionRepository? questionRepository,
    TutoringRepository? tutoringRepository,
    ResourceRepository? resourceRepository,
    NotificationRepository? notificationRepository,
    WalletRepository? walletRepository,
    AdminRepository? adminRepository,
    NetworkService? networkService,
    this.syncTimeout = const Duration(seconds: 20),
    bool? enableAutoReconnect,
  }) : enableAutoReconnect =
            enableAutoReconnect ?? (SupabaseService.client != null) {
    authRepo = authRepository ?? AuthRepository();
    questionRepo = questionRepository ?? QuestionRepository();
    tutoringRepo = tutoringRepository ?? TutoringRepository();
    resourceRepo = resourceRepository ?? ResourceRepository();
    notificationRepo = notificationRepository ?? NotificationRepository();
    walletRepo = walletRepository ?? WalletRepository();
    adminRepo = adminRepository ?? AdminRepository();
    this.networkService = networkService ?? NetworkService();

    if (loadInitialSeed) {
      loadSeedData();
    } else {
      // Load static app catalog definitions (Shop & Milestone rules) without mock user data.
      shopItems = List.from(SeedData.shopItems);
      achievements = SeedData.achievements
          .map((a) => a.copyWith(currentProgress: 0, isClaimed: false))
          .toList();
    }
    if (SupabaseConfig.isConfigured) {
      syncWithSupabase();
    }
  }

  String _uniqueId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${++_idCounter}';

  double _roundCurrency(double value) => (value * 100).roundToDouble() / 100;

  void _updatePerson(String userId, Person Function(Person) transform) {
    if (currentUser?.id == userId) {
      currentUser = transform(currentUser!);
    }
    final idx = tutors.indexWhere((t) => t.id == userId);
    if (idx != -1) {
      tutors[idx] = transform(tutors[idx]);
    }
  }

  bool get _hasConnectedBackend =>
      authRepo.isConnected ||
      questionRepo.isConnected ||
      tutoringRepo.isConnected ||
      resourceRepo.isConnected ||
      walletRepo.isConnected ||
      adminRepo.isConnected ||
      SupabaseService.client != null;

  Future<void> refresh() async {
    if (_hasConnectedBackend) {
      await syncWithSupabase(force: true);
    } else if (!SupabaseConfig.isConfigured) {
      loadSeedData();
    }
  }

  Future<void> syncWithSupabase({bool force = false}) async {
    if (!_hasConnectedBackend) {
      return;
    }
    if (force && _syncInFlight != null) {
      await _syncInFlight;
    }
    return _syncInFlight ??= _runSyncWithSupabase().whenComplete(() {
      _syncInFlight = null;
    });
  }

  /// Manually or automatically verifies reachability and re-syncs data.
  Future<bool> retryConnection() async {
    isSyncing = true;
    syncError = null;
    errorMessage = null;
    notifyListeners();

    final reachable = await networkService.checkReachability();
    if (!reachable) {
      isOffline = true;
      isSyncing = false;
      syncError = AppErrorMapper.offlineMessage;
      if (enableAutoReconnect) {
        _scheduleAutoReconnect();
      }
      notifyListeners();
      return false;
    }

    if (_hasConnectedBackend) {
      await syncWithSupabase(force: true);
      return !isOffline && syncError == null;
    }

    final wasOffline = isOffline;
    isOffline = false;
    isSyncing = false;
    syncError = null;
    _cancelAutoReconnect();
    if (wasOffline) {
      _markJustReconnected();
    }
    notifyListeners();
    return true;
  }

  void _scheduleAutoReconnect() {
    if (_reconnectTimer?.isActive == true) return;
    _reconnectTimer = Timer.periodic(const Duration(seconds: 6), (_) async {
      if (!isOffline || isSyncing) return;
      final ok = await networkService.checkReachability();
      if (ok) {
        await syncWithSupabase();
      }
    });
  }

  void _cancelAutoReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  void _markJustReconnected() {
    justReconnected = true;
    _reconnectedBannerTimer?.cancel();
    if (enableAutoReconnect) {
      _reconnectedBannerTimer = Timer(const Duration(seconds: 3), () {
        justReconnected = false;
        notifyListeners();
      });
    }
  }

  void dismissReconnectedNotice() {
    if (justReconnected) {
      _reconnectedBannerTimer?.cancel();
      justReconnected = false;
      notifyListeners();
    }
  }

  void clearActionError() {
    if (actionErrorMessage != null) {
      actionErrorMessage = null;
      notifyListeners();
    }
  }

  void reportBackendWriteError(Object error, {String actionLabel = 'Action'}) {
    if (AppErrorMapper.isNetworkError(error)) {
      isOffline = true;
      syncError ??= AppErrorMapper.friendlyMessage(error);
      if (enableAutoReconnect) {
        _scheduleAutoReconnect();
      }
    }
    actionErrorMessage =
        '$actionLabel failed to sync: ${AppErrorMapper.friendlyMessage(error)}';
    notifyListeners();
  }

  Future<void> _runSyncWithSupabase() async {
    isSyncing = true;
    syncError = null;
    notifyListeners();

    try {
      await (() async {
        final authUser = authRepo.currentAuthUser;
        if (authUser != null) {
          currentUserId ??= authUser.id;
          currentUser ??= await authRepo.fetchProfile(
            authUser.id,
            rethrowOnError: true,
          );
        }

        final uid = currentUserId;
        final isAdmin = currentUser?.isAdmin == true;

        // Isolate non-network PostgREST/RLS errors per query so a single
        // secondary table issue doesn't abort the entire sync or falsely
        // trigger an offline/reconnecting state.
        Future<T> guardSecondary<T>(
          Future<T> Function() run,
          T fallback,
        ) async {
          try {
            return await run();
          } catch (e) {
            if (AppErrorMapper.isNetworkError(e)) rethrow;
            return fallback;
          }
        }

        final results = await Future.wait<dynamic>([
          questionRepo.fetchQuestions(rethrowOnError: true),
          tutoringRepo.fetchTutors(rethrowOnError: true),
          guardSecondary(
            () => resourceRepo.fetchResources(rethrowOnError: true),
            resources,
          ),
          guardSecondary(
            () => walletRepo.fetchPlatformFeePercent(rethrowOnError: true),
            null,
          ),
          if (uid != null)
            guardSecondary(
              () => tutoringRepo.fetchUserSessions(uid, rethrowOnError: true),
              sessions,
            ),
          if (uid != null)
            guardSecondary(
              () => walletRepo.fetchTransactions(
                userId: isAdmin ? null : uid,
                rethrowOnError: true,
              ),
              transactions,
            ),
          if (isAdmin)
            guardSecondary(
              () => adminRepo.fetchTutorApplications(rethrowOnError: true),
              tutorApplications,
            ),
          if (isAdmin)
            guardSecondary(
              () => adminRepo.fetchReports(rethrowOnError: true),
              reports,
            ),
          if (isAdmin)
            guardSecondary(
              () => adminRepo.fetchAllUsers(rethrowOnError: true),
              _adminUsers,
            ),
        ]);

        questions = results[0] as List<Question>;
        tutors = results[1] as List<Person>;
        resources = results[2] as List<StudyResource>;

        final fetchedFee = results[3] as double?;
        if (fetchedFee != null) {
          platformFeePercent = fetchedFee;
        }
        var idx = 4;
        if (uid != null) {
          sessions = results[idx++] as List<TutoringSession>;
          transactions = results[idx++] as List<WalletTransaction>;
        }
        if (isAdmin) {
          tutorApplications = results[idx++] as List<TutorApplication>;
          reports = results[idx++] as List<ReportItem>;
          _adminUsers = results[idx++] as List<Person>;
        }
      })().timeout(syncTimeout);

      final wasOffline = isOffline;
      isOffline = false;
      isSyncing = false;
      syncError = null;
      _cancelAutoReconnect();
      if (wasOffline) {
        _markJustReconnected();
      }
      notifyListeners();
    } catch (e) {
      final networkDown = AppErrorMapper.isNetworkError(e);
      if (networkDown) {
        isOffline = true;
        if (enableAutoReconnect) {
          _scheduleAutoReconnect();
        }
      }
      syncError = AppErrorMapper.friendlyMessage(
        e,
        fallback: 'Unable to load latest campus data. Tap Retry to reconnect.',
      );
      isSyncing = false;
      notifyListeners();
    }
  }

  void loadSeedData() {
    currentUser = SeedData.currentUser;
    currentUserId = SeedData.currentUser.id;
    questions = List.from(SeedData.questions);
    answers = List.from(SeedData.answers);
    answerReplies = List.from(SeedData.answerReplies);
    tutors = List.from(SeedData.tutors);
    sessions = List.from(SeedData.sessions);
    resources = List.from(SeedData.resources);
    notifications = List.from(SeedData.notifications);
    chatMessages = List.from(SeedData.chatMessages);
    tutorApplications = List.from(SeedData.tutorApplications);
    reports = List.from(SeedData.reports);
    platformFeePercent = SeedData.platformFeePercent;
    transactions = List.from(SeedData.transactions);
    shopItems = List.from(SeedData.shopItems);
    achievements = List.from(SeedData.achievements);
    notifyListeners();
  }

  bool topUpCoins(
    int amount, {
    int bonusPoints = 0,
    String method = 'GCash',
  }) {
    final ok = topUpWallet(amount.toDouble(), method: method);
    if (ok && bonusPoints > 0 && currentUser != null) {
      _updatePerson(
        currentUser!.id,
        (p) => p.copyWith(campusPoints: p.campusPoints + bonusPoints),
      );
      notifyListeners();
    }
    return ok;
  }

  bool buyShopItem(ShopItem item, {bool useCoins = false}) {
    if (currentUser == null) {
      setError('Sign in required to purchase items.');
      return false;
    }
    if (useCoins) {
      if (coinsBalance < item.costCoins) {
        setError('Insufficient Study Coins. Need ${item.costCoins} coins, have $coinsBalance coins.');
        return false;
      }
      _updatePerson(
        currentUser!.id,
        (p) => p.copyWith(
          walletBalance: _roundCurrency(p.walletBalance - item.costCoins),
          equippedCosmetic: item.category == ShopCategory.cosmetic ? item.id : p.equippedCosmetic,
        ),
      );
      transactions.insert(
        0,
        WalletTransaction(
          id: _uniqueId('tx'),
          userId: currentUser!.id,
          type: 'shop_purchase',
          amount: -item.costCoins.toDouble(),
          description: 'Purchased ${item.name} in Campus Shop',
          status: 'completed',
          createdAt: DateTime.now(),
        ),
      );
    } else {
      if (campusPointsBalance < item.costCoins) {
        setError('Insufficient Campus Points. Need ${item.costCoins} pts, have $campusPointsBalance pts.');
        return false;
      }

      _updatePerson(
        currentUser!.id,
        (p) => p.copyWith(
          campusPoints: p.campusPoints - item.costCoins,
          equippedCosmetic: item.category == ShopCategory.cosmetic ? item.id : p.equippedCosmetic,
        ),
      );
    }

    userInventory.add(item.id);

    errorMessage = null;
    notifyListeners();
    return true;
  }

  void equipCosmetic(String? itemId) {
    if (currentUser == null) return;
    if (itemId != null && !userInventory.contains(itemId)) return;
    final next = currentUser!.equippedCosmetic == itemId ? null : itemId;
    currentUser = Person(
      id: currentUser!.id,
      displayName: currentUser!.displayName,
      email: currentUser!.email,
      avatarUrl: currentUser!.avatarUrl,
      academicLevel: currentUser!.academicLevel,
      subjects: currentUser!.subjects,
      schoolName: currentUser!.schoolName,
      bio: currentUser!.bio,
      isTutor: currentUser!.isTutor,
      isVerified: currentUser!.isVerified,
      isAdmin: currentUser!.isAdmin,
      isTutorPending: currentUser!.isTutorPending,
      isOnline: currentUser!.isOnline,
      xp: currentUser!.xp,
      streak: currentUser!.streak,
      rating: currentUser!.rating,
      sessionCount: currentUser!.sessionCount,
      setupComplete: currentUser!.setupComplete,
      hourlyRate: currentUser!.hourlyRate,
      walletBalance: currentUser!.walletBalance,
      pendingEscrow: currentUser!.pendingEscrow,
      campusPoints: currentUser!.campusPoints,
      equippedCosmetic: next,
      availableDays: currentUser!.availableDays,
      availableWindow: currentUser!.availableWindow,
      supportedDurations: currentUser!.supportedDurations,
      createdAt: currentUser!.createdAt,
    );
    notifyListeners();
  }

  bool claimAchievement(String achievementId) {
    if (currentUser == null) return false;
    final idx = achievements.indexWhere((a) => a.id == achievementId);
    if (idx == -1) return false;
    final ach = achievements[idx];
    if (!ach.canClaim) return false;

    achievements[idx] = ach.copyWith(isClaimed: true);

    _updatePerson(
      currentUser!.id,
      (p) => p.copyWith(
        xp: p.xp + ach.rewardXp,
        campusPoints: p.campusPoints + ach.rewardCoins,
      ),
    );

    notifyListeners();
    return true;
  }

  List<WalletTransaction> get currentUserTransactions =>
      transactions.where((t) => t.userId == currentUserId).toList();

  List<WalletTransaction> get pendingWithdrawals =>
      transactions.where((t) => t.type == 'withdrawal' && t.status == 'pending').toList();

  double get totalPlatformFeesCollected => transactions
      .where((t) => t.type == 'platform_fee' && t.status == 'completed')
      .fold(0.0, (sum, t) => _roundCurrency(sum + t.amount));

  int get unreadNotificationCount =>
      notifications.where((n) => !n.isRead && n.recipientId == currentUserId).length;

  int get unreadChatCount {
    final userSessionIds = sessions
        .where((s) => s.studentId == currentUserId || s.tutorId == currentUserId)
        .map((s) => s.id)
        .toSet();
    return chatMessages
        .where((m) => userSessionIds.contains(m.sessionId) && m.senderId != currentUserId)
        .length;
  }

  List<TutoringSession> get userSessions {
    return sessions
        .where((s) => s.studentId == currentUserId || s.tutorId == currentUserId)
        .toList();
  }

  ChatMessage? getLastMessageForSession(String sessionId) {
    final msgs = chatMessages.where((m) => m.sessionId == sessionId).toList();
    if (msgs.isEmpty) return null;
    return msgs.last;
  }

  int getUnreadCountForSession(String sessionId) {
    return chatMessages
        .where((m) => m.sessionId == sessionId && m.senderId != currentUserId)
        .length;
  }

  void setNavIndex(int index) {
    if (navIndex != index) {
      navIndex = index;
      notifyListeners();
    }
  }

  void toggleDarkMode() {
    isDarkMode = !isDarkMode;
    notifyListeners();
  }

  void setDarkMode(bool val) {
    if (isDarkMode != val) {
      isDarkMode = val;
      notifyListeners();
    }
  }

  void setLoading(bool loading) {
    isLoading = loading;
    notifyListeners();
  }

  void setError(String? error) {
    errorMessage = error;
    notifyListeners();
  }

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }

  bool _validateUmindanaoEmail(String email) {
    if (!AuthRepository.isValidEmailFormat(email)) {
      setError('Please enter a valid email address.');
      return false;
    }
    if (!AuthRepository.isUmindanaoEmail(email)) {
      setError('Please use your University of Mindanao email (@umindanao.edu.ph).');
      return false;
    }
    return true;
  }

  String _deriveDisplayNameFromEmail(String email) {
    final local = email.split('@').first;
    final parts = local
        .split('.')
        .where((p) => p.isNotEmpty && !RegExp(r'^\d+$').hasMatch(p))
        .map((p) => p[0].toUpperCase() + (p.length > 1 ? p.substring(1) : ''))
        .toList();
    return parts.isEmpty ? 'UM Student' : parts.join(' ');
  }

  Future<bool> signIn(String email, String password) async {
    setLoading(true);
    clearError();

    final trimmedEmail = email.trim();
    if (!_validateUmindanaoEmail(trimmedEmail)) {
      setLoading(false);
      return false;
    }
    if (password.length < 8) {
      setError('Password must be at least 8 characters.');
      setLoading(false);
      return false;
    }

    if (authRepo.isConnected) {
      try {
        final res = await authRepo.signIn(email: trimmedEmail, password: password);
        if (res?.user != null) {
          final profile = await authRepo.fetchProfile(res!.user!.id);
          currentUser = profile ??
              Person(
                id: res.user!.id,
                displayName: res.user!.userMetadata?['display_name'] as String? ??
                    _deriveDisplayNameFromEmail(trimmedEmail),
                email: trimmedEmail,
                setupComplete: true,
              );
          currentUserId = currentUser!.id;
          await syncWithSupabase(force: true);
          setLoading(false);
          notifyListeners();
          return true;
        } else {
          setError('Invalid email or password.');
          setLoading(false);
          return false;
        }
      } on AuthException catch (e) {
        if (e.message.toLowerCase().contains('email not confirmed')) {
          pendingVerificationEmail = trimmedEmail;
        }
        if (AppErrorMapper.isNetworkError(e)) {
          isOffline = true;
          if (enableAutoReconnect) _scheduleAutoReconnect();
        }
        setError(AppErrorMapper.friendlyMessage(e));
        setLoading(false);
        return false;
      } catch (e) {
        if (AppErrorMapper.isNetworkError(e)) {
          isOffline = true;
          if (enableAutoReconnect) _scheduleAutoReconnect();
        }
        setError(AppErrorMapper.friendlyMessage(e));
        setLoading(false);
        return false;
      }
    }

    // Offline / Demo fallback
    if (currentUser == null) {
      loadSeedData();
    }
    if (currentUser != null &&
        currentUser!.email?.toLowerCase() != trimmedEmail.toLowerCase()) {
      currentUser = currentUser!.copyWith(
        email: trimmedEmail,
        displayName: _deriveDisplayNameFromEmail(trimmedEmail),
      );
    }
    currentUserId = currentUser?.id ?? 'user_alex';
    setLoading(false);
    notifyListeners();
    return true;
  }

  Future<bool> signInWithGoogle() async {
    if (authRepo.isConnected) {
      setLoading(true);
      clearError();
      try {
        final launched = await authRepo.signInWithGoogle();
        if (!launched) {
          setError('Unable to start Google Sign-In.');
        }
        setLoading(false);
        return launched;
      } on AuthException catch (e) {
        if (AppErrorMapper.isNetworkError(e)) {
          isOffline = true;
          if (enableAutoReconnect) _scheduleAutoReconnect();
        }
        setError(AppErrorMapper.friendlyMessage(e));
        setLoading(false);
        return false;
      } catch (e) {
        if (AppErrorMapper.isNetworkError(e)) {
          isOffline = true;
          if (enableAutoReconnect) _scheduleAutoReconnect();
        }
        setError(AppErrorMapper.friendlyMessage(e));
        setLoading(false);
        return false;
      }
    }

    return signIn('a.rivera.551204@umindanao.edu.ph', 'campuspass123');
  }

  Future<bool> signUp({
    String? name,
    String? firstName,
    String? lastName,
    required String email,
    required String password,
  }) async {
    setLoading(true);
    clearError();

    var resolvedFirst = (firstName ?? '').trim();
    var resolvedLast = (lastName ?? '').trim();
    if (resolvedFirst.isEmpty && resolvedLast.isEmpty && name != null) {
      final split = Person.splitFullName(name);
      resolvedFirst = split.$1;
      resolvedLast = split.$2;
    }
    final trimmedName = [resolvedFirst, resolvedLast]
        .where((s) => s.isNotEmpty)
        .join(' ');
    final trimmedEmail = email.trim();

    if (trimmedName.length < 2 || trimmedName.length > 60) {
      setError('Full name must be between 2 and 60 characters.');
      setLoading(false);
      return false;
    }
    if (!_validateUmindanaoEmail(trimmedEmail)) {
      setLoading(false);
      return false;
    }
    if (password.length < 8 || !RegExp(r'[0-9]').hasMatch(password)) {
      setError('Password must be at least 8 characters and include a number.');
      setLoading(false);
      return false;
    }

    if (authRepo.isConnected) {
      try {
        final res = await authRepo.signUp(
          email: trimmedEmail,
          password: password,
          firstName: resolvedFirst,
          lastName: resolvedLast,
          displayName: trimmedName,
        );
        if (res?.user != null) {
          pendingVerificationEmail = trimmedEmail;
          _pendingSignupPassword = password;
          currentUser = Person(
            id: res!.user!.id,
            firstName: resolvedFirst,
            lastName: resolvedLast,
            displayName: trimmedName,
            email: trimmedEmail,
            setupComplete: false,
            createdAt: DateTime.now(),
          );
          currentUserId = currentUser!.id;
          setLoading(false);
          notifyListeners();
          return true;
        } else {
          setError('Failed to create account.');
          setLoading(false);
          return false;
        }
      } on AuthException catch (e) {
        if (AppErrorMapper.isNetworkError(e)) {
          isOffline = true;
          if (enableAutoReconnect) _scheduleAutoReconnect();
        }
        setError(AppErrorMapper.friendlyMessage(e));
        setLoading(false);
        return false;
      } catch (e) {
        if (AppErrorMapper.isNetworkError(e)) {
          isOffline = true;
          if (enableAutoReconnect) _scheduleAutoReconnect();
        }
        setError(AppErrorMapper.friendlyMessage(e));
        setLoading(false);
        return false;
      }
    }

    // Offline / Demo fallback
    pendingVerificationEmail = trimmedEmail;
    currentUser = Person(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      firstName: resolvedFirst,
      lastName: resolvedLast,
      displayName: trimmedName,
      email: trimmedEmail,
      setupComplete: false,
      createdAt: DateTime.now(),
    );
    currentUserId = currentUser!.id;
    setLoading(false);
    notifyListeners();
    return true;
  }

  Future<bool> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    setLoading(true);
    clearError();

    final trimmedEmail = email.trim();
    final trimmedCode = code.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(trimmedCode)) {
      setError('Please enter the 6-digit confirmation code.');
      setLoading(false);
      return false;
    }

    if (authRepo.isConnected) {
      try {
        final res = await authRepo.verifySignupOtp(
          email: trimmedEmail,
          token: trimmedCode,
        );
        if (res?.user != null || res?.session != null) {
          pendingVerificationEmail = null;
          if (res?.user != null) {
            final profile = await authRepo.fetchProfile(res!.user!.id);
            if (profile != null) {
              currentUser = profile;
              currentUserId = profile.id;
            } else {
              currentUser = currentUser ??
                  Person(
                    id: res.user!.id,
                    displayName: res.user!.userMetadata?['display_name'] as String? ??
                        _deriveDisplayNameFromEmail(trimmedEmail),
                    email: trimmedEmail,
                    setupComplete: false,
                    createdAt: DateTime.now(),
                  );
              currentUserId = res.user!.id;
            }
          }
          await syncWithSupabase();
          setLoading(false);
          notifyListeners();
          return true;
        }
        setError('Invalid confirmation code. Please try again.');
        setLoading(false);
        return false;
      } on AuthException catch (e) {
        if (AppErrorMapper.isNetworkError(e)) {
          isOffline = true;
          if (enableAutoReconnect) _scheduleAutoReconnect();
        }
        setError(AppErrorMapper.friendlyMessage(e));
        setLoading(false);
        return false;
      } catch (e) {
        if (AppErrorMapper.isNetworkError(e)) {
          isOffline = true;
          if (enableAutoReconnect) _scheduleAutoReconnect();
        }
        setError(AppErrorMapper.friendlyMessage(e));
        setLoading(false);
        return false;
      }
    }

    // Offline / Demo fallback
    if (trimmedCode == '000000') {
      setError('Invalid confirmation code. Please try again.');
      setLoading(false);
      return false;
    }
    pendingVerificationEmail = null;
    setLoading(false);
    notifyListeners();
    return true;
  }

  Future<bool> resendVerificationCode(String email) async {
    setLoading(true);
    clearError();

    final trimmedEmail = email.trim();
    if (!_validateUmindanaoEmail(trimmedEmail)) {
      setLoading(false);
      return false;
    }

    if (authRepo.isConnected) {
      try {
        await authRepo.resendSignupOtp(email: trimmedEmail);
        setLoading(false);
        return true;
      } on AuthException catch (e) {
        if (AppErrorMapper.isNetworkError(e)) {
          isOffline = true;
          if (enableAutoReconnect) _scheduleAutoReconnect();
        }
        setError(AppErrorMapper.friendlyMessage(e));
        setLoading(false);
        return false;
      } catch (e) {
        if (AppErrorMapper.isNetworkError(e)) {
          isOffline = true;
          if (enableAutoReconnect) _scheduleAutoReconnect();
        }
        setError(AppErrorMapper.friendlyMessage(e));
        setLoading(false);
        return false;
      }
    }

    setLoading(false);
    return true;
  }

  Future<bool> sendPasswordReset(String email) async {
    setLoading(true);
    clearError();

    final trimmedEmail = email.trim();
    if (!_validateUmindanaoEmail(trimmedEmail)) {
      setLoading(false);
      return false;
    }

    if (authRepo.isConnected) {
      try {
        await authRepo.resetPassword(email: trimmedEmail);
        setLoading(false);
        return true;
      } on AuthException catch (e) {
        if (AppErrorMapper.isNetworkError(e)) {
          isOffline = true;
          if (enableAutoReconnect) _scheduleAutoReconnect();
        }
        setError(AppErrorMapper.friendlyMessage(e));
        setLoading(false);
        return false;
      } catch (e) {
        if (AppErrorMapper.isNetworkError(e)) {
          isOffline = true;
          if (enableAutoReconnect) _scheduleAutoReconnect();
        }
        setError(AppErrorMapper.friendlyMessage(e));
        setLoading(false);
        return false;
      }
    }

    setLoading(false);
    return true;
  }

  /// Silently checks whether the user has confirmed their email link and
  /// auto-signs in using the transient signup password when confirmed.
  Future<bool> checkEmailConfirmed() async {
    if (!authRepo.isConnected) return false;

    final activeUser = authRepo.currentAuthUser;
    if (activeUser != null && activeUser.emailConfirmedAt != null) {
      currentUserId = activeUser.id;
      currentUser = await authRepo.fetchProfile(activeUser.id) ?? currentUser;
      pendingVerificationEmail = null;
      _pendingSignupPassword = null;
      await syncWithSupabase();
      notifyListeners();
      return true;
    }

    final email = pendingVerificationEmail;
    final password = _pendingSignupPassword;
    if (email == null || password == null) return false;

    try {
      final res = await authRepo.signIn(email: email, password: password);
      if (res?.user != null && res!.user!.emailConfirmedAt != null) {
        currentUserId = res.user!.id;
        currentUser =
            await authRepo.fetchProfile(res.user!.id, rethrowOnError: true) ??
            currentUser;
        pendingVerificationEmail = null;
        _pendingSignupPassword = null;
        await syncWithSupabase();
        notifyListeners();
        return true;
      }
    } catch (e) {
      if (AppErrorMapper.isNetworkError(e)) {
        isOffline = true;
        setError(AppErrorMapper.friendlyMessage(e));
        if (enableAutoReconnect) _scheduleAutoReconnect();
      }
    }
    return false;
  }

  void signOut() {
    if (authRepo.isConnected) {
      authRepo.signOut().catchError((_) {});
    }
    _cancelAutoReconnect();
    pendingVerificationEmail = null;
    _pendingSignupPassword = null;
    currentUserId = null;
    currentUser = null;
    errorMessage = null;
    syncError = null;
    actionErrorMessage = null;
    isOffline = false;
    justReconnected = false;
    notifyListeners();
  }

  void completeSetup({
    required String academicLevel,
    required List<String> subjects,
    String? schoolName,
    String? avatarUrl,
  }) {
    if (currentUser != null) {
      currentUser = currentUser!.copyWith(
        academicLevel: academicLevel,
        subjects: subjects,
        schoolName: schoolName,
        avatarUrl: avatarUrl,
        setupComplete: true,
      );
      notifyListeners();

      if (authRepo.isConnected && currentUserId != null) {
        authRepo
            .updateProfile(
              userId: currentUserId!,
              academicLevel: academicLevel,
              subjects: subjects,
              schoolName: schoolName,
              avatarUrl: avatarUrl,
              setupComplete: true,
            )
            .catchError((Object e) {
              reportBackendWriteError(e, actionLabel: 'Academic setup');
            });
      }
    }
  }

  void updateProfile({
    String? firstName,
    String? lastName,
    String? displayName,
    String? schoolName,
    String? bio,
    List<String>? subjects,
    String? academicLevel,
    String? avatarUrl,
  }) {
    if (currentUser != null) {
      var nextFirst = firstName?.trim();
      var nextLast = lastName?.trim();
      if ((nextFirst == null || nextFirst.isEmpty) &&
          (nextLast == null || nextLast.isEmpty) &&
          displayName != null &&
          displayName.trim().isNotEmpty) {
        final split = Person.splitFullName(displayName);
        nextFirst = split.$1;
        nextLast = split.$2;
      }

      currentUser = currentUser!.copyWith(
        firstName: nextFirst,
        lastName: nextLast,
        displayName: displayName,
        schoolName: schoolName,
        bio: bio,
        subjects: subjects,
        academicLevel: academicLevel,
        avatarUrl: avatarUrl,
      );
      notifyListeners();

      if (authRepo.isConnected && currentUserId != null) {
        authRepo
            .updateProfile(
              userId: currentUserId!,
              firstName: currentUser!.resolvedFirstName,
              lastName: currentUser!.resolvedLastName,
              schoolName: schoolName,
              bio: bio,
              subjects: subjects,
              academicLevel: academicLevel,
              avatarUrl: avatarUrl,
            )
            .catchError((Object e) {
              reportBackendWriteError(e, actionLabel: 'Profile update');
            });
      }
    }
  }

  void addQuestion({
    required String subject,
    required String title,
    required String body,
    List<String> imageUrls = const [],
    bool isAnonymous = false,
  }) {
    final authorName = isAnonymous ? 'Campus Peer' : (currentUser?.displayName ?? 'Anonymous');
    final newQ = Question(
      id: 'q_${DateTime.now().millisecondsSinceEpoch}',
      authorId: currentUserId ?? 'user_alex',
      authorName: authorName,
      authorAvatar: isAnonymous ? null : currentUser?.avatarUrl,
      authorVerified: isAnonymous ? false : (currentUser?.isVerified ?? false),
      subject: subject,
      academicLevel: currentUser?.academicLevel,
      title: title,
      body: body,
      imageUrls: imageUrls,
      isAnonymous: isAnonymous,
      createdAt: DateTime.now(),
    );
    questions.insert(0, newQ);
    if (currentUser != null) {
      currentUser = currentUser!.copyWith(
        xp: currentUser!.xp + 15,
        campusPoints: currentUser!.campusPoints + 5,
      );
    }
    notifyListeners();

    if (questionRepo.isConnected && currentUserId != null) {
      questionRepo
          .createQuestion(
            title: title,
            body: body,
            subject: subject,
            authorId: currentUserId!,
            authorName: authorName,
            imageUrls: imageUrls,
            isAnonymous: isAnonymous,
            rethrowOnError: true,
          )
          .catchError((Object e) {
            reportBackendWriteError(e, actionLabel: 'Question post');
            return null;
          });
    }
  }

  void toggleLikeQuestion(String questionId) {
    final idx = questions.indexWhere((q) => q.id == questionId);
    if (idx != -1) {
      final q = questions[idx];
      final newLiked = !q.isLiked;
      questions[idx] = q.copyWith(
        isLiked: newLiked,
        likeCount: newLiked ? q.likeCount + 1 : (q.likeCount - 1).clamp(0, 999999),
      );
      notifyListeners();

      if (questionRepo.isConnected && currentUserId != null) {
        questionRepo.toggleQuestionLike(questionId, currentUserId!).catchError((_) => false);
      }
    }
  }

  void addAnswer({
    required String questionId,
    required String body,
  }) {
    final newAns = Answer(
      id: 'ans_${DateTime.now().millisecondsSinceEpoch}',
      questionId: questionId,
      authorId: currentUserId ?? 'user_alex',
      authorName: currentUser?.displayName ?? 'Campus Peer',
      authorAvatar: currentUser?.avatarUrl,
      authorVerified: currentUser?.isVerified ?? false,
      body: body,
      createdAt: DateTime.now(),
    );
    answers.add(newAns);
    final qIdx = questions.indexWhere((q) => q.id == questionId);
    if (qIdx != -1) {
      questions[qIdx] = questions[qIdx].copyWith(
        answerCount: questions[qIdx].answerCount + 1,
      );
    }
    if (currentUser != null) {
      currentUser = currentUser!.copyWith(
        xp: currentUser!.xp + 30,
        campusPoints: currentUser!.campusPoints + 15,
      );
    }
    notifyListeners();

    if (questionRepo.isConnected && currentUserId != null) {
      questionRepo
          .postAnswer(
            questionId: questionId,
            authorId: currentUserId!,
            authorName: currentUser?.displayName ?? 'Campus Peer',
            body: body,
            rethrowOnError: true,
          )
          .catchError((Object e) {
            reportBackendWriteError(e, actionLabel: 'Answer submission');
            return null;
          });
    }
  }

  void toggleLikeAnswer(String answerId) {
    final idx = answers.indexWhere((a) => a.id == answerId);
    if (idx != -1) {
      final a = answers[idx];
      final newLiked = !a.isLiked;
      answers[idx] = a.copyWith(
        isLiked: newLiked,
        likeCount: newLiked ? a.likeCount + 1 : (a.likeCount - 1).clamp(0, 999999),
      );
      notifyListeners();

      if (questionRepo.isConnected && currentUserId != null) {
        questionRepo.toggleAnswerLike(answerId, currentUserId!).catchError((_) => false);
      }
    }
  }

  void incrementQuestionView(String questionId) {
    if (!_viewedQuestionIds.add(questionId)) return;
    final idx = questions.indexWhere((q) => q.id == questionId);
    if (idx == -1) return;
    final q = questions[idx];
    final nextCount = q.viewCount + 1;
    questions[idx] = q.copyWith(viewCount: nextCount);
    notifyListeners();

    if (questionRepo.isConnected) {
      questionRepo.incrementViewCount(questionId, nextCount).catchError((_) {});
    }
  }

  void markBestAnswer(String questionId, String answerId) {
    for (int i = 0; i < answers.length; i++) {
      if (answers[i].questionId == questionId) {
        if (answers[i].id == answerId) {
          answers[i] = answers[i].copyWith(isBest: true);
        } else if (answers[i].isBest) {
          answers[i] = answers[i].copyWith(isBest: false);
        }
      }
    }
    notifyListeners();
  }

  List<AnswerReply> getRepliesForAnswer(String answerId) {
    return answerReplies.where((r) => r.answerId == answerId).toList();
  }

  void addAnswerReply({
    required String answerId,
    required String questionId,
    required String body,
    String? parentReplyId,
    String? replyingToName,
  }) {
    final newReply = AnswerReply(
      id: 'reply_${DateTime.now().millisecondsSinceEpoch}',
      answerId: answerId,
      questionId: questionId,
      parentReplyId: parentReplyId,
      replyingToName: replyingToName,
      authorId: currentUserId ?? 'user_alex',
      authorName: currentUser?.displayName ?? 'Campus Peer',
      authorAvatar: currentUser?.avatarUrl,
      authorVerified: currentUser?.isVerified ?? false,
      body: body,
      createdAt: DateTime.now(),
    );
    answerReplies.add(newReply);
    if (currentUser != null) {
      currentUser = currentUser!.copyWith(xp: currentUser!.xp + 10);
    }
    notifyListeners();
  }

  void toggleLikeReply(String replyId) {
    final idx = answerReplies.indexWhere((r) => r.id == replyId);
    if (idx != -1) {
      final r = answerReplies[idx];
      final newLiked = !r.isLiked;
      answerReplies[idx] = r.copyWith(
        isLiked: newLiked,
        likeCount: newLiked ? r.likeCount + 1 : (r.likeCount - 1).clamp(0, 999999),
      );
      notifyListeners();
    }
  }

  void deleteQuestion(String questionId) {
    questions.removeWhere((q) => q.id == questionId);
    final answerIdsToDelete = answers.where((a) => a.questionId == questionId).map((a) => a.id).toSet();
    answers.removeWhere((a) => a.questionId == questionId);
    answerReplies.removeWhere((r) => r.questionId == questionId || answerIdsToDelete.contains(r.answerId));
    reports.removeWhere((rep) => rep.targetId == questionId && rep.targetType == 'question');
    notifyListeners();
  }

  void editQuestion({
    required String questionId,
    required String title,
    required String body,
    String? subject,
  }) {
    final idx = questions.indexWhere((q) => q.id == questionId);
    if (idx != -1) {
      questions[idx] = questions[idx].copyWith(
        title: title,
        body: body,
        subject: subject,
      );
      notifyListeners();
    }
  }

  void editAnswer({
    required String answerId,
    required String body,
  }) {
    final idx = answers.indexWhere((a) => a.id == answerId);
    if (idx != -1) {
      answers[idx] = answers[idx].copyWith(body: body);
      notifyListeners();
    }
  }

  void editAnswerReply({
    required String replyId,
    required String body,
  }) {
    final idx = answerReplies.indexWhere((r) => r.id == replyId);
    if (idx != -1) {
      answerReplies[idx] = answerReplies[idx].copyWith(body: body);
      notifyListeners();
    }
  }

  void deleteAnswer(String answerId) {
    final idx = answers.indexWhere((a) => a.id == answerId);
    if (idx != -1) {
      final qId = answers[idx].questionId;
      answers.removeAt(idx);
      final qIdx = questions.indexWhere((q) => q.id == qId);
      if (qIdx != -1) {
        questions[qIdx] = questions[qIdx].copyWith(
          answerCount: (questions[qIdx].answerCount - 1).clamp(0, 999999),
        );
      }
      answerReplies.removeWhere((r) => r.answerId == answerId);
      reports.removeWhere((rep) => rep.targetId == answerId && rep.targetType == 'answer');
      notifyListeners();
    }
  }

  void deleteAnswerReply(String replyId) {
    answerReplies.removeWhere((r) => r.id == replyId || r.parentReplyId == replyId);
    reports.removeWhere((rep) => rep.targetId == replyId && rep.targetType == 'reply');
    notifyListeners();
  }

  bool requestTutoring({
    required String tutorId,
    required String subject,
    required String description,
    required DateTime scheduledAt,
    int durationMinutes = 45,
    bool isFlexibleSchedule = false,
  }) {
    final safeDuration = durationMinutes > 0 ? durationMinutes : 45;
    final studentId = currentUser?.id ?? currentUserId ?? 'user_alex';
    if (studentId == tutorId) {
      setError('You cannot book a tutoring session with yourself.');
      return false;
    }

    if (!isFlexibleSchedule) {
      final conflict = findTutorScheduleConflict(tutorId, scheduledAt, safeDuration);
      if (conflict != null) {
        setError('That time overlaps an already accepted session. Pick an open slot.');
        return false;
      }
    }

    final tutor = tutors.firstWhere(
      (t) => t.id == tutorId,
      orElse: () => Person(id: tutorId, displayName: 'Tutor'),
    );

    final lockedFeePercent = platformFeePercent;
    final totalAmount = _roundCurrency(tutor.hourlyRate * (safeDuration / 60.0));
    final isPaid = totalAmount > 0.0;
    final platformFee =
        isPaid ? _roundCurrency(totalAmount * (lockedFeePercent / 100.0)) : 0.0;
    final tutorPayout =
        isPaid ? _roundCurrency(totalAmount - platformFee) : 0.0;

    if (isPaid) {
      final balance = currentUser?.walletBalance ?? 0.0;
      if (currentUser == null || balance < totalAmount) {
        setError(
          'Insufficient wallet balance. Need ₱${totalAmount.toStringAsFixed(2)}, available ₱${balance.toStringAsFixed(2)}.',
        );
        return false;
      }
    }

    final sessionId = _uniqueId('session');
    final newSession = TutoringSession(
      id: sessionId,
      tutorId: tutorId,
      tutorName: tutor.displayName,
      tutorAvatar: tutor.avatarUrl,
      studentId: studentId,
      studentName: currentUser?.displayName ?? 'Student',
      studentAvatar: currentUser?.avatarUrl,
      subject: subject,
      description: description,
      scheduledAt: scheduledAt,
      status: 'pending',
      durationMinutes: safeDuration,
      hourlyRate: tutor.hourlyRate,
      feePercent: lockedFeePercent,
      totalAmount: totalAmount,
      platformFee: platformFee,
      tutorPayout: tutorPayout,
      paymentStatus: isPaid ? 'held_in_escrow' : 'free',
    );
    sessions.insert(0, newSession);

    if (isPaid) {
      _updatePerson(
        studentId,
        (p) => p.copyWith(
          walletBalance: _roundCurrency(p.walletBalance - totalAmount),
          pendingEscrow: _roundCurrency(p.pendingEscrow + totalAmount),
        ),
      );
      transactions.insert(
        0,
        WalletTransaction(
          id: _uniqueId('tx'),
          userId: studentId,
          sessionId: sessionId,
          type: 'escrow_hold',
          amount: totalAmount,
          description: 'Escrow hold for $subject session with ${tutor.displayName}',
          status: 'completed',
          createdAt: DateTime.now(),
        ),
      );
    }

    errorMessage = null;
    notifyListeners();

    if (tutoringRepo.isConnected && currentUserId != null) {
      tutoringRepo
          .requestSession(
            tutorId: tutorId,
            studentId: studentId,
            subject: subject,
            description: description,
            scheduledAt: scheduledAt,
            durationMinutes: safeDuration,
            hourlyRate: tutor.hourlyRate,
            feePercent: lockedFeePercent,
          )
          .catchError((_) => null);
    }

    return true;
  }

  TutoringSession? findTutorScheduleConflict(
    String tutorId,
    DateTime startAt,
    int durationMinutes, {
    String? excludeSessionId,
  }) {
    final safeDur = durationMinutes > 0 ? durationMinutes : 45;
    final endAt = startAt.add(Duration(minutes: safeDur));
    for (final s in sessions) {
      if (s.tutorId != tutorId) continue;
      if (excludeSessionId != null && s.id == excludeSessionId) continue;
      if (s.status != 'accepted') continue;
      final sStart = s.scheduledAt;
      final sEnd = sStart.add(Duration(minutes: s.durationMinutes > 0 ? s.durationMinutes : 45));
      if (startAt.isBefore(sEnd) && endAt.isAfter(sStart)) {
        return s;
      }
    }
    return null;
  }

  List<TutoringSession> acceptedSessionsForTutorOnDate(
    String tutorId,
    DateTime date, {
    String? excludeSessionId,
  }) {
    final list = sessions.where((s) {
      if (s.tutorId != tutorId) return false;
      if (excludeSessionId != null && s.id == excludeSessionId) return false;
      if (s.status != 'accepted') return false;
      return s.scheduledAt.year == date.year &&
          s.scheduledAt.month == date.month &&
          s.scheduledAt.day == date.day;
    }).toList();
    list.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return list;
  }

  bool rescheduleTutoringSession(String sessionId, DateTime newScheduledAt) {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx == -1) return false;
    final session = sessions[idx];
    if (session.status != 'pending' && session.status != 'accepted') {
      setError('Only pending or accepted sessions can be rescheduled.');
      return false;
    }

    final conflict = findTutorScheduleConflict(
      session.tutorId,
      newScheduledAt,
      session.durationMinutes,
      excludeSessionId: session.id,
    );
    if (conflict != null) {
      setError('Overlaps ${conflict.studentName}\'s accepted session.');
      return false;
    }

    sessions[idx] = session.copyWith(scheduledAt: newScheduledAt);
    final actorId = currentUser?.id ?? currentUserId ?? session.studentId;
    final actorName = currentUser?.displayName ?? 'Schedule Update';
    final end = newScheduledAt.add(Duration(minutes: session.durationMinutes));
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final dayCode = weekdays[newScheduledAt.weekday - 1];
    String fmtTime(DateTime dt) {
      final h24 = dt.hour;
      final period = h24 >= 12 ? 'PM' : 'AM';
      final h12 = h24 == 0 ? 12 : (h24 > 12 ? h24 - 12 : h24);
      final min = dt.minute.toString().padLeft(2, '0');
      return '$h12:$min $period';
    }

    chatMessages.add(
      ChatMessage(
        id: _uniqueId('msg'),
        sessionId: sessionId,
        senderId: actorId,
        senderName: actorName,
        body: 'Schedule updated to $dayCode · ${fmtTime(newScheduledAt)} – ${fmtTime(end)}',
        createdAt: DateTime.now(),
        messageType: 'system',
      ),
    );
    errorMessage = null;
    notifyListeners();
    return true;
  }

  bool acceptTutoringSession(String sessionId) {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx == -1) return false;
    final session = sessions[idx];
    if (session.status != 'pending') return false;

    final slotEnd = session.scheduledAt.add(
      Duration(minutes: session.durationMinutes > 0 ? session.durationMinutes : 60),
    );
    if (slotEnd.isBefore(DateTime.now())) {
      setError('This requested slot has already passed. Decline or reschedule in chat.');
      return false;
    }

    final conflict = findTutorScheduleConflict(
      session.tutorId,
      session.scheduledAt,
      session.durationMinutes,
      excludeSessionId: session.id,
    );
    if (conflict != null) {
      setError(
        'Time conflict with ${conflict.studentName}\'s accepted session. Reschedule or decline.',
      );
      return false;
    }

    sessions[idx] = session.copyWith(status: 'accepted');
    errorMessage = null;
    notifyListeners();

    if (tutoringRepo.isConnected) {
      tutoringRepo.acceptSession(sessionId).catchError((_) => null);
    }
    return true;
  }

  bool completeTutoringSession(String sessionId) {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx == -1) return false;
    final session = sessions[idx];
    if (session.status == 'completed' ||
        session.status == 'declined' ||
        session.status == 'cancelled') {
      return false;
    }
    if (session.paymentStatus == 'released' ||
        session.paymentStatus == 'refunded') {
      return false;
    }

    final isPaidEscrow =
        session.paymentStatus == 'held_in_escrow' && session.totalAmount > 0.0;

    if (isPaidEscrow) {
      _updatePerson(
        session.studentId,
        (p) => p.copyWith(
          pendingEscrow: _roundCurrency(
            (p.pendingEscrow - session.totalAmount).clamp(0.0, double.infinity),
          ),
        ),
      );
      _updatePerson(
        session.tutorId,
        (p) => p.copyWith(
          withdrawableBalance: _roundCurrency(
            p.withdrawableBalance + session.tutorPayout,
          ),
        ),
      );

      final now = DateTime.now();
      transactions.insert(
        0,
        WalletTransaction(
          id: _uniqueId('tx'),
          userId: session.tutorId,
          sessionId: session.id,
          type: 'tutor_payout',
          amount: session.tutorPayout,
          description:
              'Session payout for ${session.subject} (${(100 - session.feePercent).toStringAsFixed(1)}%)',
          status: 'completed',
          createdAt: now,
        ),
      );
      if (session.platformFee > 0.0) {
        transactions.insert(
          0,
          WalletTransaction(
            id: _uniqueId('tx'),
            userId: 'platform',
            sessionId: session.id,
            type: 'platform_fee',
            amount: session.platformFee,
            description:
                'Platform commission (${session.feePercent.toStringAsFixed(1)}%) for ${session.subject}',
            status: 'completed',
            createdAt: now,
          ),
        );
      }

      sessions[idx] = session.copyWith(
        status: 'completed',
        paymentStatus: 'released',
      );
    } else {
      sessions[idx] = session.copyWith(
        status: 'completed',
        paymentStatus: 'free',
      );
    }

    _updatePerson(
      session.tutorId,
      (p) => p.copyWith(sessionCount: p.sessionCount + 1),
    );

    errorMessage = null;
    notifyListeners();

    if (tutoringRepo.isConnected) {
      tutoringRepo.completeSession(sessionId).catchError((_) => null);
    }
    return true;
  }

  List<TutoringSession> reviewsForTutor(String tutorId) {
    final reviewed = sessions
        .where((s) => s.tutorId == tutorId && s.status == 'completed' && s.isRated)
        .toList();
    reviewed.sort((a, b) => (b.ratedAt ?? b.scheduledAt).compareTo(a.ratedAt ?? a.scheduledAt));
    return reviewed;
  }

  bool submitSessionRating({
    required String sessionId,
    required double rating,
    String? comment,
  }) {
    final snappedRating = (rating * 2).round() / 2.0;
    if (rating < 1.0 || rating > 5.0 || (snappedRating - rating).abs() > 0.001) {
      setError('Rating must be between 1.0 and 5.0 in 0.5-star steps.');
      return false;
    }
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx == -1) return false;
    final session = sessions[idx];
    if (session.status != 'completed') {
      setError('Only completed tutoring sessions can be rated.');
      return false;
    }
    if (currentUserId != null && session.studentId != currentUserId) {
      setError('Only the student who attended this session can submit a rating.');
      return false;
    }
    if (session.isRated) {
      setError('You already submitted a rating for this session.');
      return false;
    }

    final trimmedComment = comment?.trim() ?? '';
    if (snappedRating <= 2.5 && trimmedComment.length < 8) {
      setError('Please explain why this rating is low (at least 8 characters).');
      return false;
    }
    final boundedComment = trimmedComment.length > 240
        ? trimmedComment.substring(0, 240)
        : trimmedComment;
    final now = DateTime.now();

    sessions[idx] = session.copyWith(
      studentRating: snappedRating,
      reviewComment: boundedComment.isNotEmpty ? boundedComment : null,
      ratedAt: now,
    );

    // Recalculate weighted tutor average rating using baseline historical count + new rating
    _updatePerson(
      session.tutorId,
      (tutor) {
        final ratedSessions = sessions
            .where((s) => s.tutorId == tutor.id && s.status == 'completed' && s.isRated)
            .toList();
        final priorCount = (tutor.sessionCount - ratedSessions.length).clamp(0, 10000);
        final priorWeight = priorCount > 0 ? priorCount : 0;
        final sumNew = ratedSessions.fold<double>(0.0, (acc, s) => acc + (s.studentRating ?? 5.0));
        final totalWeight = priorWeight + ratedSessions.length;
        final weightedAvg = totalWeight > 0
            ? ((tutor.rating * priorWeight) + sumNew) / totalWeight
            : snappedRating;
        final roundedAvg = (weightedAvg.clamp(1.0, 5.0) * 100).roundToDouble() / 100;
        return tutor.copyWith(rating: roundedAvg);
      },
    );

    errorMessage = null;
    notifyListeners();

    if (tutoringRepo.isConnected) {
      tutoringRepo
          .submitRating(
            sessionId: sessionId,
            rating: snappedRating,
            comment: boundedComment,
          )
          .catchError((_) => null);
    }
    return true;
  }

  bool declineOrCancelSession(String sessionId, {bool declined = false}) {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx == -1) return false;
    final session = sessions[idx];
    if (session.status == 'completed' ||
        session.status == 'declined' ||
        session.status == 'cancelled') {
      return false;
    }
    if (session.paymentStatus == 'released' ||
        session.paymentStatus == 'refunded') {
      return false;
    }

    final nextStatus = declined ? 'declined' : 'cancelled';
    final isPaidEscrow =
        session.paymentStatus == 'held_in_escrow' && session.totalAmount > 0.0;

    if (isPaidEscrow) {
      _updatePerson(
        session.studentId,
        (p) => p.copyWith(
          walletBalance: _roundCurrency(p.walletBalance + session.totalAmount),
          pendingEscrow: _roundCurrency(
            (p.pendingEscrow - session.totalAmount).clamp(0.0, double.infinity),
          ),
        ),
      );
      transactions.insert(
        0,
        WalletTransaction(
          id: _uniqueId('tx'),
          userId: session.studentId,
          sessionId: session.id,
          type: 'refund',
          amount: session.totalAmount,
          description: 'Escrow refund for $nextStatus ${session.subject} session',
          status: 'completed',
          createdAt: DateTime.now(),
        ),
      );
      sessions[idx] = session.copyWith(
        status: nextStatus,
        paymentStatus: 'refunded',
      );
    } else {
      sessions[idx] = session.copyWith(
        status: nextStatus,
        paymentStatus: 'free',
      );
    }

    errorMessage = null;
    notifyListeners();

    if (tutoringRepo.isConnected) {
      tutoringRepo
          .declineOrCancelSession(sessionId, declined: declined)
          .catchError((_) => null);
    }
    return true;
  }

  bool topUpWallet(double amount, {String method = 'GCash'}) {
    if (currentUser == null) {
      setError('Sign in required to top up wallet.');
      return false;
    }
    final safeAmount = _roundCurrency(amount);
    if (safeAmount <= 0.0) {
      setError('Top-up amount must be greater than ₱0.');
      return false;
    }

    _updatePerson(
      currentUser!.id,
      (p) => p.copyWith(
        walletBalance: _roundCurrency(p.walletBalance + safeAmount),
      ),
    );

    transactions.insert(
      0,
      WalletTransaction(
        id: _uniqueId('tx'),
        userId: currentUser!.id,
        sessionId: null,
        type: 'topup',
        amount: safeAmount,
        description: '$method Wallet Top-up',
        status: 'completed',
        createdAt: DateTime.now(),
      ),
    );

    errorMessage = null;
    notifyListeners();

    if (walletRepo.isConnected) {
      walletRepo
          .topUpWallet(amount: safeAmount, method: method)
          .catchError((_) => null);
    }
    return true;
  }

  bool requestTutorWithdrawal(double amount, {String account = 'GCash'}) {
    if (currentUser == null) {
      setError('Sign in required to request withdrawal.');
      return false;
    }
    if (!currentUser!.isTutor || !currentUser!.isVerified) {
      setError('Only verified tutors can withdraw tutoring earnings.');
      return false;
    }
    final hasPendingWithdrawal = transactions.any(
      (t) =>
          t.userId == currentUser!.id &&
          t.type == 'withdrawal' &&
          t.status == 'pending',
    );
    if (hasPendingWithdrawal) {
      setError(
        'You already have a pending withdrawal request. Wait for approval first.',
      );
      return false;
    }
    final safeAmount = _roundCurrency(amount);
    if (safeAmount < AppConstants.minWithdrawalAmount) {
      setError(
        'Minimum withdrawal is ₱${AppConstants.minWithdrawalAmount.toStringAsFixed(0)}.',
      );
      return false;
    }
    if (currentUser!.withdrawableBalance < safeAmount) {
      setError(
        'Insufficient withdrawable tutor earnings (₱${currentUser!.withdrawableBalance.toStringAsFixed(2)} available). Top-up coins cannot be withdrawn.',
      );
      return false;
    }

    // Reserve funds immediately while pending admin approval to prevent double-spend.
    _updatePerson(
      currentUser!.id,
      (p) => p.copyWith(
        withdrawableBalance: _roundCurrency(
          (p.withdrawableBalance - safeAmount).clamp(0.0, double.infinity),
        ),
      ),
    );

    transactions.insert(
      0,
      WalletTransaction(
        id: _uniqueId('tx'),
        userId: currentUser!.id,
        sessionId: null,
        type: 'withdrawal',
        amount: safeAmount,
        description: 'Withdrawal request to $account',
        status: 'pending',
        createdAt: DateTime.now(),
      ),
    );

    errorMessage = null;
    notifyListeners();

    if (walletRepo.isConnected) {
      walletRepo
          .requestWithdrawal(amount: safeAmount, account: account)
          .catchError((_) => null);
    }
    return true;
  }

  bool approveWithdrawal(String txId) {
    if (currentUser == null || !currentUser!.isAdmin) {
      setError('Platform Admin access required to approve withdrawals.');
      return false;
    }
    final idx = transactions.indexWhere((t) => t.id == txId);
    if (idx == -1) return false;
    final tx = transactions[idx];
    if (tx.type != 'withdrawal' || tx.status != 'pending') return false;

    transactions[idx] = tx.copyWith(status: 'completed');
    errorMessage = null;
    notifyListeners();

    if (walletRepo.isConnected) {
      walletRepo.approveWithdrawal(txId).catchError((_) => null);
    }
    return true;
  }

  bool rejectWithdrawal(String txId) {
    if (currentUser == null || !currentUser!.isAdmin) {
      setError('Platform Admin access required to reject withdrawals.');
      return false;
    }
    final idx = transactions.indexWhere((t) => t.id == txId);
    if (idx == -1) return false;
    final tx = transactions[idx];
    if (tx.type != 'withdrawal' || tx.status != 'pending') return false;

    transactions[idx] = tx.copyWith(status: 'rejected');
    _updatePerson(
      tx.userId,
      (p) => p.copyWith(
        withdrawableBalance: _roundCurrency(p.withdrawableBalance + tx.amount),
      ),
    );
    errorMessage = null;
    notifyListeners();

    if (walletRepo.isConnected) {
      walletRepo.rejectWithdrawal(txId).catchError((_) => null);
    }
    return true;
  }

  /// Batch-approves all currently pending tutor withdrawals for Admin.
  int approveAllPendingWithdrawals() {
    if (currentUser == null || !currentUser!.isAdmin) {
      setError('Platform Admin access required to approve withdrawals.');
      return 0;
    }
    final pendingIds = pendingWithdrawals.map((t) => t.id).toList();
    if (pendingIds.isEmpty) return 0;

    for (var i = 0; i < transactions.length; i++) {
      final tx = transactions[i];
      if (tx.type == 'withdrawal' && tx.status == 'pending') {
        transactions[i] = tx.copyWith(status: 'completed');
      }
    }
    errorMessage = null;
    notifyListeners();

    if (walletRepo.isConnected) {
      for (final txId in pendingIds) {
        walletRepo.approveWithdrawal(txId).catchError((_) => null);
      }
    }
    return pendingIds.length;
  }

  /// Flags potential payout anomalies (unverified account, zero sessions, or large spike).
  String? withdrawalAnomalyReason(WalletTransaction tx) {
    final matching = allUsers.where((u) => u.id == tx.userId);
    if (matching.isEmpty) return 'Unknown account';
    final requester = matching.first;
    if (!requester.isTutor || !requester.isVerified) {
      return 'Unverified tutor account';
    }
    if (requester.sessionCount == 0 && tx.amount > 0) {
      return 'Zero completed sessions';
    }
    if (tx.amount > 5000.0) {
      return 'High payout (> ₱5,000)';
    }
    return null;
  }

  bool updatePlatformFeePercent(double newPercent) {
    if (currentUser == null || !currentUser!.isAdmin) {
      setError('Platform Admin access required to update commission rate.');
      return false;
    }
    platformFeePercent = _roundCurrency(newPercent.clamp(0.0, 50.0).toDouble());
    errorMessage = null;
    notifyListeners();

    if (walletRepo.isConnected) {
      walletRepo
          .updatePlatformFeePercent(platformFeePercent)
          .catchError((_) => null);
    }
    return true;
  }

  bool updateTutorScheduleAndPricing({
    String? tutorId,
    double? hourlyRate,
    List<String>? availableDays,
    String? availableWindow,
    List<int>? supportedDurations,
  }) {
    final targetId = tutorId ?? currentUser?.id ?? currentUserId;
    if (targetId == null) return false;
    final callerId = currentUser?.id ?? currentUserId;
    if (targetId != callerId && !(currentUser?.isAdmin ?? false)) {
      setError('Unauthorized to modify another tutor\'s schedule and pricing.');
      return false;
    }

    final safeRate = hourlyRate != null
        ? (hourlyRate < 0.0 ? 0.0 : _roundCurrency(hourlyRate))
        : null;
    final safeDays = availableDays
        ?.map((d) => d.trim())
        .where((d) => d.isNotEmpty)
        .toSet()
        .toList();
    final safeDurations = supportedDurations != null
        ? (supportedDurations.where((d) => d > 0).toSet().toList()..sort())
        : null;

    _updatePerson(
      targetId,
      (p) => p.copyWith(
        hourlyRate: safeRate,
        availableDays: safeDays != null && safeDays.isNotEmpty ? safeDays : null,
        availableWindow: availableWindow,
        supportedDurations:
            safeDurations != null && safeDurations.isNotEmpty ? safeDurations : null,
      ),
    );

    errorMessage = null;
    notifyListeners();

    if (authRepo.isConnected) {
      authRepo
          .updateProfile(
            userId: targetId,
            hourlyRate: safeRate,
            availableDays: safeDays != null && safeDays.isNotEmpty ? safeDays : null,
            availableWindow: availableWindow,
            supportedDurations:
                safeDurations != null && safeDurations.isNotEmpty ? safeDurations : null,
          )
          .catchError((_) {});
    }
    return true;
  }

  void sendChatMessage(
    String sessionId,
    String text, {
    String messageType = 'text',
    String? attachmentTitle,
    String? attachmentType,
    String? attachmentUrl,
  }) {
    final newMsg = ChatMessage(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      sessionId: sessionId,
      senderId: currentUserId ?? 'user_alex',
      senderName: currentUser?.displayName ?? 'You',
      body: text,
      messageType: messageType,
      attachmentTitle: attachmentTitle,
      attachmentType: attachmentType,
      attachmentUrl: attachmentUrl,
      createdAt: DateTime.now(),
    );
    chatMessages.add(newMsg);

    if (messageType == 'material' && attachmentTitle != null) {
      final sessionMatch = sessions.where((s) => s.id == sessionId);
      final subject = sessionMatch.isNotEmpty ? sessionMatch.first.subject : 'General';
      addResource(
        title: attachmentTitle,
        subject: subject,
        resourceType: attachmentType ?? 'Notes',
        fileUrl: attachmentUrl ?? 'https://umindanao.edu.ph/files/material.pdf',
      );
      return;
    }

    notifyListeners();

    if (tutoringRepo.isConnected && currentUserId != null) {
      tutoringRepo.sendMessage(
        sessionId: sessionId,
        senderId: currentUserId!,
        text: text,
        isCodeSnippet: messageType == 'code',
      ).catchError((_) => null);
    }
  }

  void subscribeToChat(String sessionId) {
    if (tutoringRepo.isConnected) {
      tutoringRepo.subscribeToChatMessages(
        sessionId: sessionId,
        onMessageReceived: (message) {
          final exists = chatMessages.any((m) => m.id == message.id);
          if (!exists) {
            chatMessages.add(message);
            notifyListeners();
          }
        },
        onTypingChange: (userId, isTyping) {
          if (userId == currentUserId) return;
          final set = _typingUsersBySession.putIfAbsent(sessionId, () => <String>{});
          if (isTyping) {
            set.add(userId);
          } else {
            set.remove(userId);
          }
          notifyListeners();
        },
        onPresenceChange: (onlineUserIds) {
          _onlineUsersBySession[sessionId] = onlineUserIds.toSet();
          notifyListeners();
        },
      );

      if (currentUserId != null) {
        tutoringRepo.trackPresence(sessionId: sessionId, userId: currentUserId!);
      }
    }
  }

  void unsubscribeFromChat(String sessionId, {bool notify = true}) {
    _typingUsersBySession.remove(sessionId);
    _onlineUsersBySession.remove(sessionId);
    if (tutoringRepo.isConnected) {
      tutoringRepo.unsubscribeFromChat(sessionId);
    }
    if (notify) {
      notifyListeners();
    }
  }

  void setTyping(String sessionId, bool isTyping) {
    if (tutoringRepo.isConnected && currentUserId != null) {
      tutoringRepo.sendTypingIndicator(
        sessionId: sessionId,
        userId: currentUserId!,
        isTyping: isTyping,
      );
    }
  }

  bool isPeerTyping(String sessionId, String? peerId) {
    if (peerId == null) return false;
    final typingSet = _typingUsersBySession[sessionId];
    return typingSet != null && typingSet.contains(peerId);
  }

  bool isPeerOnline(String sessionId, String? peerId) {
    if (peerId == null) return false;
    final onlineSet = _onlineUsersBySession[sessionId];
    if (onlineSet != null && onlineSet.contains(peerId)) return true;
    final tutor = tutors.where((t) => t.id == peerId).firstOrNull;
    if (tutor != null && tutor.isOnline) return true;
    return false;
  }

  void simulatePeerTyping(String sessionId, String peerId, bool isTyping) {
    final set = _typingUsersBySession.putIfAbsent(sessionId, () => <String>{});
    if (isTyping) {
      set.add(peerId);
    } else {
      set.remove(peerId);
    }
    notifyListeners();
  }

  void simulateIncomingMessage(ChatMessage message) {
    final exists = chatMessages.any((m) => m.id == message.id);
    if (!exists) {
      chatMessages.add(message);
      notifyListeners();
    }
  }

  void initNotificationsRealtime() {
    if (notificationRepo.isConnected && currentUserId != null) {
      notificationRepo.subscribeToNotifications(
        userId: currentUserId!,
        onNotificationReceived: (notification) {
          notifications.insert(0, notification);
          notifyListeners();
        },
      );
    }
  }

  void addResource({
    required String title,
    required String subject,
    required String resourceType,
    required String fileUrl,
  }) {
    final newRes = StudyResource(
      id: 'res_${DateTime.now().millisecondsSinceEpoch}',
      uploaderId: currentUserId ?? 'user_alex',
      uploaderName: currentUser?.displayName ?? 'Campus Peer',
      title: title,
      subject: subject,
      resourceType: resourceType,
      fileUrl: fileUrl,
      createdAt: DateTime.now(),
    );
    resources.insert(0, newRes);
    if (currentUser != null) {
      currentUser = currentUser!.copyWith(xp: currentUser!.xp + 25);
    }
    notifyListeners();

    if (resourceRepo.isConnected && currentUserId != null) {
      resourceRepo.uploadResource(
        uploaderId: currentUserId!,
        uploaderName: currentUser?.displayName ?? 'Campus Peer',
        title: title,
        subject: subject,
        resourceType: resourceType,
        fileUrl: fileUrl,
      ).catchError((_) => null);
    }
  }

  void incrementResourceDownload(String id) {
    final idx = resources.indexWhere((r) => r.id == id);
    if (idx != -1) {
      final r = resources[idx];
      resources[idx] = r.copyWith(downloadCount: r.downloadCount + 1);
      notifyListeners();

      if (resourceRepo.isConnected) {
        resourceRepo.incrementDownloadCount(id).catchError((_) {});
      }
    }
  }

  void markAllNotificationsRead() {
    notifications = notifications.map((n) {
      if (n.recipientId == currentUserId && !n.isRead) {
        return n.copyWith(isRead: true);
      }
      return n;
    }).toList();
    notifyListeners();

    if (notificationRepo.isConnected && currentUserId != null) {
      notificationRepo.markAllAsRead(currentUserId!).catchError((_) {});
    }
  }

  void markNotificationRead(String id) {
    final idx = notifications.indexWhere((n) => n.id == id);
    if (idx != -1) {
      notifications[idx] = notifications[idx].copyWith(isRead: true);
      notifyListeners();

      if (notificationRepo.isConnected) {
        notificationRepo.markAsRead(id).catchError((_) {});
      }
    }
  }

  void submitTutorApplication({
    required List<String> subjects,
    required String experience,
    String? proofUrl,
  }) {
    final newApp = TutorApplication(
      id: 'app_${DateTime.now().millisecondsSinceEpoch}',
      userId: currentUserId ?? 'user_alex',
      userName: currentUser?.displayName ?? 'Applicant',
      userEmail: currentUser?.email,
      subjects: subjects,
      experience: experience,
      proofUrl: proofUrl,
      createdAt: DateTime.now(),
    );
    tutorApplications.insert(0, newApp);
    if (currentUser != null) {
      currentUser = currentUser!.copyWith(isTutorPending: true);
    }
    notifyListeners();

    if (adminRepo.isConnected && currentUserId != null) {
      adminRepo
          .submitApplication(
            applicantId: currentUserId!,
            subjects: subjects,
            experience: experience,
            proofUrl: proofUrl,
            rethrowOnError: true,
          )
          .catchError((Object e) {
            reportBackendWriteError(e, actionLabel: 'Tutor application');
          });
    }
  }

  void approveTutorApplication(String id) {
    if (!(currentUser?.isAdmin ?? false)) return;
    final idx = tutorApplications.indexWhere((a) => a.id == id);
    if (idx != -1) {
      final app = tutorApplications[idx];
      tutorApplications[idx] = TutorApplication(
        id: app.id,
        userId: app.userId,
        userName: app.userName,
        userEmail: app.userEmail,
        subjects: app.subjects,
        experience: app.experience,
        proofUrl: app.proofUrl,
        status: 'approved',
        createdAt: app.createdAt,
      );
      _updatePerson(
        app.userId,
        (p) => p.copyWith(
          isTutor: true,
          isVerified: true,
          isTutorPending: false,
        ),
      );
      notifyListeners();
      if (adminRepo.isConnected) {
        adminRepo
            .approveApplication(app.id, app.userId, rethrowOnError: true)
            .catchError((Object e) {
              reportBackendWriteError(e, actionLabel: 'Tutor approval');
            });
      }
    }
  }

  void rejectTutorApplication(String id) {
    if (!(currentUser?.isAdmin ?? false)) return;
    final idx = tutorApplications.indexWhere((a) => a.id == id);
    if (idx != -1) {
      final app = tutorApplications[idx];
      tutorApplications[idx] = TutorApplication(
        id: app.id,
        userId: app.userId,
        userName: app.userName,
        userEmail: app.userEmail,
        subjects: app.subjects,
        experience: app.experience,
        proofUrl: app.proofUrl,
        status: 'rejected',
        createdAt: app.createdAt,
      );
      _updatePerson(
        app.userId,
        (p) => p.copyWith(isTutorPending: false),
      );
      notifyListeners();
      if (adminRepo.isConnected) {
        adminRepo
            .rejectApplication(app.id, app.userId, rethrowOnError: true)
            .catchError((Object e) {
              reportBackendWriteError(e, actionLabel: 'Tutor rejection');
            });
      }
    }
  }

  void submitReport({
    required String targetType,
    required String targetId,
    String? targetPreview,
    required String reason,
  }) {
    final report = ReportItem(
      id: 'rep_${DateTime.now().millisecondsSinceEpoch}',
      reporterId: currentUserId ?? 'user_alex',
      reporterName: currentUser?.displayName ?? 'Campus Peer',
      targetType: targetType,
      targetId: targetId,
      targetPreview: targetPreview,
      reason: reason,
      status: 'pending',
      createdAt: DateTime.now(),
    );
    reports.insert(0, report);
    notifyListeners();
    if (adminRepo.isConnected && currentUserId != null) {
      adminRepo
          .submitReport(
            reporterId: currentUserId!,
            targetType: targetType,
            targetId: targetId,
            reason: reason,
            rethrowOnError: true,
          )
          .catchError((Object e) {
            reportBackendWriteError(e, actionLabel: 'Content report');
          });
    }
  }

  void dismissReport(String id) {
    if (!(currentUser?.isAdmin ?? false)) return;
    final idx = reports.indexWhere((r) => r.id == id);
    if (idx != -1) {
      final r = reports[idx];
      reports[idx] = ReportItem(
        id: r.id,
        reporterId: r.reporterId,
        reporterName: r.reporterName,
        targetType: r.targetType,
        targetId: r.targetId,
        targetPreview: r.targetPreview,
        reason: r.reason,
        status: 'dismissed',
        createdAt: r.createdAt,
      );
      notifyListeners();
      if (adminRepo.isConnected) {
        adminRepo
            .updateReportStatus(r.id, 'dismissed', rethrowOnError: true)
            .catchError((Object e) {
              reportBackendWriteError(e, actionLabel: 'Report dismissal');
            });
      }
    }
  }

  void removeReportedContent(String id) {
    if (!(currentUser?.isAdmin ?? false)) return;
    final idx = reports.indexWhere((r) => r.id == id);
    if (idx != -1) {
      final r = reports[idx];
      reports[idx] = ReportItem(
        id: r.id,
        reporterId: r.reporterId,
        reporterName: r.reporterName,
        targetType: r.targetType,
        targetId: r.targetId,
        targetPreview: r.targetPreview,
        reason: r.reason,
        status: 'removed',
        createdAt: r.createdAt,
      );
      if (r.targetType == 'question') {
        questions.removeWhere((q) => q.id == r.targetId);
      } else if (r.targetType == 'answer') {
        answers.removeWhere((a) => a.id == r.targetId);
        answerReplies.removeWhere((rep) => rep.answerId == r.targetId);
      } else if (r.targetType == 'reply') {
        answerReplies.removeWhere((rep) => rep.id == r.targetId);
      }
      notifyListeners();
      if (adminRepo.isConnected) {
        adminRepo
            .updateReportStatus(r.id, 'resolved', rethrowOnError: true)
            .catchError((Object e) {
              reportBackendWriteError(e, actionLabel: 'Content removal');
            });
        adminRepo
            .deleteReportedTarget(r.targetType, r.targetId, rethrowOnError: true)
            .catchError((Object e) {
              reportBackendWriteError(e, actionLabel: 'Content removal');
            });
      }
    }
  }

  @override
  void dispose() {
    _cancelAutoReconnect();
    _reconnectedBannerTimer?.cancel();
    super.dispose();
  }
}

/// Scope widget providing access to AppState via native InheritedNotifier.
class AqentraScope extends InheritedNotifier<AppState> {
  const AqentraScope({
    super.key,
    required AppState super.notifier,
    required super.child,
  });

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AqentraScope>();
    assert(scope != null, 'No AqentraScope found in context. Ensure widget is wrapped in AqentraScope.');
    return scope!.notifier!;
  }

  static AppState? maybeOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AqentraScope>();
    return scope?.notifier;
  }
}
