import 'package:flutter/foundation.dart';
import 'ad_manager.dart';
import 'injection.dart' as di;

/// Helper class for common ad operations and integration points
class AdHelper {
  static final AdManager _adManager = di.sl<AdManager>();

  /// Show interstitial ad when user accesses export functionality
  static Future<void> showExportInterstitial() async {
    debugPrint('🎯 Triggering export interstitial ad');
    await _adManager.showInterstitialAd(AdContext.exportAction);
  }

  /// Show interstitial ad when user reaches session milestones
  static Future<void> showSessionMilestoneInterstitial() async {
    debugPrint('🎯 Triggering session milestone interstitial ad');
    await _adManager.showInterstitialAd(AdContext.sessionMilestone);
  }

  /// Show interstitial ad when user accesses premium features
  static Future<void> showFeatureAccessInterstitial() async {
    debugPrint('🎯 Triggering feature access interstitial ad');
    await _adManager.showInterstitialAd(AdContext.featureAccess);
  }

  /// Show interstitial ad when navigating to settings
  static Future<void> showSettingsInterstitial() async {
    debugPrint('🎯 Triggering settings navigation interstitial ad');
    await _adManager.showInterstitialAd(AdContext.settingsNavigation);
  }

  /// Show rewarded ad for premium benefits
  static Future<void> showRewardedAdForBenefits() async {
    debugPrint('🎁 Showing rewarded ad for premium benefits');
    await _adManager.showRewardedAd();
  }

  /// Check if an interstitial ad should be shown (respects frequency limits)
  static Future<bool> canShowInterstitial() async {
    return await _adManager.shouldShowInterstitialAd();
  }

  /// Reset session limits (call when new app session starts)
  static void resetSessionLimits() {
    _adManager.resetSessionLimits();
    debugPrint('🔄 Ad session limits reset');
  }

  /// Preload ads for better performance
  static void preloadAds() {
    _adManager.preloadAds();
    debugPrint('⚡ Preloading ads for better performance');
  }

  /// Get ad event stream for listening to ad events
  static Stream<AdEvent> get adEventStream => _adManager.adEventStream;

  /// Check if ad manager is ready
  static bool get isReady => _adManager.isInitialized && !_adManager.isPaused && !_adManager.isInBackground;
  
  /// Wait for ad manager to be ready
  static Future<bool> waitForReady({Duration timeout = const Duration(seconds: 10)}) async {
    final stopwatch = Stopwatch()..start();
    
    while (!isReady && stopwatch.elapsed < timeout) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
    
    return isReady;
  }

  /// Force resume ads (for debugging stuck states)
  static void forceResumeAds() {
    debugPrint('🔧 AdHelper.forceResumeAds() - forcing ad manager resume');
    _adManager.forceResumeAds();
  }

  /// Get current ad manager state for debugging
  static Map<String, dynamic> getAdManagerState() {
    return {
      'isInitialized': _adManager.isInitialized,
      'isPaused': _adManager.isPaused,
      'isInBackground': _adManager.isInBackground,
      'isReady': isReady,
    };
  }
}