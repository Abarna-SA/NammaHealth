// data/models/user_model.dart
class UserModel {
  final String id;
  final String phone;
  final String name;
  final String language;
  final String? district;
  final bool isActive;

  const UserModel({
    required this.id,
    required this.phone,
    required this.name,
    this.language = 'ta',
    this.district,
    this.isActive = true,
  });

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
    id:       j['id'] as String,
    phone:    j['phone'] as String,
    name:     j['name'] as String,
    language: j['language'] as String? ?? 'ta',
    district: j['district'] as String?,
    isActive: j['is_active'] as bool? ?? true,
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'phone': phone, 'name': name,
    'language': language, 'district': district, 'is_active': isActive,
  };
}

// data/models/triage_model.dart
class TriageResponse {
  final String sessionId;
  final String replyTa;
  final String replyEn;
  final String riskLevel;
  final String emotionFlag;
  final bool emergencyTriggered;
  final bool isComplete;
  final List<String> safeActionsTa;
  final List<String> safeActionsEn;
  final List<String> possibleCategories;
  final int severityScore;
  final String? followUpQuestion;
  final String disclaimer;

  const TriageResponse({
    required this.sessionId,
    required this.replyTa,
    required this.replyEn,
    required this.riskLevel,
    required this.emotionFlag,
    required this.emergencyTriggered,
    required this.isComplete,
    required this.safeActionsTa,
    required this.disclaimer,
    this.safeActionsEn = const [],
    this.possibleCategories = const [],
    this.severityScore = 0,
    this.followUpQuestion,
  });

  factory TriageResponse.fromJson(Map<String, dynamic> j) => TriageResponse(
    sessionId:        j['session_id'] as String? ?? '',
    replyTa:          j['reply_ta']   as String? ?? j['reply_en'] as String? ?? '',
    replyEn:          j['reply_en']   as String? ?? j['reply_ta'] as String? ?? '',
    riskLevel:        j['risk_level'] as String? ?? 'unknown',
    emotionFlag:      j['emotion_flag'] as String? ?? 'calm',
    emergencyTriggered: j['emergency_triggered'] as bool? ?? false,
    isComplete:       j['is_complete'] as bool? ?? false,
    safeActionsTa:    List<String>.from(j['safe_actions_ta'] ?? []),
    safeActionsEn:    List<String>.from(j['safe_actions_en'] ?? []),
    possibleCategories: List<String>.from(j['possible_categories'] ?? []),
    severityScore:    (j['severity_score'] as num?)?.toInt() ?? 0,
    followUpQuestion: j['follow_up_question'] as String?,
    disclaimer:       j['disclaimer'] as String? ?? '',
  );
}

class TriageSessionSummary {
  final String id;
  final String riskLevel;
  final String? aiSummaryTa;
  final String? title;
  final bool emergencyTriggered;
  final DateTime sessionStart;

  const TriageSessionSummary({
    required this.id,
    required this.riskLevel,
    this.aiSummaryTa,
    this.title,
    required this.emergencyTriggered,
    required this.sessionStart,
  });

  factory TriageSessionSummary.fromJson(Map<String, dynamic> j) => TriageSessionSummary(
    id:                j['id'] as String,
    riskLevel:         j['risk_level'] as String? ?? 'unknown',
    aiSummaryTa:       j['ai_summary_ta'] as String?,
    title:             j['title'] as String?,
    emergencyTriggered:j['emergency_triggered'] as bool? ?? false,
    sessionStart:      DateTime.parse(j['session_start'] as String),
  );

  /// Display title for sidebar — uses AI-generated title, falls back to summary snippet
  String get displayTitle {
    if (title != null && title!.isNotEmpty) return title!;
    if (aiSummaryTa != null && aiSummaryTa!.isNotEmpty) {
      return aiSummaryTa!.length > 40
        ? '${aiSummaryTa!.substring(0, 40)}...'
        : aiSummaryTa!;
    }
    return 'New Conversation';
  }
}

// data/models/chat_message.dart
class ChatMessage {
  final String id;
  final String role;
  final String content;
  final String? messageType;
  final DateTime createdAt;

  // ── Optional triage metadata (populated for live AI replies) ──
  final String? riskLevel;
  final int? severityScore;
  final String? emotionFlag;
  final List<String>? possibleCategories;
  final List<String>? safeActions;
  final String? followUpQuestion;
  final bool? isTriageComplete;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    this.messageType = 'text',
    required this.createdAt,
    this.riskLevel,
    this.severityScore,
    this.emotionFlag,
    this.possibleCategories,
    this.safeActions,
    this.followUpQuestion,
    this.isTriageComplete,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    id:          j['id'] as String? ?? '',
    role:        j['role'] as String,
    content:     j['content'] as String,
    messageType: j['message_type'] as String? ?? 'text',
    createdAt:   DateTime.parse(j['created_at'] as String),
  );

  bool get isUser => role == 'user';
  bool get isAI   => role == 'assistant';

  /// Whether this message has triage metadata attached
  bool get hasTriageMetadata => riskLevel != null && riskLevel != 'unknown' && severityScore != null && severityScore! > 0;
}

// data/models/conversation_detail.dart
class ConversationDetail {
  final TriageSessionSummary session;
  final List<ChatMessage> messages;

  const ConversationDetail({required this.session, required this.messages});

  factory ConversationDetail.fromJson(Map<String, dynamic> j) => ConversationDetail(
    session: TriageSessionSummary.fromJson(j['session'] as Map<String, dynamic>),
    messages: (j['messages'] as List)
      .map((m) => ChatMessage.fromJson(m as Map<String, dynamic>))
      .toList(),
  );
}

// data/models/voice_state.dart
enum VoiceState {
  idle,
  connecting,
  listening,
  processing,
  speaking,
  error,
}

// data/models/conversation_state.dart
class ConversationState {
  final String? currentSessionId;
  final List<ChatMessage> messages;
  final String riskLevel;
  final bool isLoading;
  final bool isComplete;
  final VoiceState voiceState;
  final String? error;
  /// ID of the last AI message received live (for typewriter animation).
  /// Null when loading past conversations.
  final String? lastLiveAIMessageId;

  const ConversationState({
    this.currentSessionId,
    this.messages = const [],
    this.riskLevel = 'unknown',
    this.isLoading = false,
    this.isComplete = false,
    this.voiceState = VoiceState.idle,
    this.error,
    this.lastLiveAIMessageId,
  });

  ConversationState copyWith({
    String? currentSessionId,
    List<ChatMessage>? messages,
    String? riskLevel,
    bool? isLoading,
    bool? isComplete,
    VoiceState? voiceState,
    String? error,
    bool clearError = false,
    bool clearSessionId = false,
    String? lastLiveAIMessageId,
    bool clearLastLive = false,
  }) => ConversationState(
    currentSessionId: clearSessionId ? null : (currentSessionId ?? this.currentSessionId),
    messages: messages ?? this.messages,
    riskLevel: riskLevel ?? this.riskLevel,
    isLoading: isLoading ?? this.isLoading,
    isComplete: isComplete ?? this.isComplete,
    voiceState: voiceState ?? this.voiceState,
    error: clearError ? null : (error ?? this.error),
    lastLiveAIMessageId: clearLastLive ? null : (lastLiveAIMessageId ?? this.lastLiveAIMessageId),
  );

  bool get isVoiceActive =>
    voiceState == VoiceState.listening ||
    voiceState == VoiceState.processing ||
    voiceState == VoiceState.speaking;

  bool get isEmpty => messages.isEmpty;
}

// data/models/blood_model.dart
class BloodMatchResult {
  final String requestId;
  final int matchedCount;
  final String status;
  final int searchRadiusKm;
  final List<Map<String, dynamic>> donors;
  final String message;

  const BloodMatchResult({
    required this.requestId,
    required this.matchedCount,
    required this.status,
    this.searchRadiusKm = 15,
    required this.donors,
    required this.message,
  });

  factory BloodMatchResult.fromJson(Map<String, dynamic> j) => BloodMatchResult(
    requestId:      j['request_id'] as String,
    matchedCount:   j['matched_count'] as int? ?? 0,
    status:         j['status'] as String? ?? 'searching',
    searchRadiusKm: (j['search_radius_km'] as num?)?.toInt() ?? 15,
    donors:         List<Map<String, dynamic>>.from(j['donors'] ?? []),
    message:        j['message'] as String? ?? '',
  );
}

class DonorNotification {
  final String id;
  final String status;
  final Map<String, dynamic>? bloodRequest;

  const DonorNotification({required this.id, required this.status, this.bloodRequest});

  factory DonorNotification.fromJson(Map<String, dynamic> j) => DonorNotification(
    id:          j['id'] as String,
    status:      j['status'] as String? ?? 'pending',
    bloodRequest: j['blood_requests'] as Map<String, dynamic>?,
  );
}

// data/models/blood_dashboard.dart
class BloodDashboardStats {
  final int totalDonors;
  final int totalRequests;
  final int totalFulfilled;
  final int totalLivesSaved;
  final int activeRequests;
  final double avgResponseMins;
  final Map<String, int> bloodGroupDistribution;

  const BloodDashboardStats({
    required this.totalDonors,
    required this.totalRequests,
    required this.totalFulfilled,
    required this.totalLivesSaved,
    required this.activeRequests,
    required this.avgResponseMins,
    required this.bloodGroupDistribution,
  });

  factory BloodDashboardStats.fromJson(Map<String, dynamic> j) => BloodDashboardStats(
    totalDonors:     j['total_donors'] as int? ?? 0,
    totalRequests:   j['total_requests'] as int? ?? 0,
    totalFulfilled:  j['total_fulfilled'] as int? ?? 0,
    totalLivesSaved: j['total_lives_saved'] as int? ?? 0,
    activeRequests:  j['active_requests'] as int? ?? 0,
    avgResponseMins: (j['avg_response_mins'] as num?)?.toDouble() ?? 0,
    bloodGroupDistribution: Map<String, int>.from(
      (j['blood_group_distribution'] as Map?)?.map((k, v) => MapEntry(k as String, (v as num).toInt())) ?? {},
    ),
  );
}

class DonorStats {
  final int totalDonations;
  final int totalAccepted;
  final int totalDeclined;
  final int totalNoResponse;
  final double? avgResponseSecs;
  final int streakCount;
  final String badgeLevel;
  final int livesSaved;
  final String? lastDonationAt;

  const DonorStats({
    required this.totalDonations,
    required this.totalAccepted,
    required this.totalDeclined,
    required this.totalNoResponse,
    this.avgResponseSecs,
    required this.streakCount,
    required this.badgeLevel,
    required this.livesSaved,
    this.lastDonationAt,
  });

  factory DonorStats.fromJson(Map<String, dynamic> j) => DonorStats(
    totalDonations:  j['total_donations'] as int? ?? 0,
    totalAccepted:   j['total_accepted'] as int? ?? 0,
    totalDeclined:   j['total_declined'] as int? ?? 0,
    totalNoResponse: j['total_no_response'] as int? ?? 0,
    avgResponseSecs: (j['avg_response_secs'] as num?)?.toDouble(),
    streakCount:     j['streak_count'] as int? ?? 0,
    badgeLevel:      j['badge_level'] as String? ?? 'bronze',
    livesSaved:      j['lives_saved'] as int? ?? 0,
    lastDonationAt:  j['last_donation_at'] as String?,
  );

  double get responseRate {
    final total = totalAccepted + totalDeclined;
    return total > 0 ? totalAccepted / total : 0;
  }
}

class DonorProfile {
  final String bloodGroup;
  final bool isAvailable;
  final double lat;
  final double lng;
  final String? district;
  final double reliabilityScore;
  final double maxTravelKm;
  final String? contactPhone;
  final DonorStats stats;
  final List<Map<String, dynamic>> recentHistory;

  const DonorProfile({
    required this.bloodGroup,
    required this.isAvailable,
    required this.lat,
    required this.lng,
    this.district,
    required this.reliabilityScore,
    required this.maxTravelKm,
    this.contactPhone,
    required this.stats,
    required this.recentHistory,
  });

  factory DonorProfile.fromJson(Map<String, dynamic> j) {
    final donor = j['donor'] as Map<String, dynamic>? ?? {};
    return DonorProfile(
      bloodGroup:       donor['blood_group'] as String? ?? 'O+',
      isAvailable:      donor['is_available'] as bool? ?? true,
      lat:              (donor['lat'] as num?)?.toDouble() ?? 0,
      lng:              (donor['lng'] as num?)?.toDouble() ?? 0,
      district:         donor['district'] as String?,
      reliabilityScore: (donor['reliability_score'] as num?)?.toDouble() ?? 5,
      maxTravelKm:      (donor['max_travel_km'] as num?)?.toDouble() ?? 15,
      contactPhone:     donor['contact_phone'] as String?,
      stats:            DonorStats.fromJson(j['stats'] as Map<String, dynamic>? ?? {}),
      recentHistory:    List<Map<String, dynamic>>.from(j['recent_history'] ?? []),
    );
  }
}

class RequestHistoryItem {
  final String id;
  final String bloodGroup;
  final String urgency;
  final String status;
  final String? hospitalName;
  final String? district;
  final int unitsNeeded;
  final int donorsNotified;
  final int donorsAccepted;
  final int? fulfilledInMins;
  final String createdAt;

  const RequestHistoryItem({
    required this.id,
    required this.bloodGroup,
    required this.urgency,
    required this.status,
    this.hospitalName,
    this.district,
    required this.unitsNeeded,
    required this.donorsNotified,
    required this.donorsAccepted,
    this.fulfilledInMins,
    required this.createdAt,
  });

  factory RequestHistoryItem.fromJson(Map<String, dynamic> j) => RequestHistoryItem(
    id:               j['id'] as String,
    bloodGroup:       j['blood_group'] as String? ?? '',
    urgency:          j['urgency'] as String? ?? 'routine',
    status:           j['status'] as String? ?? 'searching',
    hospitalName:     j['hospital_name'] as String?,
    district:         j['district'] as String?,
    unitsNeeded:      j['units_needed'] as int? ?? 1,
    donorsNotified:   j['donors_notified'] as int? ?? 0,
    donorsAccepted:   j['donors_accepted'] as int? ?? 0,
    fulfilledInMins:  j['fulfilled_in_mins'] as int?,
    createdAt:        j['created_at'] as String? ?? '',
  );
}

class LeaderboardEntry {
  final int rank;
  final String donorName;
  final String bloodGroup;
  final String? district;
  final int totalDonations;
  final String badgeLevel;
  final int livesSaved;
  final int streakCount;

  const LeaderboardEntry({
    required this.rank,
    required this.donorName,
    required this.bloodGroup,
    this.district,
    required this.totalDonations,
    required this.badgeLevel,
    required this.livesSaved,
    required this.streakCount,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> j) => LeaderboardEntry(
    rank:            j['rank'] as int? ?? 0,
    donorName:       j['donor_name'] as String? ?? 'Anonymous',
    bloodGroup:      j['blood_group'] as String? ?? '',
    district:        j['district'] as String?,
    totalDonations:  j['total_donations'] as int? ?? 0,
    badgeLevel:      j['badge_level'] as String? ?? 'bronze',
    livesSaved:      j['lives_saved'] as int? ?? 0,
    streakCount:     j['streak_count'] as int? ?? 0,
  );
}

class BloodCampaign {
  final String id;
  final String titleEn;
  final String? titleTa;
  final String? descriptionEn;
  final String campaignDate;
  final String? startTime;
  final String? endTime;
  final String venueName;
  final String? district;
  final int targetUnits;
  final int collectedUnits;
  final String status;
  final int participantCount;
  final bool hasJoined;

  const BloodCampaign({
    required this.id,
    required this.titleEn,
    this.titleTa,
    this.descriptionEn,
    required this.campaignDate,
    this.startTime,
    this.endTime,
    required this.venueName,
    this.district,
    required this.targetUnits,
    required this.collectedUnits,
    required this.status,
    required this.participantCount,
    required this.hasJoined,
  });

  factory BloodCampaign.fromJson(Map<String, dynamic> j) => BloodCampaign(
    id:               j['id'] as String,
    titleEn:          j['title_en'] as String? ?? '',
    titleTa:          j['title_ta'] as String?,
    descriptionEn:    j['description_en'] as String?,
    campaignDate:     j['campaign_date'] as String? ?? '',
    startTime:        j['start_time'] as String?,
    endTime:          j['end_time'] as String?,
    venueName:        j['venue_name'] as String? ?? '',
    district:         j['district'] as String?,
    targetUnits:      j['target_units'] as int? ?? 50,
    collectedUnits:   j['collected_units'] as int? ?? 0,
    status:           j['status'] as String? ?? 'upcoming',
    participantCount: j['participant_count'] as int? ?? 0,
    hasJoined:        j['has_joined'] as bool? ?? false,
  );

  double get progress => targetUnits > 0 ? collectedUnits / targetUnits : 0;
}

class HospitalInventoryItem {
  final String hospitalId;
  final String hospitalName;
  final String? hospitalNameTa;
  final String? district;
  final String? phone;
  final double distanceKm;
  final Map<String, int> inventory;
  final String? lastUpdated;

  const HospitalInventoryItem({
    required this.hospitalId,
    required this.hospitalName,
    this.hospitalNameTa,
    this.district,
    this.phone,
    required this.distanceKm,
    required this.inventory,
    this.lastUpdated,
  });

  factory HospitalInventoryItem.fromJson(Map<String, dynamic> j) => HospitalInventoryItem(
    hospitalId:     j['hospital_id'] as String,
    hospitalName:   j['hospital_name'] as String? ?? '',
    hospitalNameTa: j['hospital_name_ta'] as String?,
    district:       j['district'] as String?,
    phone:          j['phone'] as String?,
    distanceKm:     (j['distance_km'] as num?)?.toDouble() ?? 0,
    inventory:      Map<String, int>.from(
      (j['inventory'] as Map?)?.map((k, v) => MapEntry(k as String, (v as num).toInt())) ?? {},
    ),
    lastUpdated:    j['last_updated'] as String?,
  );

  int get totalUnits => inventory.values.fold(0, (a, b) => a + b);
}

// data/models/nutrition_model.dart
class FoodAnalysis {
  final String foodIdentifiedTa;
  final String foodIdentifiedEn;
  final double caloriesKcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;
  final double sugarG;
  final double sodiumMg;
  final String foodCategory;
  final String servingSize;
  final int healthScore;
  final List<String> conditionWarningsTa;
  final List<String> conditionWarningsEn;
  final List<String> swapSuggestionsTa;
  final List<String> swapSuggestionsEn;
  final String briefFeedbackTa;
  final String briefFeedbackEn;
  final String disclaimer;

  const FoodAnalysis({
    required this.foodIdentifiedTa,
    required this.foodIdentifiedEn,
    required this.caloriesKcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.fiberG,
    required this.sugarG,
    required this.sodiumMg,
    required this.foodCategory,
    required this.servingSize,
    required this.healthScore,
    required this.conditionWarningsTa,
    required this.conditionWarningsEn,
    required this.swapSuggestionsTa,
    required this.swapSuggestionsEn,
    required this.briefFeedbackTa,
    required this.briefFeedbackEn,
    required this.disclaimer,
  });

  factory FoodAnalysis.fromJson(Map<String, dynamic> j) => FoodAnalysis(
    foodIdentifiedTa:     j['food_identified_ta'] as String? ?? '',
    foodIdentifiedEn:     j['food_identified_en'] as String? ?? j['food_identified_ta'] as String? ?? '',
    caloriesKcal:         (j['calories_kcal'] as num?)?.toDouble() ?? 0,
    proteinG:             (j['protein_g']     as num?)?.toDouble() ?? 0,
    carbsG:               (j['carbs_g']       as num?)?.toDouble() ?? 0,
    fatG:                 (j['fat_g']         as num?)?.toDouble() ?? 0,
    fiberG:               (j['fiber_g']       as num?)?.toDouble() ?? 0,
    sugarG:               (j['sugar_g']       as num?)?.toDouble() ?? 0,
    sodiumMg:             (j['sodium_mg']     as num?)?.toDouble() ?? 0,
    foodCategory:         j['food_category']  as String? ?? 'balanced',
    servingSize:          j['serving_size']   as String? ?? '1 serving',
    healthScore:          j['health_score']   as int? ?? 50,
    conditionWarningsTa:  List<String>.from(j['condition_warnings_ta'] ?? []),
    conditionWarningsEn:  List<String>.from(j['condition_warnings_en'] ?? j['condition_warnings_ta'] ?? []),
    swapSuggestionsTa:    List<String>.from(j['swap_suggestions_ta'] ?? []),
    swapSuggestionsEn:    List<String>.from(j['swap_suggestions_en'] ?? j['swap_suggestions_ta'] ?? []),
    briefFeedbackTa:      j['brief_feedback_ta'] as String? ?? '',
    briefFeedbackEn:      j['brief_feedback_en'] as String? ?? j['brief_feedback_ta'] as String? ?? '',
    disclaimer:           j['disclaimer'] as String? ?? '',
  );
}

class TodaySummary {
  final String date;
  final List<Map<String, dynamic>> logs;
  final Map<String, dynamic> totals;
  final int dailyHealthScore;
  final int mealCount;
  final Map<String, dynamic> goals;

  const TodaySummary({
    required this.date, required this.logs, required this.totals,
    required this.dailyHealthScore, required this.mealCount, required this.goals,
  });

  factory TodaySummary.fromJson(Map<String, dynamic> j) => TodaySummary(
    date:             j['date'] as String? ?? '',
    logs:             List<Map<String, dynamic>>.from(j['logs'] ?? []),
    totals:           Map<String, dynamic>.from(j['totals'] ?? {}),
    dailyHealthScore: j['daily_health_score'] as int? ?? 0,
    mealCount:        j['meal_count'] as int? ?? 0,
    goals:            Map<String, dynamic>.from(j['goals'] ?? {'calorie_goal': 2000, 'protein_goal': 50, 'carb_goal': 250, 'fat_goal': 65}),
  );
}

class MealHistoryItem {
  final String id;
  final String mealType;
  final String foodIdentifiedTa;
  final String foodIdentifiedEn;
  final double caloriesKcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;
  final double sugarG;
  final double sodiumMg;
  final String foodCategory;
  final int healthScore;
  final String servingSize;
  final List<String> conditionWarningsTa;
  final List<String> conditionWarningsEn;
  final List<String> swapSuggestionsTa;
  final List<String> swapSuggestionsEn;
  final String briefFeedbackTa;
  final String briefFeedbackEn;
  final String inputMethod;
  final String createdAt;

  const MealHistoryItem({
    required this.id, required this.mealType, required this.foodIdentifiedTa,
    required this.foodIdentifiedEn, required this.caloriesKcal, required this.proteinG,
    required this.carbsG, required this.fatG, required this.fiberG, required this.sugarG,
    required this.sodiumMg, required this.foodCategory, required this.healthScore,
    required this.servingSize, required this.conditionWarningsTa, required this.conditionWarningsEn,
    required this.swapSuggestionsTa, required this.swapSuggestionsEn,
    required this.briefFeedbackTa, required this.briefFeedbackEn,
    required this.inputMethod, required this.createdAt,
  });

  factory MealHistoryItem.fromJson(Map<String, dynamic> j) => MealHistoryItem(
    id:                   j['id'] as String? ?? '',
    mealType:             j['meal_type'] as String? ?? 'snack',
    foodIdentifiedTa:     j['food_identified_ta'] as String? ?? '',
    foodIdentifiedEn:     j['food_identified_en'] as String? ?? '',
    caloriesKcal:         (j['calories_kcal'] as num?)?.toDouble() ?? 0,
    proteinG:             (j['protein_g'] as num?)?.toDouble() ?? 0,
    carbsG:               (j['carbs_g'] as num?)?.toDouble() ?? 0,
    fatG:                 (j['fat_g'] as num?)?.toDouble() ?? 0,
    fiberG:               (j['fiber_g'] as num?)?.toDouble() ?? 0,
    sugarG:               (j['sugar_g'] as num?)?.toDouble() ?? 0,
    sodiumMg:             (j['sodium_mg'] as num?)?.toDouble() ?? 0,
    foodCategory:         j['food_category'] as String? ?? 'balanced',
    healthScore:          j['health_score'] as int? ?? 50,
    servingSize:          j['serving_size'] as String? ?? '1 serving',
    conditionWarningsTa:  List<String>.from(j['condition_warnings_ta'] ?? []),
    conditionWarningsEn:  List<String>.from(j['condition_warnings_en'] ?? []),
    swapSuggestionsTa:    List<String>.from(j['swap_suggestions_ta'] ?? []),
    swapSuggestionsEn:    List<String>.from(j['swap_suggestions_en'] ?? []),
    briefFeedbackTa:      j['brief_feedback_ta'] as String? ?? '',
    briefFeedbackEn:      j['brief_feedback_en'] as String? ?? '',
    inputMethod:          j['input_method'] as String? ?? 'text',
    createdAt:            j['created_at'] as String? ?? '',
  );
}

class NutritionTip {
  final String id;
  final String category;
  final String tipEn;
  final String tipTa;
  final String icon;

  const NutritionTip({
    required this.id, required this.category,
    required this.tipEn, required this.tipTa, required this.icon,
  });

  factory NutritionTip.fromJson(Map<String, dynamic> j) => NutritionTip(
    id:       j['id'] as String? ?? '',
    category: j['category'] as String? ?? 'general',
    tipEn:    j['tip_en'] as String? ?? '',
    tipTa:    j['tip_ta'] as String? ?? '',
    icon:     j['icon'] as String? ?? 'lightbulb',
  );
}

class HabitStreak {
  final int currentStreak;
  final int longestStreak;
  final int totalLogs;
  final int thisWeekCount;
  final int consistencyScore;
  final String? lastLoggedAt;

  const HabitStreak({
    required this.currentStreak, required this.longestStreak,
    required this.totalLogs, required this.thisWeekCount,
    required this.consistencyScore, this.lastLoggedAt,
  });

  factory HabitStreak.fromJson(Map<String, dynamic> j) => HabitStreak(
    currentStreak:    j['current_streak'] as int? ?? 0,
    longestStreak:    j['longest_streak'] as int? ?? 0,
    totalLogs:        j['total_logs'] as int? ?? 0,
    thisWeekCount:    j['this_week_count'] as int? ?? 0,
    consistencyScore: j['consistency_score'] as int? ?? 0,
    lastLoggedAt:     j['last_logged_at'] as String?,
  );
}

class NutritionProfileData {
  final List<String> conditions;
  final String ageGroup;
  final String activityLevel;
  final String dietaryPreference;
  final double? weightKg;
  final double? heightCm;
  final double? bmi;
  final int dailyCalorieGoal;
  final int dailyProteinGoal;
  final int dailyCarbGoal;
  final int dailyFatGoal;
  final String region;
  final String gender;
  final double? bloodSugarLevel;
  final double? hba1c;
  final String? allergies;
  final String healthGoal;

  const NutritionProfileData({
    required this.conditions, required this.ageGroup, required this.activityLevel,
    required this.dietaryPreference, this.weightKg, this.heightCm, this.bmi,
    required this.dailyCalorieGoal, required this.dailyProteinGoal,
    required this.dailyCarbGoal, required this.dailyFatGoal, required this.region,
    this.gender = 'male', this.bloodSugarLevel, this.hba1c,
    this.allergies, this.healthGoal = 'maintain',
  });

  bool get hasDiabetes => conditions.contains('diabetes');
  bool get hasHypertension => conditions.contains('hypertension');

  factory NutritionProfileData.fromJson(Map<String, dynamic> j) => NutritionProfileData(
    conditions:        List<String>.from(j['conditions'] ?? ['none']),
    ageGroup:          j['age_group'] as String? ?? 'adult',
    activityLevel:     j['activity_level'] as String? ?? 'moderate',
    dietaryPreference: j['dietary_preference'] as String? ?? 'vegetarian',
    weightKg:          (j['weight_kg'] as num?)?.toDouble(),
    heightCm:          (j['height_cm'] as num?)?.toDouble(),
    bmi:               (j['bmi'] as num?)?.toDouble(),
    dailyCalorieGoal:  j['daily_calorie_goal'] as int? ?? 2000,
    dailyProteinGoal:  j['daily_protein_goal'] as int? ?? 50,
    dailyCarbGoal:     j['daily_carb_goal'] as int? ?? 250,
    dailyFatGoal:      j['daily_fat_goal'] as int? ?? 65,
    region:            j['region'] as String? ?? 'south_indian',
    gender:            j['gender'] as String? ?? 'male',
    bloodSugarLevel:   (j['blood_sugar_level'] as num?)?.toDouble(),
    hba1c:             (j['hba1c'] as num?)?.toDouble(),
    allergies:         j['allergies'] as String?,
    healthGoal:        j['health_goal'] as String? ?? 'maintain',
  );
}
