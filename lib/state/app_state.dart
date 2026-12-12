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
import '../core/utils/scholar_level.dart';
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
  final Map<String, Person> _peerProfilesById = {};
  void Function()? _unsubscribeProfiles;
  void Function()? _unsubscribeFeed;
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
  DateTime? xpBoostExpiresAt;
  ScholarLevelInfo? pendingLevelUp;

  bool get hasDoubleXpActive =>
      xpBoostExpiresAt != null && xpBoostExpiresAt!.isAfter(DateTime.now());

  void clearPendingLevelUp() {
    if (pendingLevelUp == null) return;
    pendingLevelUp = null;
    notifyListeners();
  }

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
          _hydrateInventoryFromCurrentUser();
        }

        final uid = currentUserId;
        final isAdmin = currentUser?.isAdmin == true;
        final canModerate = currentUser?.canModerate == true;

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
          guardSecondary(
            () => authRepo.fetchPublicProfiles(),
            const <Person>[],
          ),
          guardSecondary(
            () => questionRepo.fetchAllAnswers(),
            answers,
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
          if (canModerate)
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
        final fetchedPeers = results[4] as List<Person>;
        for (final p in fetchedPeers) {
          if (p.id.isNotEmpty) {
            _peerProfilesById[p.id] = p;
          }
          if (p.id == uid && currentUser != null) {
            currentUser = p;
            _hydrateInventoryFromCurrentUser();
          }
        }
        answers = results[5] as List<Answer>;
        var idx = 6;
        if (uid != null) {
          sessions = results[idx++] as List<TutoringSession>;
          transactions = results[idx++] as List<WalletTransaction>;
        }
        if (isAdmin) {
          tutorApplications = results[idx++] as List<TutorApplication>;
        }
        if (canModerate) {
          reports = results[idx++] as List<ReportItem>;
        }
        if (isAdmin) {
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
      _ensureProfilesSubscribed();
      _ensureFeedSubscribed();
      if (currentUserId != null && authRepo.isConnected && currentUser?.isOnline != true) {
        final activeId = currentUserId!;
        _updatePerson(activeId, (p) => p.copyWith(isOnline: true));
        authRepo.setOnlineStatus(activeId, true).catchError((_) {});
      }
      if (tutoringRepo.isConnected && sessions.isNotEmpty) {
        for (final s in sessions.take(10)) {
          tutoringRepo.fetchChatMessages(s.id).then((fetched) {
            if (fetched.isEmpty) return;
            var changed = false;
            for (final msg in fetched) {
              if (!chatMessages.any((m) => m.id == msg.id)) {
                chatMessages.add(msg);
                changed = true;
              }
            }
            if (changed) {
              chatMessages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
              notifyListeners();
            }
          }).catchError((_) {});
        }
      }
      _recomputeAchievements();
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
    _updatePerson(
      currentUser!.id,
      (p) => p.copyWith(inventory: List<String>.from(userInventory)),
    );
    if (item.id == 'item_xp_booster') {
      xpBoostExpiresAt = DateTime.now().add(const Duration(hours: 24));
    }
    if (walletRepo.isConnected) {
      walletRepo
          .purchaseShopItem(
            userId: currentUser!.id,
            itemId: item.id,
            cost: item.costCoins,
            useCoins: useCoins,
            isCosmetic: item.category == ShopCategory.cosmetic,
            itemName: item.name,
          )
          .then((updated) {
        if (updated != null && currentUser?.id == updated.id) {
          currentUser = updated;
          _hydrateInventoryFromCurrentUser();
          notifyListeners();
        }
      }).catchError((Object e) {
        reportBackendWriteError(e, actionLabel: 'Shop purchase');
      });
    } else if (item.category == ShopCategory.cosmetic && authRepo.isConnected) {
      authRepo
          .updateProfile(
            userId: currentUser!.id,
            equippedCosmetic: item.id,
          )
          .catchError((_) {});
    }
    _recomputeAchievements();

    errorMessage = null;
    notifyListeners();
    return true;
  }

  void _hydrateInventoryFromCurrentUser() {
    final saved = currentUser?.inventory;
    if (saved != null && saved.isNotEmpty) {
      final merged = <String>[...saved];
      for (final id in userInventory) {
        if (!merged.contains(id)) merged.add(id);
      }
      userInventory = merged;
    }
    final claimed = currentUser?.claimedAchievements;
    if (claimed != null && claimed.isNotEmpty) {
      for (var i = 0; i < achievements.length; i++) {
        if (claimed.contains(achievements[i].id) && !achievements[i].isClaimed) {
          achievements[i] = achievements[i].copyWith(
            isClaimed: true,
            currentProgress: achievements[i].targetProgress,
          );
        }
      }
    }
  }

  bool activateXpBooster() {
    if (currentUser == null) return false;
    final idx = userInventory.indexOf('item_xp_booster');
    if (idx == -1) return false;
    userInventory.removeAt(idx);
    _updatePerson(
      currentUser!.id,
      (p) => p.copyWith(inventory: List<String>.from(userInventory)),
    );
    xpBoostExpiresAt = DateTime.now().add(const Duration(hours: 24));
    notifyListeners();
    if (authRepo.isConnected) {
      authRepo.consumeInventoryItem('item_xp_booster').catchError((_) => null);
    }
    return true;
  }

  bool useQuestionBoost(String questionId) {
    if (currentUser == null) return false;
    final invIdx = userInventory.indexOf('item_question_boost');
    if (invIdx == -1) return false;
    final qIdx = questions.indexWhere((q) => q.id == questionId);
    if (qIdx == -1) return false;
    userInventory.removeAt(invIdx);
    _updatePerson(
      currentUser!.id,
      (p) => p.copyWith(inventory: List<String>.from(userInventory)),
    );
    final pinnedQ = questions.removeAt(qIdx).copyWith(isPinned: true);
    questions.insert(0, pinnedQ);
    notifyListeners();
    if (authRepo.isConnected) {
      authRepo.consumeInventoryItem('item_question_boost').catchError((_) => null);
    }
    return true;
  }

  static const int maxEquippedBadges = 3;

  Person? personForUser(String? userId) {
    if (userId == null || userId.isEmpty) return null;
    if (currentUser?.id == userId) return currentUser;
    for (final t in tutors) {
      if (t.id == userId) return t;
    }
    return _peerProfilesById[userId];
  }

  Future<Person?> loadPeerProfile(String userId) async {
    final existing = personForUser(userId);
    if (!authRepo.isConnected) return existing;
    final fetched = await authRepo.fetchProfile(userId);
    if (fetched != null) {
      _mergePeerProfile(fetched);
      notifyListeners();
      return fetched;
    }
    return existing;
  }

  void _mergePeerProfile(Person updated) {
    if (updated.id.isEmpty) return;
    _peerProfilesById[updated.id] = updated;
    if (currentUser?.id == updated.id) {
      final oldLevel = ScholarLevelInfo.fromXp(currentUser!.xp).level;
      currentUser = currentUser!.copyWith(
        xp: updated.xp > currentUser!.xp ? updated.xp : currentUser!.xp,
        campusPoints: updated.campusPoints > currentUser!.campusPoints
            ? updated.campusPoints
            : currentUser!.campusPoints,
        streak: updated.streak > currentUser!.streak ? updated.streak : currentUser!.streak,
      );
      final newInfo = ScholarLevelInfo.fromXp(currentUser!.xp);
      if (newInfo.level > oldLevel) {
        pendingLevelUp = newInfo;
      }
      _recomputeAchievements();
    }
    final tutorIdx = tutors.indexWhere((t) => t.id == updated.id);
    if (tutorIdx != -1) {
      tutors[tutorIdx] = tutors[tutorIdx].copyWith(
        equippedCosmetic: updated.equippedCosmetic,
        clearEquippedCosmetic: updated.equippedCosmetic == null,
        equippedBadges: updated.equippedBadges,
        isOnline: updated.isOnline,
        bio: updated.bio,
        xp: updated.xp,
        streak: updated.streak,
        avatarUrl: updated.avatarUrl,
      );
    }
  }

  void _ensureProfilesSubscribed() {
    if (_unsubscribeProfiles != null || !authRepo.isConnected) return;
    _unsubscribeProfiles = authRepo.subscribeToProfiles((updated) {
      _mergePeerProfile(updated);
      notifyListeners();
    });
  }

  void _ensureFeedSubscribed() {
    if (_unsubscribeFeed != null || !questionRepo.isConnected) return;
    _unsubscribeFeed = questionRepo.subscribeToFeed(
      onQuestionAdded: (q) {
        if (questions.any((existing) => existing.id == q.id)) return;
        final optIdx = questions.indexWhere(
          (existing) =>
              existing.id.startsWith('q_') &&
              existing.authorId == q.authorId &&
              existing.title == q.title,
        );
        final author = personForUser(q.authorId);
        final hydrated = q.copyWith(
          authorName: author?.displayName ?? q.authorName,
          authorAvatar: author?.avatarUrl ?? q.authorAvatar,
          authorVerified: author?.isVerified ?? q.authorVerified,
        );
        if (optIdx != -1) {
          questions[optIdx] = hydrated;
        } else {
          questions.insert(0, hydrated);
        }
        notifyListeners();
      },
      onAnswerAdded: (a) {
        if (answers.any((existing) => existing.id == a.id)) return;
        final optIdx = answers.indexWhere(
          (existing) =>
              existing.id.startsWith('ans_') &&
              existing.questionId == a.questionId &&
              existing.authorId == a.authorId &&
              existing.body == a.body,
        );
        final author = personForUser(a.authorId);
        final hydrated = a.copyWith(
          authorName: author?.displayName ?? a.authorName,
          authorAvatar: author?.avatarUrl ?? a.authorAvatar,
          authorVerified: author?.isVerified ?? a.authorVerified,
        );
        if (optIdx != -1) {
          answers[optIdx] = hydrated;
        } else {
          answers.add(hydrated);
          final qIdx = questions.indexWhere((q) => q.id == a.questionId);
          if (qIdx != -1) {
            questions[qIdx] = questions[qIdx].copyWith(
              answerCount: questions[qIdx].answerCount + 1,
            );
          }
        }
        notifyListeners();
      },
    );
  }

  String? cosmeticForUser(String? userId) => personForUser(userId)?.equippedCosmetic;

  String? avatarForUser(String? userId, {String? fallback}) {
    final live = personForUser(userId)?.avatarUrl;
    if (live != null && live.trim().isNotEmpty) return live;
    return fallback;
  }

  List<String> badgesForUser(String? userId) =>
      personForUser(userId)?.equippedBadges ?? const [];

  void equipCosmetic(String? itemId) {
    if (currentUser == null) return;
    if (itemId != null && !userInventory.contains(itemId)) return;
    final next = currentUser!.equippedCosmetic == itemId ? null : itemId;
    _updatePerson(
      currentUser!.id,
      (p) => p.copyWith(
        equippedCosmetic: next,
        clearEquippedCosmetic: next == null,
      ),
    );
    if (authRepo.isConnected) {
      authRepo
          .updateProfile(
            userId: currentUser!.id,
            equippedCosmetic: next,
            clearEquippedCosmetic: next == null,
          )
          .catchError((_) {});
    }
    _recomputeAchievements();
    notifyListeners();
  }

  /// Toggles an unlocked/claimed achievement badge on the user's public profile.
  /// Returns true if equipped/unequipped, false if at the max 3 limit.
  bool toggleEquippedBadge(String achievementId) {
    if (currentUser == null) return false;
    final achIdx = achievements.indexWhere((a) => a.id == achievementId);
    if (achIdx == -1) return false;
    final ach = achievements[achIdx];
    if (!ach.isClaimed && !ach.isCompleted) return false;

    final currentBadges = List<String>.from(currentUser!.equippedBadges);
    if (currentBadges.contains(achievementId)) {
      currentBadges.remove(achievementId);
    } else {
      if (currentBadges.length >= maxEquippedBadges) {
        setError('You can showcase up to $maxEquippedBadges badges on your profile.');
        return false;
      }
      currentBadges.add(achievementId);
    }

    _updatePerson(
      currentUser!.id,
      (p) => p.copyWith(equippedBadges: currentBadges),
    );
    if (authRepo.isConnected) {
      authRepo
          .updateProfile(
            userId: currentUser!.id,
            equippedBadges: currentBadges,
          )
          .catchError((_) {});
    }
    errorMessage = null;
    notifyListeners();
    return true;
  }

  void refreshAchievements() {
    _recomputeAchievements();
    notifyListeners();
  }

  void _recomputeAchievements() {
    final user = currentUser;
    if (user == null) return;

    final uid = user.id;
    final askedCount = questions.where((q) => q.authorId == uid).length;
    final userAnswers = answers.where((a) => a.authorId == uid).toList();
    final answersCount = userAnswers.length;
    final acceptedCount = userAnswers.where((a) => a.isBest).length;
    final sharedMaterialsCount = chatMessages
        .where((m) => m.senderId == uid && m.messageType == 'material')
        .length;
    final completedSessionsFromList = sessions
        .where((s) => (s.studentId == uid || s.tutorId == uid) && s.status == 'completed')
        .length;
    final completedSessionsCount =
        completedSessionsFromList > user.sessionCount ? completedSessionsFromList : user.sessionCount;
    final reviewCount = reviewsForTutor(uid).length;
    final hasCosmetic = (user.equippedCosmetic != null && user.equippedCosmetic!.isNotEmpty) ||
        userInventory.any((id) => shopItems.any((s) => s.id == id && s.category == ShopCategory.cosmetic));
    final hasCompleteProfile =
        (user.bio != null && user.bio!.trim().isNotEmpty) && user.subjects.length >= 2;
    final isUmVerified =
        user.isVerified || AuthRepository.isUmindanaoEmail(user.email ?? '');

    final progressById = <String, int>{
      'ach_first_question': askedCount,
      'ach_inquirer_5': askedCount,
      'ach_first_answer': answersCount,
      'ach_mentor_voice': answersCount,
      'ach_campus_sage': acceptedCount,
      'ach_resource_sharer': sharedMaterialsCount,
      'ach_first_session': completedSessionsCount,
      'ach_peer_scholar': completedSessionsCount,
      'ach_tutor_veteran': completedSessionsCount,
      'ach_top_rated': reviewCount,
      'ach_streak_3': user.streak,
      'ach_streak_5': user.streak,
      'ach_streak_14': user.streak,
      'ach_streak_30': user.streak,
      'ach_um_verified': isUmVerified ? 1 : 0,
      'ach_profile_pro': hasCompleteProfile ? 1 : 0,
      'ach_xp_500': user.xp,
      'ach_style_collector': hasCosmetic ? 1 : 0,
    };

    for (var i = 0; i < achievements.length; i++) {
      final ach = achievements[i];
      final live = progressById[ach.id];
      if (live == null) continue;
      // Never regress below seeded/existing progress so demo & claimed badges stay intact.
      final nextProgress = live > ach.currentProgress ? live : ach.currentProgress;
      final clamped = nextProgress > ach.targetProgress ? ach.targetProgress : nextProgress;
      if (clamped != ach.currentProgress) {
        achievements[i] = ach.copyWith(currentProgress: clamped);
      }
    }
  }

  void _awardXpToCurrentUser(
    int baseXp, {
    int bonusPoints = 0,
    bool applyBooster = true,
    String? claimedAchievementId,
  }) {
    final user = currentUser;
    if (user == null) return;
    final oldLevel = ScholarLevelInfo.fromXp(user.xp).level;
    final earnedXp = (applyBooster && hasDoubleXpActive) ? baseXp * 2 : baseXp;
    final newXp = user.xp + earnedXp;

    _updatePerson(
      user.id,
      (p) => p.copyWith(
        xp: newXp,
        campusPoints: p.campusPoints + bonusPoints,
        claimedAchievements: claimedAchievementId != null &&
                !p.claimedAchievements.contains(claimedAchievementId)
            ? [...p.claimedAchievements, claimedAchievementId]
            : p.claimedAchievements,
      ),
    );

    if (authRepo.isConnected &&
        (earnedXp > 0 || bonusPoints > 0 || claimedAchievementId != null)) {
      authRepo
          .awardProgress(
            xp: earnedXp,
            campusPoints: bonusPoints,
            claimedAchievementId: claimedAchievementId,
          )
          .catchError((_) => null);
    }

    final newInfo = ScholarLevelInfo.fromXp(newXp);
    if (newInfo.level > oldLevel) {
      pendingLevelUp = newInfo;
      notifications.insert(
        0,
        AppNotification(
          id: _uniqueId('notif'),
          recipientId: user.id,
          actorId: user.id,
          actorName: 'Aqentra Level System',
          type: 'level_up',
          payload: {
            'message':
                '${newInfo.rankEmoji} Level Up! You reached Level ${newInfo.level} · ${newInfo.rankTitle}!',
          },
          createdAt: DateTime.now(),
        ),
      );
    }
  }

  bool claimAchievement(String achievementId) {
    if (currentUser == null) return false;
    final idx = achievements.indexWhere((a) => a.id == achievementId);
    if (idx == -1) return false;
    final ach = achievements[idx];
    if (!ach.canClaim) return false;

    achievements[idx] = ach.copyWith(isClaimed: true);

    _awardXpToCurrentUser(
      ach.rewardXp,
      bonusPoints: ach.rewardCoins,
      applyBooster: false,
      claimedAchievementId: achievementId,
    );
    _recomputeAchievements();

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
        .where(
          (m) =>
              userSessionIds.contains(m.sessionId) &&
              m.senderId != currentUserId &&
              m.status != 'seen',
        )
        .length;
  }

  List<TutoringSession> get userSessions {
    return sessions
        .where((s) => s.studentId == currentUserId || s.tutorId == currentUserId)
        .toList();
  }

  Set<String> _peerSessionIdsFor(String sessionId) {
    final target = sessions.where((s) => s.id == sessionId).firstOrNull;
    if (target == null) return {sessionId};
    return sessions
        .where((s) => s.tutorId == target.tutorId && s.studentId == target.studentId)
        .map((s) => s.id)
        .toSet();
  }

  ChatMessage? getLastMessageForSession(String sessionId) {
    final ids = _peerSessionIdsFor(sessionId);
    final msgs = chatMessages.where((m) => ids.contains(m.sessionId)).toList();
    if (msgs.isEmpty) return null;
    return msgs.reduce((a, b) => a.createdAt.isAfter(b.createdAt) ? a : b);
  }

  int getUnreadCountForSession(String sessionId) {
    final ids = _peerSessionIdsFor(sessionId);
    return chatMessages
        .where(
          (m) =>
              ids.contains(m.sessionId) &&
              m.senderId != currentUserId &&
              m.status != 'seen',
        )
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
          _hydrateInventoryFromCurrentUser();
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
    final uid = currentUserId;
    if (authRepo.isConnected) {
      if (uid != null) {
        authRepo.setOnlineStatus(uid, false).catchError((_) {});
      }
      authRepo.signOut().catchError((_) {});
    }
    _cancelAutoReconnect();
    pendingVerificationEmail = null;
    _pendingSignupPassword = null;
    currentUserId = null;
    currentUser = null;
    userInventory = [];
    xpBoostExpiresAt = null;
    pendingLevelUp = null;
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
      _recomputeAchievements();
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
    _awardXpToCurrentUser(15, bonusPoints: 5);
    _recomputeAchievements();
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
          .then((saved) {
            if (saved == null) return null;
            final idx = questions.indexWhere((q) => q.id == newQ.id);
            if (idx != -1) {
              questions[idx] = saved.copyWith(
                authorAvatar: saved.authorAvatar ?? newQ.authorAvatar,
                academicLevel: saved.academicLevel ?? newQ.academicLevel,
              );
              notifyListeners();
            }
            return saved;
          })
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

  Future<void> loadAnswersForQuestion(String questionId) async {
    if (!questionRepo.isConnected) return;
    try {
      final fetched = await questionRepo.fetchAnswers(questionId);
      if (fetched.isEmpty) return;
      var changed = false;
      for (final ans in fetched) {
        final idx = answers.indexWhere((a) => a.id == ans.id);
        if (idx == -1) {
          answers.add(ans);
          changed = true;
        } else {
          answers[idx] = ans;
          changed = true;
        }
      }
      if (changed) {
        _recomputeAchievements();
        notifyListeners();
      }
    } catch (_) {}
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
    _awardXpToCurrentUser(30, bonusPoints: 15);
    _recomputeAchievements();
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
          .then((saved) {
            if (saved == null) return null;
            final idx = answers.indexWhere((a) => a.id == newAns.id);
            if (idx != -1) {
              answers[idx] = saved.copyWith(
                authorAvatar: saved.authorAvatar ?? newAns.authorAvatar,
              );
              notifyListeners();
            }
            return saved;
          })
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
    _awardXpToCurrentUser(10);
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
    if (questionRepo.isConnected) {
      questionRepo.deleteQuestion(questionId).catchError((_) => false);
    }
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
      if (questionRepo.isConnected) {
        questionRepo
            .updateQuestion(
              questionId: questionId,
              title: title,
              body: body,
              subject: subject,
            )
            .catchError((_) => false);
      }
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
      if (questionRepo.isConnected) {
        questionRepo
            .updateAnswer(answerId: answerId, body: body)
            .catchError((_) => false);
      }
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
    int durationMinutes = 60,
    bool isFlexibleSchedule = false,
    String paymentMethod = 'Wallet',
  }) {
    final safeDuration = durationMinutes > 0 ? durationMinutes : 60;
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

    final isDirectPay = isPaid && paymentMethod != 'Wallet';
    if (isPaid && !isDirectPay) {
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
          walletBalance: isDirectPay
              ? p.walletBalance
              : _roundCurrency(p.walletBalance - totalAmount),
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
          description: isDirectPay
              ? 'Direct $paymentMethod escrow hold for $subject session with ${tutor.displayName}'
              : 'Escrow hold for $subject session with ${tutor.displayName}',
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
            paymentMethod: paymentMethod,
          )
          .catchError((_) => null);
    }

    return true;
  }

  final Map<String, List<({DateTime scheduledAt, int durationMinutes})>>
      _remoteBusySlotsByTutor = {};

  Future<void> loadTutorBusySlots(String tutorId) async {
    if (!tutoringRepo.isConnected) return;
    final slots = await tutoringRepo.fetchTutorBusySlots(
      tutorId,
      from: DateTime.now().subtract(const Duration(days: 1)),
      to: DateTime.now().add(const Duration(days: 21)),
    );
    _remoteBusySlotsByTutor[tutorId] = slots;
    notifyListeners();
  }

  TutoringSession? findTutorScheduleConflict(
    String tutorId,
    DateTime startAt,
    int durationMinutes, {
    String? excludeSessionId,
  }) {
    final safeDur = durationMinutes > 0 ? durationMinutes : 60;
    final endAt = startAt.add(Duration(minutes: safeDur));
    for (final s in sessions) {
      if (s.tutorId != tutorId) continue;
      if (excludeSessionId != null && s.id == excludeSessionId) continue;
      if (s.status != 'accepted') continue;
      final sStart = s.scheduledAt;
      final sEnd = sStart.add(Duration(minutes: s.durationMinutes > 0 ? s.durationMinutes : 60));
      if (startAt.isBefore(sEnd) && endAt.isAfter(sStart)) {
        return s;
      }
    }
    for (final b in _remoteBusySlotsByTutor[tutorId] ?? const []) {
      final bEnd = b.scheduledAt.add(Duration(minutes: b.durationMinutes > 0 ? b.durationMinutes : 60));
      if (startAt.isBefore(bEnd) && endAt.isAfter(b.scheduledAt)) {
        return TutoringSession(
          id: 'busy_${b.scheduledAt.millisecondsSinceEpoch}',
          tutorId: tutorId,
          tutorName: 'Tutor',
          studentId: '',
          studentName: 'Another student',
          subject: '',
          description: '',
          scheduledAt: b.scheduledAt,
          durationMinutes: b.durationMinutes,
          status: 'accepted',
        );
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

    for (final b in _remoteBusySlotsByTutor[tutorId] ?? const []) {
      final sameDay = b.scheduledAt.year == date.year &&
          b.scheduledAt.month == date.month &&
          b.scheduledAt.day == date.day;
      if (!sameDay) continue;
      final alreadyInSessions = list.any(
        (s) => s.scheduledAt.isAtSameMomentAs(b.scheduledAt),
      );
      if (!alreadyInSessions) {
        list.add(
          TutoringSession(
            id: 'busy_${b.scheduledAt.millisecondsSinceEpoch}',
            tutorId: tutorId,
            tutorName: 'Tutor',
            studentId: '',
            studentName: 'Booked',
            subject: '',
            description: '',
            scheduledAt: b.scheduledAt,
            durationMinutes: b.durationMinutes,
            status: 'accepted',
          ),
        );
      }
    }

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

    if (tutoringRepo.isConnected) {
      tutoringRepo.rescheduleSession(sessionId, newScheduledAt).catchError((_) => null);
    }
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
    if (currentUserId != null &&
        currentUserId == session.tutorId &&
        !(currentUser?.isAdmin ?? false)) {
      setError('Only the student can mark the session complete to release escrow.');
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
    _awardXpToCurrentUser(50);
    _recomputeAchievements();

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

  bool requestTutorWithdrawal(
    double amount, {
    String account = 'GCash',
    String? payoutQrUrl,
  }) {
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
        payoutQrUrl: payoutQrUrl,
        status: 'pending',
        createdAt: DateTime.now(),
      ),
    );

    errorMessage = null;
    notifyListeners();

    if (walletRepo.isConnected) {
      walletRepo
          .requestWithdrawal(
            amount: safeAmount,
            account: account,
            payoutQrUrl: payoutQrUrl,
          )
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
    String? replyToMessageId,
    String? replyToSenderName,
    String? replyToBody,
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
      status: tutoringRepo.isConnected ? 'sent' : 'delivered',
      replyToMessageId: replyToMessageId,
      replyToSenderName: replyToSenderName,
      replyToBody: replyToBody,
    );
    chatMessages.add(newMsg);

    if (messageType == 'material' && attachmentTitle != null) {
      final sessionMatch = sessions.where((s) => s.id == sessionId);
      final subject = sessionMatch.isNotEmpty ? sessionMatch.first.subject : 'General';
      _recomputeAchievements();
      addResource(
        title: attachmentTitle,
        subject: subject,
        resourceType: attachmentType ?? 'Notes',
        fileUrl: attachmentUrl ?? 'https://umindanao.edu.ph/files/material.pdf',
      );
    } else {
      notifyListeners();
    }

    if (tutoringRepo.isConnected && currentUserId != null) {
      tutoringRepo
          .sendMessage(
            sessionId: sessionId,
            senderId: currentUserId!,
            text: text,
            messageType: messageType,
            isCodeSnippet: messageType == 'code',
            attachmentTitle: attachmentTitle,
            attachmentType: attachmentType,
            attachmentUrl: attachmentUrl,
            replyToMessageId: replyToMessageId,
            replyToSenderName: replyToSenderName,
            replyToBody: replyToBody,
            rethrowOnError: true,
          )
          .then((saved) {
            if (saved == null) return;
            final alreadyHasSaved = chatMessages.any((m) => m.id == saved.id);
            final tempIdx = chatMessages.indexWhere((m) => m.id == newMsg.id);
            if (alreadyHasSaved) {
              if (tempIdx != -1) {
                chatMessages.removeAt(tempIdx);
                notifyListeners();
              }
            } else if (tempIdx != -1) {
              chatMessages[tempIdx] = saved;
              notifyListeners();
            }
          })
          .catchError((Object e) {
            reportBackendWriteError(e, actionLabel: 'Send message');
            return null;
          });
    }
  }

  bool editChatMessage(String messageId, String newBody) {
    final trimmed = newBody.trim();
    if (trimmed.isEmpty) return false;
    final idx = chatMessages.indexWhere((m) => m.id == messageId);
    if (idx == -1) return false;
    final existing = chatMessages[idx];
    if (currentUserId != null && existing.senderId != currentUserId) return false;
    if (existing.messageType == 'system' || existing.messageType == 'material') {
      return false;
    }

    chatMessages[idx] = existing.copyWith(
      body: trimmed,
      isEdited: true,
      editedAt: DateTime.now(),
    );
    notifyListeners();

    if (tutoringRepo.isConnected && currentUserId != null) {
      tutoringRepo
          .editMessage(
            messageId: messageId,
            senderId: currentUserId!,
            newText: trimmed,
          )
          .catchError((_) => null);
    }
    return true;
  }

  bool markAttachmentHelpful(String messageId) {
    final idx = chatMessages.indexWhere((m) => m.id == messageId);
    if (idx == -1) return false;
    final msg = chatMessages[idx];
    if (msg.messageType != 'material' || msg.isHelpful) return false;
    if (currentUserId != null && msg.senderId == currentUserId) return false;

    chatMessages[idx] = msg.copyWith(isHelpful: true);
    _updatePerson(
      msg.senderId,
      (p) => p.copyWith(
        xp: p.xp + 20,
        campusPoints: p.campusPoints + 5,
      ),
    );
    notifyListeners();

    if (tutoringRepo.isConnected) {
      tutoringRepo.markAttachmentHelpful(messageId).catchError((_) => null);
    }
    return true;
  }

  void markChatMessagesSeen(String sessionId) {
    final viewerId = currentUserId;
    if (viewerId == null) return;
    var changed = false;
    final now = DateTime.now();
    for (var i = 0; i < chatMessages.length; i++) {
      final m = chatMessages[i];
      if (m.sessionId == sessionId &&
          m.senderId != viewerId &&
          m.status != 'seen') {
        chatMessages[i] = m.copyWith(status: 'seen', seenAt: now);
        changed = true;
      }
    }
    if (changed) {
      notifyListeners();
    }
    if (tutoringRepo.isConnected) {
      tutoringRepo.markSessionMessagesSeen(
        sessionId: sessionId,
        viewerId: viewerId,
      );
    }
  }

  void subscribeToChat(String sessionId) {
    if (tutoringRepo.isConnected) {
      // Load saved chat history from Supabase for this session (and all peer sessions)
      final targetSession = sessions.where((s) => s.id == sessionId).firstOrNull;
      final sessionIdsToLoad = targetSession != null
          ? sessions
              .where((s) =>
                  s.tutorId == targetSession.tutorId &&
                  s.studentId == targetSession.studentId)
              .map((s) => s.id)
              .toSet()
          : <String>{sessionId};
      for (final sid in sessionIdsToLoad) {
        tutoringRepo.fetchChatMessages(sid).then((fetched) {
          if (fetched.isEmpty) return;
          var changed = false;
          for (final msg in fetched) {
            final idx = chatMessages.indexWhere((m) => m.id == msg.id);
            if (idx == -1) {
              chatMessages.add(msg);
              changed = true;
            }
          }
          if (changed) {
            chatMessages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
            notifyListeners();
          }
        }).catchError((_) {});
      }

      tutoringRepo.subscribeToChatMessages(
        sessionId: sessionId,
        onMessageReceived: (message) {
          if (chatMessages.any((m) => m.id == message.id)) return;
          final optimisticIdx = chatMessages.indexWhere(
            (m) =>
                m.id.startsWith('msg_') &&
                m.sessionId == message.sessionId &&
                m.senderId == message.senderId &&
                m.body == message.body &&
                message.createdAt.difference(m.createdAt).inSeconds.abs() <= 30,
          );
          if (optimisticIdx != -1) {
            chatMessages[optimisticIdx] = message;
            notifyListeners();
            return;
          }
          chatMessages.add(message);
          notifyListeners();
        },
        onMessageUpdated: (updated) {
          final idx = chatMessages.indexWhere((m) => m.id == updated.id);
          if (idx != -1) {
            chatMessages[idx] = chatMessages[idx].copyWith(
              body: updated.body,
              isEdited: updated.isEdited,
              editedAt: updated.editedAt,
              isHelpful: updated.isHelpful,
              status: updated.status,
              seenAt: updated.seenAt,
            );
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
    final person = personForUser(peerId);
    if (person != null && person.isOnline) return true;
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
    _awardXpToCurrentUser(25);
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
    if (targetType == 'question') {
      final qIdx = questions.indexWhere((q) => q.id == targetId);
      if (qIdx != -1) {
        final q = questions[qIdx];
        final nextFlags = q.flagCount + 1;
        final nextFlagged = q.isFlagged || nextFlags >= 3;
        questions[qIdx] = q.copyWith(
          flagCount: nextFlags,
          isFlagged: nextFlagged,
        );
        if (adminRepo.isConnected) {
          adminRepo
              .setQuestionFlagStatus(
                targetId,
                isFlagged: nextFlagged,
                flagCount: nextFlags,
              )
              .catchError((_) {});
        }
      }
    }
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
    if (!(currentUser?.canModerate ?? false)) return;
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
      if (r.targetType == 'question') {
        final qIdx = questions.indexWhere((q) => q.id == r.targetId);
        if (qIdx != -1) {
          questions[qIdx] = questions[qIdx].copyWith(isFlagged: false, flagCount: 0);
          if (adminRepo.isConnected) {
            adminRepo
                .setQuestionFlagStatus(r.targetId, isFlagged: false, flagCount: 0)
                .catchError((_) {});
          }
        }
      }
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

  void warnReportedAuthor(String reportId) {
    if (!(currentUser?.canModerate ?? false)) return;
    final idx = reports.indexWhere((r) => r.id == reportId);
    if (idx == -1) return;
    final r = reports[idx];
    String? authorId;
    if (r.targetType == 'question') {
      authorId = questions.where((q) => q.id == r.targetId).firstOrNull?.authorId;
    } else if (r.targetType == 'answer') {
      authorId = answers.where((a) => a.id == r.targetId).firstOrNull?.authorId;
    }
    if (authorId != null && authorId.isNotEmpty) {
      notifications.insert(
        0,
        AppNotification(
          id: _uniqueId('notif'),
          recipientId: authorId,
          actorId: currentUserId ?? 'moderator',
          actorName: 'Campus Moderator',
          type: 'system',
          payload: {
            'message':
                '⚠ Moderator Warning: Your ${r.targetType} was flagged for "${r.reason}". Please follow campus guidelines.',
          },
          createdAt: DateTime.now(),
        ),
      );
      notifyListeners();
    }
  }

  void toggleModeratorRole(String userId) {
    if (!(currentUser?.isAdmin ?? false)) return;
    final adminIdx = _adminUsers.indexWhere((u) => u.id == userId);
    if (adminIdx == -1) return;
    final nextMod = !_adminUsers[adminIdx].isModerator;
    _adminUsers[adminIdx] = _adminUsers[adminIdx].copyWith(isModerator: nextMod);
    _updatePerson(userId, (p) => p.copyWith(isModerator: nextMod));
    notifyListeners();
    if (adminRepo.isConnected) {
      adminRepo
          .setModeratorRole(userId, nextMod, rethrowOnError: true)
          .catchError((Object e) {
            reportBackendWriteError(e, actionLabel: 'Moderator role update');
          });
    }
  }

  void removeReportedContent(String id) {
    if (!(currentUser?.canModerate ?? false)) return;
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
    _unsubscribeProfiles?.call();
    _unsubscribeProfiles = null;
    _unsubscribeFeed?.call();
    _unsubscribeFeed = null;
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
