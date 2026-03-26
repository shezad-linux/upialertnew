import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'admob_service.dart';

/// Enum for reward benefit types
enum RewardBenefitType {
  premiumExportPdf,
  premiumExportExcel,
  enhancedAnalytics,
  customNotifications
}

/// Data class for reward benefits
class RewardBenefit {
  final RewardBenefitType type;
  final String title;
  final String description;
  final Duration duration;
  final String iconName;

  const RewardBenefit({
    required this.type,
    required this.title,
    required this.description,
    required this.duration,
    required this.iconName,
  });

  static const List<RewardBenefit> availableBenefits = [
    RewardBenefit(
      type: RewardBenefitType.premiumExportPdf,
      title: 'Premium PDF Export',
      description: 'Export transactions with advanced formatting and charts',
      duration: Duration(days: 7),
      iconName: 'picture_as_pdf',
    ),
    RewardBenefit(
      type: RewardBenefitType.premiumExportExcel,
      title: 'Excel Export with Analytics',
      description: 'Export to Excel with pivot tables and analysis',
      duration: Duration(days: 7),
      iconName: 'table_chart',
    ),
    RewardBenefit(
      type: RewardBenefitType.enhancedAnalytics,
      title: 'Enhanced Analytics',
      description: 'Access detailed spending patterns and insights',
      duration: Duration(days: 3),
      iconName: 'analytics',
    ),
    RewardBenefit(
      type: RewardBenefitType.customNotifications,
      title: 'Custom Notification Sounds',
      description: 'Use custom sounds for different payment amounts',
      duration: Duration(days: 7),
      iconName: 'notifications_active',
    ),
  ];

  static RewardBenefit? getBenefitByType(RewardBenefitType type) {
    try {
      return availableBenefits.firstWhere((benefit) => benefit.type == type);
    } catch (e) {
      return null;
    }
  }
}

/// Data class for tracking reward usage
class RewardUsageStats {
  final int totalRewardsEarned;
  final int totalRewardsUsed;
  final Map<RewardBenefitType, int> benefitUsageCount;
  final DateTime lastRewardEarned;
  final DateTime lastRewardUsed;

  const RewardUsageStats({
    required this.totalRewardsEarned,
    required this.totalRewardsUsed,
    required this.benefitUsageCount,
    required this.lastRewardEarned,
    required this.lastRewardUsed,
  });

  factory RewardUsageStats.empty() {
    final now = DateTime.now();
    return RewardUsageStats(
      totalRewardsEarned: 0,
      totalRewardsUsed: 0,
      benefitUsageCount: {},
      lastRewardEarned: now,
      lastRewardUsed: now,
    );
  }

  RewardUsageStats copyWith({
    int? totalRewardsEarned,
    int? totalRewardsUsed,
    Map<RewardBenefitType, int>? benefitUsageCount,
    DateTime? lastRewardEarned,
    DateTime? lastRewardUsed,
  }) {
    return RewardUsageStats(
      totalRewardsEarned: totalRewardsEarned ?? this.totalRewardsEarned,
      totalRewardsUsed: totalRewardsUsed ?? this.totalRewardsUsed,
      benefitUsageCount: benefitUsageCount ?? this.benefitUsageCount,
      lastRewardEarned: lastRewardEarned ?? this.lastRewardEarned,
      lastRewardUsed: lastRewardUsed ?? this.lastRewardUsed,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalRewardsEarned': totalRewardsEarned,
      'totalRewardsUsed': totalRewardsUsed,
      'benefitUsageCount': benefitUsageCount.map((key, value) => 
          MapEntry(key.index.toString(), value)),
      'lastRewardEarned': lastRewardEarned.toIso8601String(),
      'lastRewardUsed': lastRewardUsed.toIso8601String(),
    };
  }

  factory RewardUsageStats.fromJson(Map<String, dynamic> json) {
    final benefitUsageMap = <RewardBenefitType, int>{};
    final benefitUsageJson = json['benefitUsageCount'] as Map<String, dynamic>? ?? {};
    
    for (final entry in benefitUsageJson.entries) {
      final benefitType = RewardBenefitType.values[int.parse(entry.key)];
      benefitUsageMap[benefitType] = entry.value as int;
    }

    return RewardUsageStats(
      totalRewardsEarned: json['totalRewardsEarned'] as int? ?? 0,
      totalRewardsUsed: json['totalRewardsUsed'] as int? ?? 0,
      benefitUsageCount: benefitUsageMap,
      lastRewardEarned: DateTime.tryParse(json['lastRewardEarned'] as String? ?? '') ?? DateTime.now(),
      lastRewardUsed: DateTime.tryParse(json['lastRewardUsed'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

/// Events for rewarded ad system
abstract class RewardedAdEvent {
  const RewardedAdEvent();
}

class RewardedAdLoaded extends RewardedAdEvent {
  const RewardedAdLoaded();
}

class RewardedAdFailedToLoad extends RewardedAdEvent {
  final String error;
  const RewardedAdFailedToLoad(this.error);
}

class RewardedAdShown extends RewardedAdEvent {
  const RewardedAdShown();
}

class RewardedAdDismissed extends RewardedAdEvent {
  const RewardedAdDismissed();
}

class RewardEarned extends RewardedAdEvent {
  final RewardBenefitType benefitType;
  final RewardBenefit benefit;
  const RewardEarned(this.benefitType, this.benefit);
}

class RewardBenefitActivated extends RewardedAdEvent {
  final RewardBenefitType benefitType;
  final DateTime expiresAt;
  const RewardBenefitActivated(this.benefitType, this.expiresAt);
}

/// Manager for rewarded ads and benefit tracking
class RewardedAdManager {
  static final RewardedAdManager _instance = RewardedAdManager._internal();
  factory RewardedAdManager() => _instance;
  RewardedAdManager._internal();

  static const String _usageStatsKey = 'rewarded_ad_usage_stats';
  static const String _activeBenefitsKey = 'active_reward_benefits';
  static const String _abusePreventionKey = 'reward_abuse_prevention';

  final AdMobService _adMobService = AdMobService();
  
  final StreamController<RewardedAdEvent> _eventController = StreamController<RewardedAdEvent>.broadcast();
  
  RewardedAd? _rewardedAd;
  bool _isLoading = false;
  bool _isInitialized = false;
  
  RewardUsageStats _usageStats = RewardUsageStats.empty();
  final Map<RewardBenefitType, DateTime> _activeBenefits = {};
  
  // Abuse prevention
  static const int _maxRewardsPerDay = 5;
  static const int _maxRewardsPerHour = 2;
  static const Duration _minTimeBetweenRewards = Duration(minutes: 10);
  
  final List<DateTime> _rewardTimestamps = [];

  /// Stream of rewarded ad events
  Stream<RewardedAdEvent> get eventStream => _eventController.stream;

  /// Check if manager is initialized
  bool get isInitialized => _isInitialized;

  /// Check if rewarded ad is available
  bool get isRewardedAdAvailable => _rewardedAd != null && !_isLoading;

  /// Get current usage statistics
  RewardUsageStats get usageStats => _usageStats;

  /// Get active benefits
  Map<RewardBenefitType, DateTime> get activeBenefits => Map.from(_activeBenefits);

  /// Initialize the rewarded ad manager
  Future<void> initialize() async {
    if (_isInitialized) {
      debugPrint('ℹ️ RewardedAdManager already initialized');
      return;
    }

    try {
      // Ensure dependencies are initialized
      if (!_adMobService.isInitialized) {
        await _adMobService.initialize();
      }

      // Load usage stats and active benefits
      await _loadUsageStats();
      await _loadActiveBenefits();
      await _loadAbusePreventionData();

      // Clean expired benefits
      await _cleanExpiredBenefits();

      // Preload first rewarded ad
      _loadRewardedAd();

      _isInitialized = true;
      debugPrint('✅ RewardedAdManager initialized successfully');
    } catch (e) {
      debugPrint('❌ Failed to initialize RewardedAdManager: $e');
      rethrow;
    }
  }

  /// Show rewarded ad for specific benefit
  Future<bool> showRewardedAdForBenefit(RewardBenefitType benefitType) async {
    if (!_isInitialized) {
      debugPrint('❌ RewardedAdManager not initialized');
      return false;
    }

    // Check abuse prevention
    if (!_canShowRewardedAd()) {
      debugPrint('🚫 Rewarded ad blocked by abuse prevention');
      return false;
    }

    // Check if ad is available
    if (_rewardedAd == null) {
      debugPrint('⚠️ No rewarded ad available');
      _loadRewardedAd(); // Load for next time
      return false;
    }

    try {
      bool rewardEarned = false;
      
      // Set up reward callback
      await _rewardedAd!.show(
        onUserEarnedReward: (ad, reward) async {
          debugPrint('🎁 User earned reward: ${reward.amount} ${reward.type}');
          rewardEarned = true;
          await _processRewardEarned(benefitType);
        },
      );

      _eventController.add(const RewardedAdShown());

      // Clear the ad and load a new one
      _rewardedAd = null;
      _loadRewardedAd();

      return rewardEarned;
    } catch (e) {
      debugPrint('❌ Error showing rewarded ad: $e');
      _eventController.add(RewardedAdFailedToLoad(e.toString()));
      return false;
    }
  }

  /// Check if a specific benefit is currently active
  bool isBenefitActive(RewardBenefitType benefitType) {
    final expiryTime = _activeBenefits[benefitType];
    if (expiryTime == null) return false;
    return DateTime.now().isBefore(expiryTime);
  }

  /// Get remaining time for a benefit
  Duration getBenefitTimeRemaining(RewardBenefitType benefitType) {
    if (!isBenefitActive(benefitType)) return Duration.zero;
    return _activeBenefits[benefitType]!.difference(DateTime.now());
  }

  /// Get all currently active benefits with their expiry times
  Map<RewardBenefitType, Duration> getActiveBenefitsWithTimeRemaining() {
    final result = <RewardBenefitType, Duration>{};
    final now = DateTime.now();
    
    for (final entry in _activeBenefits.entries) {
      if (now.isBefore(entry.value)) {
        result[entry.key] = entry.value.difference(now);
      }
    }
    
    return result;
  }

  /// Check if user can show rewarded ad (abuse prevention)
  bool _canShowRewardedAd() {
    final now = DateTime.now();
    
    // Clean old timestamps
    _rewardTimestamps.removeWhere((timestamp) => 
        now.difference(timestamp) > const Duration(days: 1));

    // Check daily limit
    final todayRewards = _rewardTimestamps.where((timestamp) => 
        now.difference(timestamp) < const Duration(days: 1)).length;
    if (todayRewards >= _maxRewardsPerDay) {
      debugPrint('🚫 Daily reward limit reached: $todayRewards/$_maxRewardsPerDay');
      return false;
    }

    // Check hourly limit
    final hourlyRewards = _rewardTimestamps.where((timestamp) => 
        now.difference(timestamp) < const Duration(hours: 1)).length;
    if (hourlyRewards >= _maxRewardsPerHour) {
      debugPrint('🚫 Hourly reward limit reached: $hourlyRewards/$_maxRewardsPerHour');
      return false;
    }

    // Check minimum time between rewards
    if (_rewardTimestamps.isNotEmpty) {
      final lastReward = _rewardTimestamps.last;
      if (now.difference(lastReward) < _minTimeBetweenRewards) {
        debugPrint('🚫 Minimum time between rewards not met');
        return false;
      }
    }

    return true;
  }

  /// Process reward earned
  Future<void> _processRewardEarned(RewardBenefitType benefitType) async {
    final now = DateTime.now();
    final benefit = RewardBenefit.getBenefitByType(benefitType);
    
    if (benefit == null) {
      debugPrint('❌ Unknown benefit type: $benefitType');
      return;
    }

    // Record reward timestamp for abuse prevention
    _rewardTimestamps.add(now);
    await _saveAbusePreventionData();

    // Update usage stats
    final newBenefitUsage = Map<RewardBenefitType, int>.from(_usageStats.benefitUsageCount);
    newBenefitUsage[benefitType] = (newBenefitUsage[benefitType] ?? 0) + 1;

    _usageStats = _usageStats.copyWith(
      totalRewardsEarned: _usageStats.totalRewardsEarned + 1,
      totalRewardsUsed: _usageStats.totalRewardsUsed + 1,
      benefitUsageCount: newBenefitUsage,
      lastRewardEarned: now,
      lastRewardUsed: now,
    );

    // Activate benefit
    final expiryTime = now.add(benefit.duration);
    _activeBenefits[benefitType] = expiryTime;

    // Save data
    await _saveUsageStats();
    await _saveActiveBenefits();

    // Emit events
    _eventController.add(RewardEarned(benefitType, benefit));
    _eventController.add(RewardBenefitActivated(benefitType, expiryTime));

    debugPrint('🎁 Reward benefit activated: ${benefit.title} (expires: $expiryTime)');
  }

  /// Load rewarded ad
  void _loadRewardedAd() {
    if (_isLoading || _rewardedAd != null) {
      return;
    }

    _isLoading = true;
    
    RewardedAd.load(
      adUnitId: _adMobService.rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          debugPrint('✅ Rewarded ad loaded');
          _rewardedAd = ad;
          _isLoading = false;
          
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              debugPrint('ℹ️ Rewarded ad dismissed');
              _eventController.add(const RewardedAdDismissed());
              ad.dispose();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint('❌ Rewarded ad failed to show: $error');
              _eventController.add(RewardedAdFailedToLoad(error.toString()));
              ad.dispose();
            },
          );
          
          _eventController.add(const RewardedAdLoaded());
        },
        onAdFailedToLoad: (error) {
          debugPrint('❌ Rewarded ad failed to load: $error');
          _isLoading = false;
          _eventController.add(RewardedAdFailedToLoad(error.toString()));
        },
      ),
    );
  }

  /// Clean expired benefits
  Future<void> _cleanExpiredBenefits() async {
    final now = DateTime.now();
    final expiredBenefits = <RewardBenefitType>[];
    
    for (final entry in _activeBenefits.entries) {
      if (now.isAfter(entry.value)) {
        expiredBenefits.add(entry.key);
      }
    }
    
    for (final benefitType in expiredBenefits) {
      _activeBenefits.remove(benefitType);
      debugPrint('⏰ Benefit expired: $benefitType');
    }
    
    if (expiredBenefits.isNotEmpty) {
      await _saveActiveBenefits();
    }
  }

  /// Load usage statistics from storage
  Future<void> _loadUsageStats() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final statsJson = prefs.getString(_usageStatsKey);
      
      if (statsJson != null) {
        final statsData = json.decode(statsJson) as Map<String, dynamic>;
        _usageStats = RewardUsageStats.fromJson(statsData);
      }
    } catch (e) {
      debugPrint('⚠️ Failed to load usage stats: $e');
      _usageStats = RewardUsageStats.empty();
    }
  }

  /// Save usage statistics to storage
  Future<void> _saveUsageStats() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final statsJson = json.encode(_usageStats.toJson());
      await prefs.setString(_usageStatsKey, statsJson);
    } catch (e) {
      debugPrint('❌ Failed to save usage stats: $e');
    }
  }

  /// Load active benefits from storage
  Future<void> _loadActiveBenefits() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final benefitsJson = prefs.getString(_activeBenefitsKey);
      
      if (benefitsJson != null) {
        final benefitsData = json.decode(benefitsJson) as Map<String, dynamic>;
        
        _activeBenefits.clear();
        for (final entry in benefitsData.entries) {
          final benefitType = RewardBenefitType.values[int.parse(entry.key)];
          final expiryTime = DateTime.tryParse(entry.value as String);
          if (expiryTime != null) {
            _activeBenefits[benefitType] = expiryTime;
          }
        }
      }
    } catch (e) {
      debugPrint('⚠️ Failed to load active benefits: $e');
      _activeBenefits.clear();
    }
  }

  /// Save active benefits to storage
  Future<void> _saveActiveBenefits() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final benefitsData = _activeBenefits.map((key, value) => 
          MapEntry(key.index.toString(), value.toIso8601String()));
      
      final benefitsJson = json.encode(benefitsData);
      await prefs.setString(_activeBenefitsKey, benefitsJson);
    } catch (e) {
      debugPrint('❌ Failed to save active benefits: $e');
    }
  }

  /// Load abuse prevention data
  Future<void> _loadAbusePreventionData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final timestampsJson = prefs.getStringList(_abusePreventionKey) ?? [];
      
      _rewardTimestamps.clear();
      for (final timestampStr in timestampsJson) {
        final timestamp = DateTime.tryParse(timestampStr);
        if (timestamp != null) {
          _rewardTimestamps.add(timestamp);
        }
      }
    } catch (e) {
      debugPrint('⚠️ Failed to load abuse prevention data: $e');
      _rewardTimestamps.clear();
    }
  }

  /// Save abuse prevention data
  Future<void> _saveAbusePreventionData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final timestampsJson = _rewardTimestamps.map((t) => t.toIso8601String()).toList();
      await prefs.setStringList(_abusePreventionKey, timestampsJson);
    } catch (e) {
      debugPrint('❌ Failed to save abuse prevention data: $e');
    }
  }

  /// Dispose resources
  void dispose() {
    _rewardedAd?.dispose();
    _eventController.close();
    _isInitialized = false;
    debugPrint('🗑️ RewardedAdManager disposed');
  }
}