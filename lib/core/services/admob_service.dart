import 'dart:io';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:flutter/foundation.dart';

/// Configuration class for AdMob ad units
class AdUnitConfig {
  final String bannerAdUnitId;
  final String interstitialAdUnitId;
  final String rewardedAdUnitId;
  final bool isProduction;

  const AdUnitConfig({
    required this.bannerAdUnitId,
    required this.interstitialAdUnitId,
    required this.rewardedAdUnitId,
    required this.isProduction,
  });

  /// Test ad unit configuration for development
  static const AdUnitConfig test = AdUnitConfig(
    bannerAdUnitId: 'ca-app-pub-3940256099942544/6300978111',
    interstitialAdUnitId: 'ca-app-pub-3940256099942544/1033173712',
    rewardedAdUnitId: 'ca-app-pub-3940256099942544/5224354917',
    isProduction: false,
  );

  /// Production ad unit configuration
  static const AdUnitConfig production = AdUnitConfig(
    bannerAdUnitId: 'ca-app-pub-2324135355814969/2440844310',
    interstitialAdUnitId: 'ca-app-pub-2324135355814969/6008360710',
    rewardedAdUnitId: 'ca-app-pub-2324135355814969/7812590497',
    isProduction: true,
  );
}

/// Service for managing Google AdMob ads with environment-based configuration
class AdMobService {
  static final AdMobService _instance = AdMobService._internal();
  factory AdMobService() => _instance;
  AdMobService._internal();

  bool _isInitialized = false;
  late AdUnitConfig _currentConfig;

  /// Initialize AdMob SDK with environment-based configuration
  Future<void> initialize({AdUnitConfig? config}) async {
    if (_isInitialized) {
      debugPrint('ℹ️ AdMob already initialized');
      return;
    }

    try {
      // Set configuration based on environment
      _currentConfig = config ?? _getEnvironmentConfig();
      
      // Validate ad unit IDs before initialization
      if (!_validateAdUnitIds(_currentConfig)) {
        throw Exception('Invalid ad unit IDs detected');
      }

      debugPrint('ℹ️ Initializing AdMob SDK with ${_currentConfig.isProduction ? 'PRODUCTION' : 'TEST'} configuration...');
      
      // Skip SDK initialization in tests to avoid platform channel errors
      if (Platform.environment.containsKey('FLUTTER_TEST')) {
        debugPrint('🧪 Skipping AdMob SDK initialization in test environment');
        _isInitialized = true;
        return;
      }

      await MobileAds.instance.initialize();
      
      // Update request configuration
      final configuration = RequestConfiguration(
        testDeviceIds: _currentConfig.isProduction ? [] : ['YOUR_TEST_DEVICE_ID'], // Add test device IDs for debug mode
        tagForChildDirectedTreatment: TagForChildDirectedTreatment.no,
        tagForUnderAgeOfConsent: TagForUnderAgeOfConsent.no,
      );
      MobileAds.instance.updateRequestConfiguration(configuration);

      _isInitialized = true;
      debugPrint('✅ AdMob SDK initialized successfully with ${_currentConfig.isProduction ? 'production' : 'test'} ad units');
    } catch (e) {
      debugPrint('❌ Failed to initialize AdMob: $e');
      rethrow;
    }
  }

  /// Get environment-based configuration
  AdUnitConfig _getEnvironmentConfig() {
    // Use production config in release mode, test config in debug mode
    if (kReleaseMode) {
      return AdUnitConfig.production;
    } else {
      return AdUnitConfig.test;
    }
  }

  /// Validate ad unit IDs format and structure
  bool _validateAdUnitIds(AdUnitConfig config) {
    final adUnitPattern = RegExp(r'^ca-app-pub-\d{16}/\d{10}$');
    
    final isValidBanner = adUnitPattern.hasMatch(config.bannerAdUnitId);
    final isValidInterstitial = adUnitPattern.hasMatch(config.interstitialAdUnitId);
    final isValidRewarded = adUnitPattern.hasMatch(config.rewardedAdUnitId);

    if (!isValidBanner) {
      debugPrint('❌ Invalid banner ad unit ID: ${config.bannerAdUnitId}');
    }
    if (!isValidInterstitial) {
      debugPrint('❌ Invalid interstitial ad unit ID: ${config.interstitialAdUnitId}');
    }
    if (!isValidRewarded) {
      debugPrint('❌ Invalid rewarded ad unit ID: ${config.rewardedAdUnitId}');
    }

    return isValidBanner && isValidInterstitial && isValidRewarded;
  }

  /// Get banner ad unit ID for current platform
  String get bannerAdUnitId {
    if (!_isInitialized) {
      throw StateError('AdMob service not initialized. Call initialize() first.');
    }
    if (Platform.isAndroid || Platform.environment.containsKey('FLUTTER_TEST')) {
      return _currentConfig.bannerAdUnitId;
    } else {
      throw UnsupportedError('Unsupported platform');
    }
  }

  /// Get interstitial ad unit ID for current platform
  String get interstitialAdUnitId {
    if (!_isInitialized) {
      throw StateError('AdMob service not initialized. Call initialize() first.');
    }
    if (Platform.isAndroid || Platform.environment.containsKey('FLUTTER_TEST')) {
      return _currentConfig.interstitialAdUnitId;
    } else {
      throw UnsupportedError('Unsupported platform');
    }
  }

  /// Get rewarded ad unit ID for current platform
  String get rewardedAdUnitId {
    if (!_isInitialized) {
      throw StateError('AdMob service not initialized. Call initialize() first.');
    }
    if (Platform.isAndroid || Platform.environment.containsKey('FLUTTER_TEST')) {
      return _currentConfig.rewardedAdUnitId;
    } else {
      throw UnsupportedError('Unsupported platform');
    }
  }

  /// Get current ad unit configuration
  AdUnitConfig get currentConfig {
    if (!_isInitialized) {
      throw StateError('AdMob service not initialized. Call initialize() first.');
    }
    return _currentConfig;
  }

  /// Check if running in production mode
  bool get isProductionMode => _isInitialized ? _currentConfig.isProduction : false;

  /// Check if AdMob is initialized
  bool get isInitialized => _isInitialized;

  /// Dispose resources
  void dispose() {
    _isInitialized = false;
    debugPrint('ℹ️ AdMob service disposed');
  }
}