import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:alertpay/core/services/ad_manager.dart';

import 'package:alertpay/core/services/performance_manager.dart';
import 'package:alertpay/core/services/privacy_manager.dart';
import 'package:alertpay/core/services/user_preference_manager.dart';
import 'package:alertpay/core/services/data_isolation_service.dart';
import 'package:alertpay/core/services/injection.dart' as di;

// Fake classes for stable testing
class FakePerformanceManager extends Fake implements PerformanceManager {
  @override
  void trackAdImpression(AdType type, AdPlacement? placement, {String? adUnitId}) {}
  @override
  void trackAdFailure(AdType type, AdPlacement? placement, String error, {String? adUnitId}) {}
  @override
  void trackAdClick(AdType type, AdPlacement? placement, {String? adUnitId}) {}
  @override
  Future<void> initialize() async {}
}

class FakePrivacyManager extends Fake implements PrivacyManager {
  @override
  bool allowsPersonalizedAds() => true;
  @override
  ChildSafetyConfig getChildSafetyConfig() => ChildSafetyConfig.defaults();
  @override
  Map<String, dynamic> getAdRequestParameters() => {};
  @override
  Future<void> initialize() async {}
  @override
  bool get isInitialized => true;
}

class FakeUserPreferenceManager extends Fake implements UserPreferenceManager {
  @override
  bool shouldReduceAdFrequency() => false;
  @override
  double getFrequencyMultiplier() => 1.0;
  @override
  Future<void> recordAdImpression() async {}
  @override
  Future<void> recordAdClick() async {}
  @override
  Future<void> initialize() async {}
}

class FakeDataIsolationService extends Fake implements DataIsolationService {
  @override
  Map<String, dynamic> sanitizeDataForSharing(Map<String, dynamic> data) => data;
  @override
  Map<String, dynamic> createIsolatedAdRequestParams() => {};
  @override
  bool validateAdRequestSafety(Map<String, dynamic> params) => true;
  @override
  Future<void> initialize() async {}
}

void main() {
  group('AdManager', () {
    late AdManager adManager;

    setUpAll(() {
      di.sl.allowReassignment = true;
    });

    setUp(() async {
      // Set up SharedPreferences mock
      SharedPreferences.setMockInitialValues({});
      
      // Register fakes in di.sl
      di.sl.registerSingleton<PerformanceManager>(FakePerformanceManager());
      di.sl.registerSingleton<PrivacyManager>(FakePrivacyManager());
      di.sl.registerSingleton<UserPreferenceManager>(FakeUserPreferenceManager());
      di.sl.registerSingleton<DataIsolationService>(FakeDataIsolationService());
      
      adManager = AdManager();
      adManager.resetForTesting();
      await adManager.initialize();
    });

    tearDown(() {
      adManager.dispose();
      di.sl.reset();
    });

    test('should initialize successfully', () async {
      // Test that AdManager can be created
      expect(adManager, isNotNull);
      expect(adManager.isInitialized, isTrue);
    });

    test('should track session interstitial count', () {
      expect(adManager.sessionInterstitialCount, equals(0));
    });

    test('should reset session limits', () {
      adManager.resetSessionLimits();
      expect(adManager.sessionInterstitialCount, equals(0));
    });

    test('should handle pause and resume correctly', () async {
      adManager.pauseAds();
      expect(adManager.isPaused, isTrue);
      expect(adManager.isInBackground, isTrue);

      adManager.resumeAds();
      // Resume has a 500ms delay
      await Future.delayed(const Duration(milliseconds: 600));
      expect(adManager.isPaused, isFalse);
      expect(adManager.isInBackground, isFalse);
    });

    test('should provide ad event stream', () {
      expect(adManager.adEventStream, isNotNull);
      expect(adManager.adEventStream, isA<Stream<AdEvent>>());
    });

    test('should not show interstitial when paused', () async {
      adManager.pauseAds();
      final shouldShow = await adManager.shouldShowInterstitialAd();
      expect(shouldShow, isFalse);
    });

    test('should not show interstitial when in background', () async {
      adManager.pauseAds(); // This sets background mode
      final shouldShow = await adManager.shouldShowInterstitialAd();
      expect(shouldShow, isFalse);
    });

    test('should handle disposal correctly', () {
      adManager.dispose();
      expect(adManager.isInitialized, isFalse);
    });
  });

  group('AdEvent', () {
    test('should create ad event with timestamp', () {
      final event = AdEvent(
        type: AdEventType.loaded,
        adType: AdType.banner,
        placement: AdPlacement.dashboardBottom,
      );

      expect(event.type, equals(AdEventType.loaded));
      expect(event.adType, equals(AdType.banner));
      expect(event.placement, equals(AdPlacement.dashboardBottom));
      expect(event.timestamp, isNotNull);
      expect(event.error, isNull);
    });

    test('should create ad event with error', () {
      const errorMessage = 'Ad failed to load';
      final event = AdEvent(
        type: AdEventType.failedToLoad,
        adType: AdType.interstitial,
        error: errorMessage,
      );

      expect(event.type, equals(AdEventType.failedToLoad));
      expect(event.adType, equals(AdType.interstitial));
      expect(event.error, equals(errorMessage));
    });
  });

  group('FrequencyConfig', () {
    test('should have default values', () {
      const config = FrequencyConfig();
      
      expect(config.maxInterstitialPerHour, equals(12));
      expect(config.maxInterstitialPerSession, equals(20));
      expect(config.minInterstitialInterval, equals(Duration(minutes: 5)));
      expect(config.bannerRefreshInterval, equals(Duration(seconds: 45)));
      expect(config.maxConsecutiveDismissals, equals(5));
    });

    test('should allow custom values', () {
      const config = FrequencyConfig(
        maxInterstitialPerHour: 3,
        maxInterstitialPerSession: 5,
        minInterstitialInterval: Duration(minutes: 15),
        bannerRefreshInterval: Duration(seconds: 30),
        maxConsecutiveDismissals: 2,
      );
      
      expect(config.maxInterstitialPerHour, equals(3));
      expect(config.maxInterstitialPerSession, equals(5));
      expect(config.minInterstitialInterval, equals(Duration(minutes: 15)));
      expect(config.bannerRefreshInterval, equals(Duration(seconds: 30)));
      expect(config.maxConsecutiveDismissals, equals(2));
    });
  });
}