import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'admob_service.dart';
import 'performance_manager.dart';
import 'privacy_manager.dart';
import 'user_preference_manager.dart';
import 'data_isolation_service.dart';
import 'injection.dart' as di;

/// Enum for different ad placements in the app
enum AdPlacement {
  dashboardBottom,
  dashboardTop,
  transactionListBottom,
  transactionListTop,
  settingsBottom,
  settingsTop,
  exportPreview,
  featureUnlock,
  adPreferencesBottom,
  permissionsBottom
}

/// Enum for different ad contexts/triggers
enum AdContext {
  appLaunch,
  featureAccess,
  sessionMilestone,
  exportAction,
  settingsNavigation,
  transactionView,
  searchAction,
  filterAction,
  screenTransition,
  userInteraction
}

/// Enum for different ad types
enum AdType {
  banner,
  interstitial,
  rewarded
}

/// Enum for ad events
enum AdEventType {
  loaded,
  failedToLoad,
  shown,
  clicked,
  dismissed,
  rewarded
}

/// Ad event data class
class AdEvent {
  final AdEventType type;
  final AdType adType;
  final AdPlacement? placement;
  final String? error;
  final DateTime timestamp;

  AdEvent({
    required this.type,
    required this.adType,
    this.placement,
    this.error,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// Frequency management configuration
class FrequencyConfig {
  final int maxInterstitialPerHour;
  final int maxInterstitialPerSession;
  final Duration minInterstitialInterval;
  final Duration bannerRefreshInterval;
  final int maxConsecutiveDismissals;

  const FrequencyConfig({
    this.maxInterstitialPerHour = 12,  // Increased from 6 to 12
    this.maxInterstitialPerSession = 20,  // Increased from 10 to 20
    this.minInterstitialInterval = const Duration(minutes: 5),  // Reduced from 10 to 5 minutes
    this.bannerRefreshInterval = const Duration(seconds: 45),  // Reduced from 60 to 45 seconds
    this.maxConsecutiveDismissals = 5,  // Increased from 3 to 5
  });
}

/// Central ad management service with smart placement and frequency control
class AdManager {
  static final AdManager _instance = AdManager._internal();
  factory AdManager() => _instance;
  AdManager._internal();

  final AdMobService _adMobService = AdMobService();
  final StreamController<AdEvent> _eventController = StreamController<AdEvent>.broadcast();
  final FrequencyConfig _frequencyConfig = const FrequencyConfig();
  
  // Injected services
  PerformanceManager? _performanceManager;
  PrivacyManager? _privacyManager;
  UserPreferenceManager? _userPreferenceManager;
  DataIsolationService? _dataIsolationService;

  // State management
  bool _isInitialized = false;
  bool _isInBackground = false;
  bool _isPaused = false;
  Completer<void>? _initCompleter;
  
  // Frequency tracking
  final List<DateTime> _interstitialShownTimes = [];
  final List<DateTime> _interstitialDismissalTimes = [];
  int _sessionInterstitialCount = 0;
  DateTime? _lastInterstitialTime;
  
  // Banner management
  final Map<AdPlacement, BannerAd?> _bannerAds = {};
  final Map<AdPlacement, Timer?> _bannerRefreshTimers = {};
  
  // Interstitial preloading
  InterstitialAd? _preloadedInterstitialAd;
  bool _isLoadingInterstitial = false;
  
  // Rewarded ad management
  RewardedAd? _rewardedAd;
  bool _isLoadingRewarded = false;

  /// Stream of ad events
  Stream<AdEvent> get adEventStream => _eventController.stream;

  /// Initialize the ad manager
  Future<void> initialize() async {
    if (_isInitialized) {
      debugPrint('ℹ️ AdManager already initialized');
      return;
    }

    if (_initCompleter != null) {
      debugPrint('⏳ AdManager initialization already in progress, waiting...');
      return _initCompleter!.future;
    }

    _initCompleter = Completer<void>();

    try {
      debugPrint('🚀 AdManager initializing... (paused: $_isPaused, background: $_isInBackground)');
      
      // Ensure AdMob service is initialized
      if (!_adMobService.isInitialized) {
        await _adMobService.initialize();
      }

      // Get injected services
      try {
        _performanceManager = di.sl<PerformanceManager>();
        _privacyManager = di.sl<PrivacyManager>();
        _userPreferenceManager = di.sl<UserPreferenceManager>();
        _dataIsolationService = di.sl<DataIsolationService>();
      } catch (e) {
        debugPrint('⚠️ Some services not available during AdManager init: $e');
      }

      // Load frequency data from storage
      await _loadFrequencyData();

      // Ensure we start in active state
      _isPaused = false;
      _isInBackground = false;

      // Start preloading ads
      preloadAds();

      _isInitialized = true;
      _initCompleter!.complete();
      debugPrint('✅ AdManager initialized successfully (paused: $_isPaused, background: $_isInBackground)');
    } catch (e) {
      debugPrint('❌ Failed to initialize AdManager: $e');
      _initCompleter?.completeError(e);
      _initCompleter = null;
      rethrow;
    }
  }

  /// Check if an interstitial ad should be shown based on frequency limits
  Future<bool> shouldShowInterstitialAd() async {
    if (!_isInitialized || _isPaused || _isInBackground) {
      return false;
    }

    // Check privacy restrictions
    if (_privacyManager != null && !_privacyManager!.allowsPersonalizedAds()) {
      final childConfig = _privacyManager!.getChildSafetyConfig();
      if (childConfig.shouldRestrictAds) {
        debugPrint('🚫 Interstitial blocked: child safety restrictions');
        return false;
      }
    }

    // Check user preferences
    if (_userPreferenceManager != null) {
      if (_userPreferenceManager!.shouldReduceAdFrequency()) {
        debugPrint('🚫 Interstitial blocked: user preference to reduce frequency');
        return false;
      }
    }

    final now = DateTime.now();
    
    // Check minimum interval since last interstitial
    if (_lastInterstitialTime != null) {
      final timeSinceLastAd = now.difference(_lastInterstitialTime!);
      if (timeSinceLastAd < _frequencyConfig.minInterstitialInterval) {
        debugPrint('⏰ Interstitial blocked: minimum interval not met (${timeSinceLastAd.inMinutes}/${_frequencyConfig.minInterstitialInterval.inMinutes} min)');
        return false;
      }
    }

    // Apply user frequency multiplier
    final frequencyMultiplier = _userPreferenceManager?.getFrequencyMultiplier() ?? 1.0;
    final adjustedSessionLimit = (_frequencyConfig.maxInterstitialPerSession * frequencyMultiplier).round();
    final adjustedHourlyLimit = (_frequencyConfig.maxInterstitialPerHour * frequencyMultiplier).round();

    // Check session limit
    if (_sessionInterstitialCount >= adjustedSessionLimit) {
      debugPrint('🚫 Interstitial blocked: session limit reached ($_sessionInterstitialCount/$adjustedSessionLimit)');
      return false;
    }

    // Check hourly limit
    final oneHourAgo = now.subtract(const Duration(hours: 1));
    final recentAds = _interstitialShownTimes.where((time) => time.isAfter(oneHourAgo)).length;
    if (recentAds >= adjustedHourlyLimit) {
      debugPrint('🚫 Interstitial blocked: hourly limit reached ($recentAds/$adjustedHourlyLimit)');
      return false;
    }

    // Check consecutive dismissals (reduce frequency if user dismisses quickly)
    final recentDismissals = _interstitialDismissalTimes
        .where((time) => time.isAfter(now.subtract(const Duration(minutes: 30))))
        .length;
    if (recentDismissals >= _frequencyConfig.maxConsecutiveDismissals) {
      debugPrint('🚫 Interstitial blocked: too many recent dismissals ($recentDismissals)');
      return false;
    }

    return true;
  }

  /// Show a banner ad at the specified placement
  Future<void> showBannerAd(AdPlacement placement) async {
    if (!_isInitialized || _isPaused || _isInBackground) {
      debugPrint('⚠️ Cannot show banner ad: manager not ready');
      return;
    }

    // Dispose existing banner if any
    await _disposeBannerAd(placement);

    try {
      // Get privacy-compliant and isolated ad request parameters
      var adRequestParams = _privacyManager?.getAdRequestParameters() ?? <String, dynamic>{};
      
      // Ensure data isolation - no payment data in ad requests
      if (_dataIsolationService != null) {
        adRequestParams = _dataIsolationService!.sanitizeDataForSharing(adRequestParams);
        adRequestParams.addAll(_dataIsolationService!.createIsolatedAdRequestParams());
        
        // Validate request safety
        if (!_dataIsolationService!.validateAdRequestSafety(adRequestParams)) {
          debugPrint('❌ Ad request blocked: contains sensitive data');
          return;
        }
      }
      
      // Convert to string map for AdRequest
      final stringParams = adRequestParams.map((key, value) => MapEntry(key, value.toString()));
      final adRequest = AdRequest(extras: stringParams);

      final bannerAd = BannerAd(
        adUnitId: _adMobService.bannerAdUnitId,
        size: AdSize.banner,
        request: adRequest,
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            debugPrint('✅ Banner ad loaded for $placement');
            _eventController.add(AdEvent(
              type: AdEventType.loaded,
              adType: AdType.banner,
              placement: placement,
            ));
            
            // Track performance
            _performanceManager?.trackAdImpression(AdType.banner, placement, adUnitId: _adMobService.bannerAdUnitId);
            _userPreferenceManager?.recordAdImpression();
            
            _startBannerRefreshTimer(placement);
          },
          onAdFailedToLoad: (ad, error) {
            debugPrint('❌ Banner ad failed to load for $placement: $error');
            _eventController.add(AdEvent(
              type: AdEventType.failedToLoad,
              adType: AdType.banner,
              placement: placement,
              error: error.toString(),
            ));
            
            // Track failure
            _performanceManager?.trackAdFailure(AdType.banner, placement, error.toString(), adUnitId: _adMobService.bannerAdUnitId);
            
            ad.dispose();
            _bannerAds[placement] = null;
          },
          onAdClicked: (ad) {
            debugPrint('👆 Banner ad clicked for $placement');
            _eventController.add(AdEvent(
              type: AdEventType.clicked,
              adType: AdType.banner,
              placement: placement,
            ));
            
            // Track click
            _performanceManager?.trackAdClick(AdType.banner, placement, adUnitId: _adMobService.bannerAdUnitId);
            _userPreferenceManager?.recordAdClick();
          },
        ),
      );

      await bannerAd.load();
      _bannerAds[placement] = bannerAd;
    } catch (e) {
      debugPrint('❌ Error showing banner ad for $placement: $e');
      _eventController.add(AdEvent(
        type: AdEventType.failedToLoad,
        adType: AdType.banner,
        placement: placement,
        error: e.toString(),
      ));
    }
  }

  /// Show an interstitial ad with the specified context
  Future<void> showInterstitialAd(AdContext context) async {
    if (!await shouldShowInterstitialAd()) {
      return;
    }

    if (_preloadedInterstitialAd == null) {
      debugPrint('⚠️ No preloaded interstitial ad available');
      _preloadInterstitialAd(); // Load for next time
      return;
    }

    try {
      await _preloadedInterstitialAd!.show();
      
      // Record the ad showing
      final now = DateTime.now();
      _interstitialShownTimes.add(now);
      _lastInterstitialTime = now;
      _sessionInterstitialCount++;
      
      await _saveFrequencyData();
      
      debugPrint('✅ Interstitial ad shown for context: $context');
      _eventController.add(AdEvent(
        type: AdEventType.shown,
        adType: AdType.interstitial,
      ));

      // Clear the preloaded ad and load a new one
      _preloadedInterstitialAd = null;
      _preloadInterstitialAd();
    } catch (e) {
      debugPrint('❌ Error showing interstitial ad: $e');
      _eventController.add(AdEvent(
        type: AdEventType.failedToLoad,
        adType: AdType.interstitial,
        error: e.toString(),
      ));
    }
  }

  /// Show a rewarded ad
  Future<void> showRewardedAd() async {
    if (!_isInitialized || _isPaused || _isInBackground) {
      debugPrint('⚠️ Cannot show rewarded ad: manager not ready');
      return;
    }

    if (_rewardedAd == null) {
      debugPrint('⚠️ No rewarded ad available, loading...');
      await _loadRewardedAd();
      if (_rewardedAd == null) {
        debugPrint('❌ Failed to load rewarded ad');
        return;
      }
    }

    try {
      await _rewardedAd!.show(
        onUserEarnedReward: (ad, reward) {
          debugPrint('🎁 User earned reward: ${reward.amount} ${reward.type}');
          _eventController.add(AdEvent(
            type: AdEventType.rewarded,
            adType: AdType.rewarded,
          ));
        },
      );

      debugPrint('✅ Rewarded ad shown');
      _eventController.add(AdEvent(
        type: AdEventType.shown,
        adType: AdType.rewarded,
      ));

      // Clear the rewarded ad and load a new one
      _rewardedAd = null;
      _loadRewardedAd();
    } catch (e) {
      debugPrint('❌ Error showing rewarded ad: $e');
      _eventController.add(AdEvent(
        type: AdEventType.failedToLoad,
        adType: AdType.rewarded,
        error: e.toString(),
      ));
    }
  }

  /// Get banner ad for a specific placement
  BannerAd? getBannerAd(AdPlacement placement) {
    return _bannerAds[placement];
  }

  /// Preload ads for better user experience
  void preloadAds() {
    if (!_isInitialized || _isPaused || _isInBackground) {
      return;
    }

    _preloadInterstitialAd();
    _loadRewardedAd();
  }

  /// Pause ad operations (e.g., when app goes to background)
  void pauseAds() {
    debugPrint('⏸️ AdManager.pauseAds() called (was paused: $_isPaused, background: $_isInBackground)');
    _isPaused = true;
    _isInBackground = true;
    
    // Cancel all banner refresh timers
    for (final timer in _bannerRefreshTimers.values) {
      timer?.cancel();
    }
    _bannerRefreshTimers.clear();
    
    debugPrint('⏸️ Ad operations paused (now paused: $_isPaused, background: $_isInBackground)');
  }

  /// Resume ad operations (e.g., when app comes to foreground)
  void resumeAds() {
    debugPrint('▶️ AdManager.resumeAds() called (was paused: $_isPaused, background: $_isInBackground, initialized: $_isInitialized)');
    
    _isPaused = false;
    _isInBackground = false;
    
    debugPrint('▶️ Ad operations resuming... (now paused: $_isPaused, background: $_isInBackground)');

    if (!_isInitialized) {
      debugPrint('ℹ️ AdManager not initialized, skipping timer restart');
      return;
    }
    
    // Small delay to ensure app is fully resumed
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!_isPaused && !_isInBackground) {
        // Restart banner refresh timers for active banners
        for (final placement in _bannerAds.keys) {
          if (_bannerAds[placement] != null) {
            _startBannerRefreshTimer(placement);
          }
        }
        
        // Preload ads if needed
        preloadAds();
        
        debugPrint('▶️ Ad operations fully resumed (paused: $_isPaused, background: $_isInBackground)');
      } else {
        debugPrint('⚠️ Ad operations resume cancelled - state changed during delay (paused: $_isPaused, background: $_isInBackground)');
      }
    });
  }

  /// Force resume ads (for debugging or manual control)
  void forceResumeAds() {
    debugPrint('🔧 AdManager.forceResumeAds() called - forcing resume');
    _isPaused = false;
    _isInBackground = false;
    
    if (_isInitialized) {
      // Restart banner refresh timers for active banners
      for (final placement in _bannerAds.keys) {
        if (_bannerAds[placement] != null) {
          _startBannerRefreshTimer(placement);
        }
      }
      
      // Preload ads if needed
      preloadAds();
      
      debugPrint('🔧 Ads force resumed (paused: $_isPaused, background: $_isInBackground)');
    } else {
      debugPrint('⚠️ Cannot force resume: AdManager not initialized');
    }
  }

  /// Reset session counters (call when new session starts)
  void resetSessionLimits() {
    _sessionInterstitialCount = 0;
    debugPrint('🔄 Session ad limits reset');
  }

  /// Preload an interstitial ad
  Future<void> _preloadInterstitialAd() async {
    if (_isLoadingInterstitial || _preloadedInterstitialAd != null) return;
    
    // Skip ad loading in test environment to avoid platform channel errors
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      debugPrint('🧪 Skipping interstitial ad preload in test environment');
      return;
    }

    _isLoadingInterstitial = true;
    
    // Get privacy-compliant and isolated ad request parameters
    var adRequestParams = _privacyManager?.getAdRequestParameters() ?? <String, dynamic>{};
    
    // Ensure data isolation - no payment data in ad requests
    if (_dataIsolationService != null) {
      adRequestParams = _dataIsolationService!.sanitizeDataForSharing(adRequestParams);
      adRequestParams.addAll(_dataIsolationService!.createIsolatedAdRequestParams());
      
      // Validate request safety
      if (!_dataIsolationService!.validateAdRequestSafety(adRequestParams)) {
        debugPrint('❌ Interstitial ad request blocked: contains sensitive data');
        _isLoadingInterstitial = false;
        return;
      }
    }
    
    // Convert to string map for AdRequest
    final stringParams = adRequestParams.map((key, value) => MapEntry(key, value.toString()));
    final adRequest = AdRequest(extras: stringParams);
    
    InterstitialAd.load(
      adUnitId: _adMobService.interstitialAdUnitId,
      request: adRequest,
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          debugPrint('✅ Interstitial ad preloaded');
          _preloadedInterstitialAd = ad;
          _isLoadingInterstitial = false;
          
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (ad) {
              debugPrint('ℹ️ Interstitial ad shown');
              _performanceManager?.trackAdImpression(AdType.interstitial, null, adUnitId: _adMobService.interstitialAdUnitId);
              _userPreferenceManager?.recordAdImpression();
            },
            onAdDismissedFullScreenContent: (ad) {
              debugPrint('ℹ️ Interstitial ad dismissed');
              _interstitialDismissalTimes.add(DateTime.now());
              _userPreferenceManager?.recordAdDismissal('interstitial');
              _eventController.add(AdEvent(
                type: AdEventType.dismissed,
                adType: AdType.interstitial,
              ));
              ad.dispose();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint('❌ Interstitial ad failed to show: $error');
              _performanceManager?.trackAdFailure(AdType.interstitial, null, error.toString(), adUnitId: _adMobService.interstitialAdUnitId);
              _eventController.add(AdEvent(
                type: AdEventType.failedToLoad,
                adType: AdType.interstitial,
                error: error.toString(),
              ));
              ad.dispose();
            },
            onAdClicked: (ad) {
              debugPrint('👆 Interstitial ad clicked');
              _performanceManager?.trackAdClick(AdType.interstitial, null, adUnitId: _adMobService.interstitialAdUnitId);
              _userPreferenceManager?.recordAdClick();
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('❌ Interstitial ad failed to preload: $error');
          _isLoadingInterstitial = false;
          _performanceManager?.trackAdFailure(AdType.interstitial, null, error.toString(), adUnitId: _adMobService.interstitialAdUnitId);
          _eventController.add(AdEvent(
            type: AdEventType.failedToLoad,
            adType: AdType.interstitial,
            error: error.toString(),
          ));
        },
      ),
    );
  }

  /// Load a rewarded ad
  Future<void> _loadRewardedAd() async {
    if (_isLoadingRewarded || _rewardedAd != null) return;
    
    // Skip ad loading in test environment to avoid platform channel errors
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      debugPrint('🧪 Skipping rewarded ad load in test environment');
      return;
    }

    _isLoadingRewarded = true;
    
    // Get privacy-compliant and isolated ad request parameters
    var adRequestParams = _privacyManager?.getAdRequestParameters() ?? <String, dynamic>{};
    
    // Ensure data isolation - no payment data in ad requests
    if (_dataIsolationService != null) {
      adRequestParams = _dataIsolationService!.sanitizeDataForSharing(adRequestParams);
      adRequestParams.addAll(_dataIsolationService!.createIsolatedAdRequestParams());
      
      // Validate request safety
      if (!_dataIsolationService!.validateAdRequestSafety(adRequestParams)) {
        debugPrint('❌ Rewarded ad request blocked: contains sensitive data');
        _isLoadingRewarded = false;
        return;
      }
    }
    
    // Convert to string map for AdRequest
    final stringParams = adRequestParams.map((key, value) => MapEntry(key, value.toString()));
    final adRequest = AdRequest(extras: stringParams);
    
    RewardedAd.load(
      adUnitId: _adMobService.rewardedAdUnitId,
      request: adRequest,
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          debugPrint('✅ Rewarded ad loaded');
          _rewardedAd = ad;
          _isLoadingRewarded = false;
          
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (ad) {
              debugPrint('ℹ️ Rewarded ad shown');
              _performanceManager?.trackAdImpression(AdType.rewarded, null, adUnitId: _adMobService.rewardedAdUnitId);
              _userPreferenceManager?.recordAdImpression();
            },
            onAdDismissedFullScreenContent: (ad) {
              debugPrint('ℹ️ Rewarded ad dismissed');
              _eventController.add(AdEvent(
                type: AdEventType.dismissed,
                adType: AdType.rewarded,
              ));
              ad.dispose();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint('❌ Rewarded ad failed to show: $error');
              _performanceManager?.trackAdFailure(AdType.rewarded, null, error.toString(), adUnitId: _adMobService.rewardedAdUnitId);
              _eventController.add(AdEvent(
                type: AdEventType.failedToLoad,
                adType: AdType.rewarded,
                error: error.toString(),
              ));
              ad.dispose();
            },
            onAdClicked: (ad) {
              debugPrint('👆 Rewarded ad clicked');
              _performanceManager?.trackAdClick(AdType.rewarded, null, adUnitId: _adMobService.rewardedAdUnitId);
              _userPreferenceManager?.recordAdClick();
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('❌ Rewarded ad failed to load: $error');
          _isLoadingRewarded = false;
          _performanceManager?.trackAdFailure(AdType.rewarded, null, error.toString(), adUnitId: _adMobService.rewardedAdUnitId);
          _eventController.add(AdEvent(
            type: AdEventType.failedToLoad,
            adType: AdType.rewarded,
            error: error.toString(),
          ));
        },
      ),
    );
  }

  /// Start banner refresh timer for a placement
  void _startBannerRefreshTimer(AdPlacement placement) {
    _bannerRefreshTimers[placement]?.cancel();
    
    _bannerRefreshTimers[placement] = Timer.periodic(
      _frequencyConfig.bannerRefreshInterval,
      (timer) {
        if (!_isPaused && !_isInBackground) {
          debugPrint('🔄 Refreshing banner ad for $placement');
          showBannerAd(placement);
        }
      },
    );
  }

  /// Dispose banner ad for a placement
  Future<void> _disposeBannerAd(AdPlacement placement) async {
    _bannerRefreshTimers[placement]?.cancel();
    _bannerRefreshTimers[placement] = null;
    
    _bannerAds[placement]?.dispose();
    _bannerAds[placement] = null;
  }

  /// Load frequency data from persistent storage
  Future<void> _loadFrequencyData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load interstitial shown times (last 24 hours)
      final shownTimesJson = prefs.getStringList('interstitial_shown_times') ?? [];
      final now = DateTime.now();
      final oneDayAgo = now.subtract(const Duration(days: 1));
      
      _interstitialShownTimes.clear();
      for (final timeStr in shownTimesJson) {
        final time = DateTime.tryParse(timeStr);
        if (time != null && time.isAfter(oneDayAgo)) {
          _interstitialShownTimes.add(time);
        }
      }
      
      // Load dismissal times (last 1 hour)
      final dismissalTimesJson = prefs.getStringList('interstitial_dismissal_times') ?? [];
      final oneHourAgo = now.subtract(const Duration(hours: 1));
      
      _interstitialDismissalTimes.clear();
      for (final timeStr in dismissalTimesJson) {
        final time = DateTime.tryParse(timeStr);
        if (time != null && time.isAfter(oneHourAgo)) {
          _interstitialDismissalTimes.add(time);
        }
      }
      
      // Load last interstitial time
      final lastTimeStr = prefs.getString('last_interstitial_time');
      if (lastTimeStr != null) {
        _lastInterstitialTime = DateTime.tryParse(lastTimeStr);
      }
      
      debugPrint('📊 Loaded frequency data: ${_interstitialShownTimes.length} recent ads, ${_interstitialDismissalTimes.length} recent dismissals');
    } catch (e) {
      debugPrint('⚠️ Failed to load frequency data: $e');
    }
  }

  /// Save frequency data to persistent storage
  Future<void> _saveFrequencyData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Save interstitial shown times
      final shownTimesJson = _interstitialShownTimes.map((time) => time.toIso8601String()).toList();
      await prefs.setStringList('interstitial_shown_times', shownTimesJson);
      
      // Save dismissal times
      final dismissalTimesJson = _interstitialDismissalTimes.map((time) => time.toIso8601String()).toList();
      await prefs.setStringList('interstitial_dismissal_times', dismissalTimesJson);
      
      // Save last interstitial time
      if (_lastInterstitialTime != null) {
        await prefs.setString('last_interstitial_time', _lastInterstitialTime!.toIso8601String());
      }
    } catch (e) {
      debugPrint('⚠️ Failed to save frequency data: $e');
    }
  }

  /// Check if the manager is initialized
  bool get isInitialized => _isInitialized;

  /// Check if ads are currently paused
  bool get isPaused => _isPaused;

  /// Check if app is in background
  bool get isInBackground => _isInBackground;

  /// Get current session interstitial count
  int get sessionInterstitialCount => _sessionInterstitialCount;

  /// Dispose all resources
  void dispose() {
    // Cancel all timers
    for (final timer in _bannerRefreshTimers.values) {
      timer?.cancel();
    }
    _bannerRefreshTimers.clear();

    // Dispose all banner ads
    for (final ad in _bannerAds.values) {
      ad?.dispose();
    }
    _bannerAds.clear();

    // Dispose preloaded ads
    _preloadedInterstitialAd?.dispose();
    _rewardedAd?.dispose();

    // Close event stream
    _eventController.close();

    _isInitialized = false;
    _initCompleter = null;
    debugPrint('🗑️ AdManager disposed');
  }

  /// Reset the manager for testing purposes
  @visibleForTesting
  void resetForTesting() {
    _isInitialized = false;
    _initCompleter = null;
    _isPaused = false;
    _isInBackground = false;
    _interstitialShownTimes.clear();
    _interstitialDismissalTimes.clear();
    _sessionInterstitialCount = 0;
    _lastInterstitialTime = null;
    _bannerAds.clear();
    _bannerRefreshTimers.clear();
    _preloadedInterstitialAd = null;
    _isLoadingInterstitial = false;
    _rewardedAd = null;
    _isLoadingRewarded = false;
  }
}