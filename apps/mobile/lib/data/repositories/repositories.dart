import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage.dart';
import '../models/models.dart';

final authRepositoryProvider = Provider((ref) => AuthRepository(
  ref.read(apiClientProvider),
  ref.read(secureStorageActionsProvider),
));

class AuthRepository {
  final ApiClient _api;
  final SecureStorageActions _storage;
  AuthRepository(this._api, this._storage);

  Future<void> sendOtp(String phone) async {
    await _api.post('/api/v1/auth/send-otp', {'phone': phone});
  }

  Future<UserModel> register({
    required String phone, required String name, required String otp,
    String language = 'ta', String? district,
  }) async {
    final res = await _api.post('/api/v1/auth/register', {
      'phone': phone, 'name': name, 'otp': otp, 'language': language,
      if (district != null) 'district': district,
    });
    final data = res.data as Map<String, dynamic>;
    final user = UserModel.fromJson(data['user']);
    await _storage.saveAuth(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
      userId: user.id, phone: user.phone, name: user.name,
    );
    return user;
  }

  Future<UserModel> login({required String phone, required String otp}) async {
    final res = await _api.post('/api/v1/auth/login', {'phone': phone, 'otp': otp});
    final data = res.data as Map<String, dynamic>;
    final user = UserModel.fromJson(data['user']);
    await _storage.saveAuth(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
      userId: user.id, phone: user.phone, name: user.name,
    );
    return user;
  }

  Future<void> logout() async {
    final rt = await _storage.refreshToken;
    try { await _api.post('/api/v1/auth/logout', {'refreshToken': rt}); } catch (_) {}
    await _storage.clearAuth();
  }
}

final triageRepositoryProvider = Provider((ref) => TriageRepository(ref.read(apiClientProvider)));

class TriageRepository {
  final ApiClient _api;
  TriageRepository(this._api);

  Future<TriageResponse> sendMessage({
    required String message,
    String? sessionId,
    String language = 'ta',
    Duration? timeout,
  }) async {
    final res = await _api.post(
      '/api/v1/triage/chat',
      {
        'message': message,
        if (sessionId != null) 'session_id': sessionId,
        'language': language,
      },
      timeout != null
        ? Options(receiveTimeout: timeout)
        : null,
    );
    return TriageResponse.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<TriageSessionSummary>> getHistory() async {
    final res = await _api.get('/api/v1/triage/history');
    final data = res.data as Map<String, dynamic>;
    print('[HISTORY_REPO] Raw response: ${data['history']}');
    return (data['history'] as List).map((j) => TriageSessionSummary.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<ConversationDetail> getConversation(String sessionId) async {
    final res = await _api.get('/api/v1/triage/session/$sessionId');
    return ConversationDetail.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<TriageSessionSummary>> searchConversations(String query) async {
    final res = await _api.get('/api/v1/triage/search', params: {'q': query});
    final data = res.data as Map<String, dynamic>;
    return (data['results'] as List)
      .map((j) => TriageSessionSummary.fromJson(j as Map<String, dynamic>))
      .toList();
  }

  Future<void> deleteConversation(String sessionId) async {
    await _api.delete('/api/v1/triage/session/$sessionId');
  }
}

final bloodRepositoryProvider = Provider((ref) => BloodRepository(ref.read(apiClientProvider)));

class BloodRepository {
  final ApiClient _api;
  BloodRepository(this._api);

  // ── Donor ────────────────────────────────────────────────
  Future<void> registerDonor({
    required String bloodGroup, required double lat, required double lng,
    String? district, String? address, String? lastDonationDate, String? contactPhone,
    double? maxTravelKm,
  }) async {
    await _api.post('/api/v1/blood/donor/register', {
      'blood_group': bloodGroup, 'lat': lat, 'lng': lng,
      if (district != null) 'district': district,
      if (address != null) 'address': address,
      if (lastDonationDate != null) 'last_donation_date': lastDonationDate,
      if (contactPhone != null) 'contact_phone': contactPhone,
      if (maxTravelKm != null) 'max_travel_km': maxTravelKm,
    });
  }

  Future<void> setAvailability(bool isAvailable) async {
    await _api.patch('/api/v1/blood/donor/availability', {'is_available': isAvailable});
  }

  Future<List<DonorNotification>> getNotifications() async {
    final res = await _api.get('/api/v1/blood/donor/notifications');
    final data = res.data as Map<String, dynamic>;
    return (data['notifications'] as List).map((j) => DonorNotification.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<DonorProfile> getDonorProfile() async {
    final res = await _api.get('/api/v1/blood/donor/profile');
    return DonorProfile.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<LeaderboardEntry>> getLeaderboard({String? district}) async {
    final res = await _api.get('/api/v1/blood/donor/leaderboard', params: {
      if (district != null) 'district': district,
    });
    final data = res.data as Map<String, dynamic>;
    return (data['leaderboard'] as List).map((j) => LeaderboardEntry.fromJson(j as Map<String, dynamic>)).toList();
  }

  // ── Requests ─────────────────────────────────────────────
  Future<BloodMatchResult> createRequest({
    required String bloodGroup, required int units,
    required double lat, required double lng,
    required String urgency,
    required String hospitalName, required String patientName,
    String? district, String? address,
  }) async {
    final res = await _api.post('/api/v1/blood/request', {
      'blood_group': bloodGroup, 'units_needed': units,
      'request_lat': lat, 'request_lng': lng, 'urgency': urgency,
      'hospital_name': hospitalName,
      'patient_name': patientName,
      if (district     != null) 'district': district,
      if (address      != null) 'address': address,
    });
    return BloodMatchResult.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> respond(String requestId, String response) async {
    await _api.patch('/api/v1/blood/request/$requestId/respond', {'response': response});
  }

  Future<Map<String, dynamic>> getRequestDetail(String requestId) async {
    final res = await _api.get('/api/v1/blood/request/$requestId');
    return res.data as Map<String, dynamic>;
  }

  Future<int> getNearbyDonorCount({
    required double lat, required double lng,
    required String bloodGroup, double radiusKm = 15,
  }) async {
    final res = await _api.get('/api/v1/blood/donor/nearby-count', params: {
      'lat': '$lat', 'lng': '$lng',
      'blood_group': bloodGroup, 'radius_km': '$radiusKm',
    });
    final data = res.data as Map<String, dynamic>;
    return (data['count'] as num?)?.toInt() ?? 0;
  }

  Future<List<RequestHistoryItem>> getRequestHistory({int limit = 20}) async {
    final res = await _api.get('/api/v1/blood/request/history', params: {'limit': '$limit'});
    final data = res.data as Map<String, dynamic>;
    return (data['requests'] as List).map((j) => RequestHistoryItem.fromJson(j as Map<String, dynamic>)).toList();
  }

  // ── Dashboard ────────────────────────────────────────────
  Future<BloodDashboardStats> getDashboardStats() async {
    final res = await _api.get('/api/v1/blood/dashboard/stats');
    return BloodDashboardStats.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<Map<String, dynamic>>> getRecentTransactions({int limit = 10}) async {
    final res = await _api.get('/api/v1/blood/dashboard/recent', params: {'limit': '$limit'});
    final data = res.data as Map<String, dynamic>;
    return List<Map<String, dynamic>>.from(data['recent_transactions'] ?? []);
  }

  // ── Campaigns ────────────────────────────────────────────
  Future<List<BloodCampaign>> getCampaigns({String status = 'upcoming'}) async {
    final res = await _api.get('/api/v1/blood/campaigns', params: {'status': status});
    final data = res.data as Map<String, dynamic>;
    return (data['campaigns'] as List).map((j) => BloodCampaign.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<void> joinCampaign(String campaignId) async {
    await _api.post('/api/v1/blood/campaigns/$campaignId/join', {});
  }

  // ── Inventory ────────────────────────────────────────────
  Future<List<HospitalInventoryItem>> getInventory({double? lat, double? lng}) async {
    final res = await _api.get('/api/v1/blood/inventory', params: {
      if (lat != null) 'lat': '$lat',
      if (lng != null) 'lng': '$lng',
    });
    final data = res.data as Map<String, dynamic>;
    return (data['hospitals'] as List).map((j) => HospitalInventoryItem.fromJson(j as Map<String, dynamic>)).toList();
  }

  // ── FCM ──────────────────────────────────────────────────
  Future<void> registerFcmToken(String token) async {
    await _api.post('/api/v1/blood/fcm/register', {'token': token});
  }
}

final nutritionRepositoryProvider = Provider((ref) => NutritionRepository(ref.read(apiClientProvider)));

class NutritionRepository {
  final ApiClient _api;
  NutritionRepository(this._api);

  Future<void> saveProfile({
    required List<String> conditions, required String ageGroup,
    required String activityLevel, required String dietaryPreference,
    double? weightKg, double? heightCm, int? dailyCalorieGoal,
    int? dailyProteinGoal, int? dailyCarbGoal, int? dailyFatGoal,
    String region = 'south_indian',
    String gender = 'male', double? bloodSugarLevel, double? hba1c,
    String? allergies, String healthGoal = 'maintain',
  }) async {
    await _api.post('/api/v1/nutrition/profile', {
      'conditions': conditions, 'age_group': ageGroup,
      'activity_level': activityLevel, 'dietary_preference': dietaryPreference,
      if (weightKg != null) 'weight_kg': weightKg,
      if (heightCm != null) 'height_cm': heightCm,
      if (dailyCalorieGoal != null) 'daily_calorie_goal': dailyCalorieGoal,
      if (dailyProteinGoal != null) 'daily_protein_goal': dailyProteinGoal,
      if (dailyCarbGoal != null) 'daily_carb_goal': dailyCarbGoal,
      if (dailyFatGoal != null) 'daily_fat_goal': dailyFatGoal,
      'region': region, 'gender': gender, 'health_goal': healthGoal,
      if (bloodSugarLevel != null) 'blood_sugar_level': bloodSugarLevel,
      if (hba1c != null) 'hba1c': hba1c,
      if (allergies != null && allergies.isNotEmpty) 'allergies': allergies,
    });
  }

  Future<NutritionProfileData> getProfile() async {
    final res = await _api.get('/api/v1/nutrition/profile');
    return NutritionProfileData.fromJson(res.data as Map<String, dynamic>);
  }

  Future<FoodAnalysis> logFood({
    String? foodText, String? imageBase64,
    required String mealType, required String inputMethod,
    String language = 'ta',
  }) async {
    final res = await _api.post('/api/v1/nutrition/log', {
      if (foodText    != null) 'food_input':   foodText,
      if (imageBase64 != null) 'image_base64': imageBase64,
      'meal_type': mealType, 'input_method': inputMethod, 'language': language,
    });
    final data = res.data as Map<String, dynamic>;
    return FoodAnalysis.fromJson(data['analysis'] as Map<String, dynamic>);
  }

  Future<TodaySummary> getTodaySummary() async {
    final res = await _api.get('/api/v1/nutrition/summary/today');
    return TodaySummary.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<Map<String, dynamic>>> getWeeklySummary() async {
    final res = await _api.get('/api/v1/nutrition/summary/week');
    final data = res.data as Map<String, dynamic>;
    return List<Map<String, dynamic>>.from(data['week'] as List);
  }

  Future<({List<MealHistoryItem> items, int total, bool hasMore})> getMealHistory({
    int page = 1, int limit = 20, String? mealType,
    String? dateFrom, String? dateTo,
  }) async {
    final params = <String, String>{
      'page': page.toString(), 'limit': limit.toString(),
    };
    if (mealType != null) params['meal_type'] = mealType;
    if (dateFrom != null) params['date_from'] = dateFrom;
    if (dateTo != null) params['date_to'] = dateTo;

    final queryString = params.entries.map((e) => '${e.key}=${e.value}').join('&');
    final res = await _api.get('/api/v1/nutrition/history?$queryString');
    final data = res.data as Map<String, dynamic>;

    final items = (data['history'] as List)
        .map((j) => MealHistoryItem.fromJson(j as Map<String, dynamic>))
        .toList();

    return (
      items: items,
      total: data['total'] as int? ?? 0,
      hasMore: data['has_more'] as bool? ?? false,
    );
  }

  Future<List<NutritionTip>> getDailyTips() async {
    final res = await _api.get('/api/v1/nutrition/daily-tips');
    final data = res.data as Map<String, dynamic>;
    return (data['tips'] as List)
        .map((j) => NutritionTip.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  Future<HabitStreak> getHabitStreak() async {
    final res = await _api.get('/api/v1/nutrition/habit-streak');
    return HabitStreak.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> deleteMealLog(String id) async {
    await _api.delete('/api/v1/nutrition/log/$id');
  }
}

