import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:flutter/foundation.dart';
import 'admob_service.dart';

/// Manager for interstitial ads
class InterstitialAdManager {
  static final InterstitialAdManager _instance = InterstitialAdManager._internal();
  factory InterstitialAdManager() => _instance;
  InterstitialAdManager._internal();

  final AdMobService _adMobService = AdMobService();
  
  InterstitialAd? _interstitialAd;
  bool _isAdLoaded = false;
  int _numInterstitialLoadAttempts = 0;
  static const int maxFailedLoadAttempts = 3;

  /// Load an interstitial ad
  void loadAd() {
    if (!_adMobService.isInitialized) {
      debugPrint('⚠️ AdMob not initialized, skipping interstitial ad load');
      return;
    }

    InterstitialAd.load(
      adUnitId: _adMobService.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          debugPrint('✅ Interstitial ad loaded');
          _interstitialAd = ad;
          _isAdLoaded = true;
          _numInterstitialLoadAttempts = 0;

          // Set full screen content callback
          _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (ad) {
              debugPrint('ℹ️ Interstitial ad showed full screen content');
            },
            onAdDismissedFullScreenContent: (ad) {
              debugPrint('ℹ️ Interstitial ad dismissed');
              ad.dispose();
              _isAdLoaded = false;
              loadAd(); // Load next ad
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint('❌ Interstitial ad failed to show: $error');
              ad.dispose();
              _isAdLoaded = false;
              loadAd(); // Load next ad
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('❌ Interstitial ad failed to load: $error');
          _numInterstitialLoadAttempts++;
          _isAdLoaded = false;
          
          if (_numInterstitialLoadAttempts < maxFailedLoadAttempts) {
            debugPrint('ℹ️ Retrying interstitial ad load...');
            Future.delayed(const Duration(seconds: 5), loadAd);
          }
        },
      ),
    );
  }

  /// Show the interstitial ad if loaded
  Future<void> showAd() async {
    if (!_isAdLoaded || _interstitialAd == null) {
      debugPrint('⚠️ Interstitial ad not ready, loading...');
      loadAd();
      return;
    }

    await _interstitialAd!.show();
    _interstitialAd = null;
    _isAdLoaded = false;
  }

  /// Check if ad is ready to show
  bool get isAdReady => _isAdLoaded && _interstitialAd != null;

  /// Dispose resources
  void dispose() {
    _interstitialAd?.dispose();
    _interstitialAd = null;
    _isAdLoaded = false;
  }
}
