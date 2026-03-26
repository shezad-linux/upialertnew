import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/settings/domain/entities/app_settings.dart';

/// Enum for reward types
enum RewardType {
  premiumExport,
  enhancedFeatures
}

/// User ad profile data
class UserAdProfile {
  final String userId;
  final AdFrequencyPreference frequencyPreference;
  final int totalAdsViewed;
  final int totalAdsClicked;
  final Map<RewardType, DateTime?> rewardBenefits;
  final List<String> dismissedAdCategories;
  final double engagementScore;
  final bool personalizationEnabled;
  final DateTime lastUpdated;

  const UserAdProfile({
    required this.userId,
    required this.frequencyPreference,
    required this.totalAdsViewed,
    required this.totalAdsClicked,
    required this.rewardBenefits,
    required this.dismissedAdCategories,
    required this.engagementScore,
    required this.personalizationEnabled,
    required this.lastUpdated,
  });

  factory UserAdProfile.defaults(String userId) {
    return UserAdProfile(
      userId: userId,
      frequencyPreference: AdFrequencyPreference.normal,
      totalAdsViewed: 0,
      totalAdsClicked: 0,
      rewardBenefits: {},
      dismissedAdCategories: [],
      engagementScore: 0.5,
      personalizationEnabled: true,
      lastUpdated: DateTime.now(),
    );
  }

  UserAdProfile copyWith({
    String? userId,
    AdFrequencyPreference? frequencyPreference,
    int? totalAdsViewed,
    int? totalAdsClicked,
    Map<RewardType, DateTime?>? rewardBenefits,
    List<String>? dismissedAdCategories,
    double? engagementScore,
    bool? personalizationEnabled,
    DateTime? lastUpdated,
  }) {
    return UserAdProfile(
      userId: userId ?? this.userId,
      frequencyPreference: frequencyPreference ?? this.frequencyPreference,
      totalAdsViewed: totalAdsViewed ?? this.totalAdsViewed,
      totalAdsClicked: totalAdsClicked ?? this.totalAdsClicked,
      rewardBenefits: rewardBenefits ?? this.rewardBenefits,
      dismissedAdCategories: dismissedAdCategories ?? this.dismissedAdCategories,
      engagementScore: engagementScore ?? this.engagementScore,
      personalizationEnabled: personalizationEnabled ?? this.personalizationEnabled,
      lastUpdated: lastUpdated ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'frequencyPreference': frequencyPreference.index,
      'totalAdsViewed': totalAdsViewed,
      'totalAdsClicked': totalAdsClicked,
      'rewardBenefits': rewardBenefits.map((key, value) => 
          MapEntry(key.index.toString(), value?.toIso8601String())),
      'dismissedAdCategories': dismissedAdCategories,
      'engagementScore': engagementScore,
      'personalizationEnabled': personalizationEnabled,
      'lastUpdated': lastUpdated.toIso8601String(),
    };
  }

  factory UserAdProfile.fromJson(Map<String, dynamic> json) {
    final rewardBenefitsMap = <RewardType, DateTime?>{};
    final rewardBenefitsJson = json['rewardBenefits'] as Map<String, dynamic>? ?? {};
    
    for (final entry in rewardBenefitsJson.entries) {
      final rewardType = RewardType.values[int.parse(entry.key)];
      final dateTime = entry.value != null ? DateTime.tryParse(entry.value) : null;
      rewardBenefitsMap[rewardType] = dateTime;
    }

    return UserAdProfile(
      userId: json['userId'] as String,
      frequencyPreference: AdFrequencyPreference.values[json['frequencyPreference'] as int? ?? 1],
      totalAdsViewed: json['totalAdsViewed'] as int? ?? 0,
      totalAdsClicked: json['totalAdsClicked'] as int? ?? 0,
      rewardBenefits: rewardBenefitsMap,
      dismissedAdCategories: List<String>.from(json['dismissedAdCategories'] as List? ?? []),
      engagementScore: (json['engagementScore'] as num?)?.toDouble() ?? 0.5,
      personalizationEnabled: json['personalizationEnabled'] as bool? ?? true,
      lastUpdated: DateTime.tryParse(json['lastUpdated'] as String? ?? '') ?? DateTime.now(),
    );
  }

  /// Check if a specific reward benefit is active
  bool isRewardBenefitActive(RewardType rewardType) {
    final benefitExpiry = rewardBenefits[rewardType];
    if (benefitExpiry == null) return false;
    return DateTime.now().isBefore(benefitExpiry);
  }

  /// Get click-through rate
  double get clickThroughRate {
    if (totalAdsViewed == 0) return 0.0;
    return totalAdsClicked / totalAdsViewed;
  }
}

/// Service for managing user ad preferences and behavior tracking
class UserPreferenceManager {
  static final UserPreferenceManager _instance = UserPreferenceManager._internal();
  factory UserPreferenceManager() => _instance;
  UserPreferenceManager._internal();

  static const String _userProfileKey = 'user_ad_profile';
  static const String _feedbackKey = 'ad_feedback_history';
  
  UserAdProfile? _currentProfile;
  final StreamController<UserAdProfile> _profileController = StreamController<UserAdProfile>.broadcast();

  /// Stream of user profile changes
  Stream<UserAdProfile> get profileStream => _profileController.stream;

  /// Initialize the preference manager
  Future<void> initialize() async {
    try {
      await _loadUserProfile();
      debugPrint('✅ UserPreferenceManager initialized');
    } catch (e) {
      debugPrint('❌ Failed to initialize UserPreferenceManager: $e');
      rethrow;
    }
  }

  /// Get current user ad profile
  UserAdProfile getCurrentProfile() {
    if (_currentProfile == null) {
      // Return a default profile if not initialized yet
      return UserAdProfile.defaults('temp_user');
    }
    return _currentProfile!;
  }

  /// Get ad frequency preference
  AdFrequencyPreference getFrequencyPreference() {
    return getCurrentProfile().frequencyPreference;
  }

  /// Set ad frequency preference
  Future<void> setFrequencyPreference(AdFrequencyPreference preference) async {
    final updatedProfile = getCurrentProfile().copyWith(
      frequencyPreference: preference,
      lastUpdated: DateTime.now(),
    );
    await _updateProfile(updatedProfile);
    debugPrint('📊 Ad frequency preference updated to: $preference');
  }

  /// Grant reward benefit
  Future<void> grantRewardBenefit(RewardType rewardType, Duration duration) async {
    final now = DateTime.now();
    final currentProfile = getCurrentProfile();
    
    final newRewardBenefits = Map<RewardType, DateTime?>.from(currentProfile.rewardBenefits);
    
    // Extend existing benefit or start new period
    final currentBenefit = newRewardBenefits[rewardType];
    final newBenefitUntil = (currentBenefit != null && now.isBefore(currentBenefit))
        ? currentBenefit.add(duration)
        : now.add(duration);
    
    newRewardBenefits[rewardType] = newBenefitUntil;

    final updatedProfile = currentProfile.copyWith(
      rewardBenefits: newRewardBenefits,
      lastUpdated: now,
    );

    await _updateProfile(updatedProfile);
    debugPrint('🎁 Reward benefit granted: $rewardType for ${duration.inHours} hours');
  }

  /// Check if personalization is enabled
  bool isPersonalizationEnabled() {
    return getCurrentProfile().personalizationEnabled;
  }

  /// Set personalization enabled/disabled
  Future<void> setPersonalizationEnabled(bool enabled) async {
    final updatedProfile = getCurrentProfile().copyWith(
      personalizationEnabled: enabled,
      lastUpdated: DateTime.now(),
    );
    await _updateProfile(updatedProfile);
    debugPrint('🎯 Ad personalization ${enabled ? 'enabled' : 'disabled'}');
  }

  /// Record ad impression
  Future<void> recordAdImpression() async {
    final currentProfile = getCurrentProfile();
    final updatedProfile = currentProfile.copyWith(
      totalAdsViewed: currentProfile.totalAdsViewed + 1,
      lastUpdated: DateTime.now(),
    );
    await _updateProfile(updatedProfile);
  }

  /// Record ad click
  Future<void> recordAdClick() async {
    final currentProfile = getCurrentProfile();
    final updatedProfile = currentProfile.copyWith(
      totalAdsClicked: currentProfile.totalAdsClicked + 1,
      engagementScore: _calculateEngagementScore(
        currentProfile.totalAdsViewed + 1,
        currentProfile.totalAdsClicked + 1,
      ),
      lastUpdated: DateTime.now(),
    );
    await _updateProfile(updatedProfile);
  }

  /// Record ad dismissal (for frequency adjustment)
  Future<void> recordAdDismissal(String adCategory) async {
    final currentProfile = getCurrentProfile();
    final dismissedCategories = List<String>.from(currentProfile.dismissedAdCategories);
    
    // Keep only recent dismissals (last 24 hours worth)
    dismissedCategories.add('${DateTime.now().toIso8601String()}:$adCategory');
    
    // Clean old dismissals
    final oneDayAgo = DateTime.now().subtract(const Duration(days: 1));
    dismissedCategories.removeWhere((entry) {
      final timestamp = DateTime.tryParse(entry.split(':').first);
      return timestamp == null || timestamp.isBefore(oneDayAgo);
    });

    final updatedProfile = currentProfile.copyWith(
      dismissedAdCategories: dismissedCategories,
      engagementScore: _adjustEngagementScoreForDismissal(currentProfile.engagementScore),
      lastUpdated: DateTime.now(),
    );
    await _updateProfile(updatedProfile);
  }

  /// Submit ad feedback
  Future<void> submitAdFeedback({
    required String adId,
    required String feedback,
    int? rating,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existingFeedback = prefs.getStringList(_feedbackKey) ?? [];
      
      final feedbackEntry = {
        'timestamp': DateTime.now().toIso8601String(),
        'adId': adId,
        'feedback': feedback,
        'rating': rating,
        'userId': getCurrentProfile().userId,
      };
      
      existingFeedback.add(feedbackEntry.toString());
      
      // Keep only last 50 feedback entries
      if (existingFeedback.length > 50) {
        existingFeedback.removeRange(0, existingFeedback.length - 50);
      }
      
      await prefs.setStringList(_feedbackKey, existingFeedback);
      debugPrint('📝 Ad feedback submitted: $feedback');
    } catch (e) {
      debugPrint('❌ Failed to submit ad feedback: $e');
    }
  }

  /// Get frequency multiplier based on user preference
  double getFrequencyMultiplier() {
    switch (getFrequencyPreference()) {
      case AdFrequencyPreference.minimal:
        return 0.5; // 50% fewer ads
      case AdFrequencyPreference.normal:
        return 1.0; // Normal frequency
      case AdFrequencyPreference.maximum:
        return 1.5; // 50% more ads
    }
  }

  /// Check if user should see fewer ads based on recent behavior
  bool shouldReduceAdFrequency() {
    final profile = getCurrentProfile();
    
    // Reduce frequency if engagement score is very low
    if (profile.engagementScore < 0.2) return true;
    
    // Reduce frequency if too many recent dismissals
    final recentDismissals = profile.dismissedAdCategories.where((entry) {
      final timestamp = DateTime.tryParse(entry.split(':').first);
      if (timestamp == null) return false;
      return timestamp.isAfter(DateTime.now().subtract(const Duration(hours: 1)));
    }).length;
    
    return recentDismissals >= 3;
  }

  /// Load user profile from storage
  Future<void> _loadUserProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final profileJson = prefs.getString(_userProfileKey);
      
      if (profileJson != null) {
        final profileData = Map<String, dynamic>.from(
          // Simple JSON parsing - in production, use proper JSON library
          _parseJsonString(profileJson)
        );
        _currentProfile = UserAdProfile.fromJson(profileData);
      } else {
        // Create default profile
        final deviceId = await _getDeviceId();
        _currentProfile = UserAdProfile.defaults(deviceId);
        await _saveProfile(_currentProfile!);
      }
      
      _profileController.add(_currentProfile!);
    } catch (e) {
      debugPrint('❌ Failed to load user profile: $e');
      // Fallback to default profile
      final deviceId = await _getDeviceId();
      _currentProfile = UserAdProfile.defaults(deviceId);
    }
  }

  /// Update and save user profile
  Future<void> _updateProfile(UserAdProfile profile) async {
    _currentProfile = profile;
    await _saveProfile(profile);
    _profileController.add(profile);
  }

  /// Save profile to storage
  Future<void> _saveProfile(UserAdProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final profileJson = _jsonStringify(profile.toJson());
      await prefs.setString(_userProfileKey, profileJson);
    } catch (e) {
      debugPrint('❌ Failed to save user profile: $e');
    }
  }

  /// Calculate engagement score based on ad interactions
  double _calculateEngagementScore(int totalViewed, int totalClicked) {
    if (totalViewed == 0) return 0.5;
    
    final ctr = totalClicked / totalViewed;
    
    // Normalize CTR to 0-1 scale (assuming 5% CTR is excellent)
    final normalizedCtr = (ctr * 20).clamp(0.0, 1.0);
    
    // Blend with previous score for stability
    final currentScore = getCurrentProfile().engagementScore;
    return (currentScore * 0.7) + (normalizedCtr * 0.3);
  }

  /// Adjust engagement score for ad dismissal
  double _adjustEngagementScoreForDismissal(double currentScore) {
    // Slightly reduce engagement score for dismissals
    return (currentScore * 0.95).clamp(0.0, 1.0);
  }

  /// Get device ID for user identification
  Future<String> _getDeviceId() async {
    // In production, use device_info_plus or similar package
    return 'user_${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Simple JSON string parser (replace with proper JSON library in production)
  Map<String, dynamic> _parseJsonString(String jsonString) {
    try {
      return json.decode(jsonString) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Failed to parse JSON: $e');
      return <String, dynamic>{};
    }
  }

  /// Simple JSON stringify (replace with proper JSON library in production)
  String _jsonStringify(Map<String, dynamic> data) {
    try {
      return json.encode(data);
    } catch (e) {
      debugPrint('Failed to stringify JSON: $e');
      return '{}';
    }
  }

  /// Dispose resources
  void dispose() {
    _profileController.close();
    debugPrint('🗑️ UserPreferenceManager disposed');
  }
}