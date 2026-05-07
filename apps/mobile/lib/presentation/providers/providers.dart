import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../core/storage/secure_storage.dart';

// ── Auth State ─────────────────────────────────────────────
final authStateProvider = FutureProvider<UserModel?>((ref) async {
  final storage = ref.read(secureStorageActionsProvider);
  final isLoggedIn = await storage.isLoggedIn;
  if (!isLoggedIn) return null;
  final id    = await storage.userId;
  final phone = await storage.userPhone;
  final name  = await storage.userName;
  if (id == null || phone == null || name == null) return null;
  return UserModel(id: id, phone: phone, name: name);
});

// ── Auth Notifier ──────────────────────────────────────────
class AuthNotifier extends StateNotifier<AsyncValue<UserModel?>> {
  final AuthRepository _repo;
  final Ref _ref;
  AuthNotifier(this._repo, this._ref) : super(const AsyncValue.loading()) {
    _init();
  }

  Future<void> _init() async {
    final storage = _ref.read(secureStorageActionsProvider);
    final isLoggedIn = await storage.isLoggedIn;
    if (!isLoggedIn) {
      state = const AsyncValue.data(null);
      return;
    }
    final id = await storage.userId;
    final phone = await storage.userPhone;
    final name = await storage.userName;
    state = AsyncValue.data(id != null ? UserModel(id: id, phone: phone!, name: name!) : null);
  }

  Future<void> sendOtp(String phone) => _repo.sendOtp(phone);

  Future<void> register({
    required String phone, required String name, required String otp,
    String language = 'ta', String? district,
  }) async {
    state = const AsyncValue.loading();
    try {
      final user = await _repo.register(phone: phone, name: name, otp: otp, language: language, district: district);
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> login({required String phone, required String otp}) async {
    state = const AsyncValue.loading();
    try {
      final user = await _repo.login(phone: phone, otp: otp);
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    state = const AsyncValue.data(null);
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, AsyncValue<UserModel?>>((ref) =>
  AuthNotifier(ref.read(authRepositoryProvider), ref)
);

// ── Triage Chat State ──────────────────────────────────────
// ConversationState is defined in models.dart

/// Strip markdown fences, control chars, and lone surrogates to prevent UTF-16 crashes
String _sanitizeText(String text) {
  var s = text;
  // Remove ```json ... ``` code fence wrappers
  final fencePattern = RegExp(r'^```(?:json)?\s*\n?([\s\S]*?)\n?\s*```$');
  final fenceMatch = fencePattern.firstMatch(s.trim());
  if (fenceMatch != null) {
    s = fenceMatch.group(1) ?? s;
  }
  // Strip any remaining ``` markers
  s = s.replaceAll('```json', '').replaceAll('```', '');
  // Remove control characters (except newline, carriage return, tab)
  s = s.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');
  // Replace lone surrogates with Unicode replacement character
  final codeUnits = s.codeUnits.map((cu) {
    // High surrogate without matching low surrogate
    if (cu >= 0xD800 && cu <= 0xDBFF) return 0xFFFD;
    // Low surrogate without matching high surrogate  
    if (cu >= 0xDC00 && cu <= 0xDFFF) return 0xFFFD;
    return cu;
  }).toList();
  return String.fromCharCodes(codeUnits).trim();
}

class TriageChatNotifier extends StateNotifier<ConversationState> {
  final TriageRepository _repo;
  TriageChatNotifier(this._repo) : super(const ConversationState());

  /// Start a fresh conversation
  void newConversation() => state = const ConversationState();

  /// Load an existing conversation from the database
  Future<void> loadConversation(String sessionId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final detail = await _repo.getConversation(sessionId);
      state = ConversationState(
        currentSessionId: sessionId,
        messages: detail.messages,
        riskLevel: detail.session.riskLevel,
        isComplete: detail.session.riskLevel != 'unknown',
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Send a text message with optimistic UI update
  Future<TriageResponse?> sendMessage(String message, {String language = 'ta', Duration? timeout}) async {
    // Optimistic: add user message instantly
    final userMsg = ChatMessage(
      id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
      role: 'user',
      content: message,
      createdAt: DateTime.now(),
    );
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      messages: [...state.messages, userMsg],
    );

    try {
      final response = await _repo.sendMessage(
        message: message,
        sessionId: state.currentSessionId,
        language: language,
        timeout: timeout,
      );

      // Add AI response message — use correct language reply + triage metadata
      final aiMsg = ChatMessage(
        id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
        role: 'assistant',
        content: _sanitizeText(language == 'en' ? response.replyEn : response.replyTa),
        createdAt: DateTime.now(),
        riskLevel: response.riskLevel,
        severityScore: response.severityScore,
        emotionFlag: response.emotionFlag,
        possibleCategories: response.possibleCategories,
        safeActions: language == 'en' ? response.safeActionsEn : response.safeActionsTa,
        followUpQuestion: response.followUpQuestion,
        isTriageComplete: response.isComplete,
      );

      state = state.copyWith(
        isLoading: false,
        currentSessionId: response.sessionId,
        riskLevel: response.riskLevel,
        isComplete: response.isComplete,
        messages: [...state.messages, aiMsg],
        lastLiveAIMessageId: aiMsg.id,
      );
      return response;
    } catch (e) {
      debugPrint('[TRIAGE] sendMessage error: $e');
      state = state.copyWith(isLoading: false, error: e.toString());
      return null;
    }
  }

  /// Delete a conversation
  Future<void> deleteConversation(String sessionId) async {
    try {
      await _repo.deleteConversation(sessionId);
      // If we just deleted the current conversation, reset
      if (state.currentSessionId == sessionId) {
        state = const ConversationState();
      }
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  /// Reset the current state
  void reset() => state = const ConversationState();
}

final triageChatProvider = StateNotifierProvider<TriageChatNotifier, ConversationState>((ref) =>
  TriageChatNotifier(ref.read(triageRepositoryProvider))
);

// ── Triage History (Sidebar) ──────────────────────────────
class TriageHistoryNotifier extends StateNotifier<AsyncValue<List<TriageSessionSummary>>> {
  final TriageRepository _repo;
  TriageHistoryNotifier(this._repo) : super(const AsyncValue.loading());

  Future<void> loadHistory({bool silent = false}) async {
    // Only show loading spinner on first load, silently refresh otherwise
    if (!silent && state is! AsyncData) {
      state = const AsyncValue.loading();
    }
    try {
      final history = await _repo.getHistory();
      print('[HISTORY] Loaded ${history.length} sessions');
      for (final s in history) {
        print('[HISTORY]   - ${s.id}: ${s.displayTitle} (${s.riskLevel})');
      }
      state = AsyncValue.data(history);
    } catch (e, st) {
      print('[HISTORY] Error loading: $e');
      // On silent refresh, keep existing data if available
      if (silent && state is AsyncData) return;
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> search(String query) async {
    if (query.trim().isEmpty) {
      return loadHistory();
    }
    state = const AsyncValue.loading();
    try {
      final results = await _repo.searchConversations(query);
      state = AsyncValue.data(results);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> deleteSession(String sessionId) async {
    try {
      await _repo.deleteConversation(sessionId);
      // Remove from local list
      state.whenData((sessions) {
        state = AsyncValue.data(
          sessions.where((s) => s.id != sessionId).toList(),
        );
      });
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Group sessions by date period for sidebar display
  static Map<String, List<TriageSessionSummary>> groupByDate(List<TriageSessionSummary> sessions) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekAgo = today.subtract(const Duration(days: 7));
    final monthAgo = today.subtract(const Duration(days: 30));

    final groups = <String, List<TriageSessionSummary>>{
      'Today': [],
      'Last 7 Days': [],
      'Last 30 Days': [],
      'Older': [],
    };

    for (final s in sessions) {
      if (s.sessionStart.isAfter(today)) {
        groups['Today']!.add(s);
      } else if (s.sessionStart.isAfter(weekAgo)) {
        groups['Last 7 Days']!.add(s);
      } else if (s.sessionStart.isAfter(monthAgo)) {
        groups['Last 30 Days']!.add(s);
      } else {
        groups['Older']!.add(s);
      }
    }

    // Remove empty groups
    groups.removeWhere((_, v) => v.isEmpty);
    return groups;
  }
}

final triageHistoryProvider = StateNotifierProvider<TriageHistoryNotifier, AsyncValue<List<TriageSessionSummary>>>((ref) =>
  TriageHistoryNotifier(ref.read(triageRepositoryProvider))
);

// Legacy alias for backward compatibility during migration
final triageNotifierProvider = triageChatProvider;

// ── Blood State ────────────────────────────────────────────
class BloodNotifier extends StateNotifier<AsyncValue<BloodMatchResult?>> {
  final BloodRepository _repo;
  BloodNotifier(this._repo) : super(const AsyncValue.data(null));

  Future<void> createRequest({
    required String bloodGroup, required int units,
    required double lat, required double lng,
    required String urgency,
    required String hospitalName, required String patientName, String? district, String? address,
  }) async {
    state = const AsyncValue.loading();
    try {
      final result = await _repo.createRequest(
        bloodGroup: bloodGroup, units: units,
        lat: lat, lng: lng, urgency: urgency,
        hospitalName: hospitalName, patientName: patientName,
        district: district, address: address,
      );
      state = AsyncValue.data(result);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final bloodNotifierProvider = StateNotifierProvider<BloodNotifier, AsyncValue<BloodMatchResult?>>((ref) =>
  BloodNotifier(ref.read(bloodRepositoryProvider))
);

final donorNotificationsProvider = FutureProvider<List<DonorNotification>>((ref) async {
  return ref.read(bloodRepositoryProvider).getNotifications();
});

final bloodDashboardStatsProvider = FutureProvider<BloodDashboardStats>((ref) async {
  return ref.read(bloodRepositoryProvider).getDashboardStats();
});

final donorProfileProvider = FutureProvider<DonorProfile>((ref) async {
  return ref.read(bloodRepositoryProvider).getDonorProfile();
});

final requestHistoryProvider = FutureProvider<List<RequestHistoryItem>>((ref) async {
  return ref.read(bloodRepositoryProvider).getRequestHistory();
});

final leaderboardProvider = FutureProvider<List<LeaderboardEntry>>((ref) async {
  return ref.read(bloodRepositoryProvider).getLeaderboard();
});

final bloodCampaignsProvider = FutureProvider<List<BloodCampaign>>((ref) async {
  return ref.read(bloodRepositoryProvider).getCampaigns();
});

final recentTransactionsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return ref.read(bloodRepositoryProvider).getRecentTransactions();
});

// ── Nutrition State ────────────────────────────────────────
class NutritionNotifier extends StateNotifier<AsyncValue<FoodAnalysis?>> {
  final NutritionRepository _repo;
  NutritionNotifier(this._repo) : super(const AsyncValue.data(null));

  Future<void> logFood({
    String? foodText, String? imageBase64,
    required String mealType, required String inputMethod,
    String language = 'ta',
  }) async {
    state = const AsyncValue.loading();
    try {
      final analysis = await _repo.logFood(
        foodText: foodText, imageBase64: imageBase64,
        mealType: mealType, inputMethod: inputMethod,
        language: language,
      );
      state = AsyncValue.data(analysis);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final nutritionNotifierProvider = StateNotifierProvider<NutritionNotifier, AsyncValue<FoodAnalysis?>>((ref) =>
  NutritionNotifier(ref.read(nutritionRepositoryProvider))
);

final todaySummaryProvider = FutureProvider<TodaySummary>((ref) async {
  return ref.read(nutritionRepositoryProvider).getTodaySummary();
});

final weeklySummaryProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return ref.read(nutritionRepositoryProvider).getWeeklySummary();
});

final mealHistoryProvider = FutureProvider.family<({List<MealHistoryItem> items, int total, bool hasMore}), Map<String, dynamic>>((ref, params) async {
  return ref.read(nutritionRepositoryProvider).getMealHistory(
    page: params['page'] as int? ?? 1,
    limit: params['limit'] as int? ?? 20,
    mealType: params['meal_type'] as String?,
  );
});

final dailyTipsProvider = FutureProvider<List<NutritionTip>>((ref) async {
  return ref.read(nutritionRepositoryProvider).getDailyTips();
});

final habitStreakProvider = FutureProvider<HabitStreak>((ref) async {
  return ref.read(nutritionRepositoryProvider).getHabitStreak();
});

final nutritionProfileProvider = FutureProvider<NutritionProfileData>((ref) async {
  return ref.read(nutritionRepositoryProvider).getProfile();
});

