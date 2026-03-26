import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/ad_manager.dart';
import '../services/injection.dart' as di;

/// Loading states for banner ads
enum BannerAdLoadingState {
  initial,
  loading,
  loaded,
  failed,
  offline,
  timeout
}

/// Configuration for banner ad behavior
class BannerAdConfig {
  final Duration loadTimeout;
  final int maxRetryAttempts;
  final Duration retryDelay;
  final bool enableViewabilityTracking;
  final bool enableOfflineMode;
  final Duration viewabilityThreshold;

  const BannerAdConfig({
    this.loadTimeout = const Duration(seconds: 10),
    this.maxRetryAttempts = 3,
    this.retryDelay = const Duration(seconds: 2),
    this.enableViewabilityTracking = true,
    this.enableOfflineMode = true,
    this.viewabilityThreshold = const Duration(seconds: 1),
  });
}

/// Reusable banner ad widget with smart ad management, error handling, and offline support
class BannerAdWidget extends StatefulWidget {
  final AdSize adSize;
  final AdPlacement placement;
  final BannerAdConfig config;
  final Widget? loadingWidget;
  final Widget? errorWidget;
  final Widget? offlineWidget;
  final bool showLoadingIndicator;
  final EdgeInsets? margin;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final bool testMode; // For testing purposes

  const BannerAdWidget({
    super.key,
    this.adSize = AdSize.banner,
    required this.placement,
    this.config = const BannerAdConfig(),
    this.loadingWidget,
    this.errorWidget,
    this.offlineWidget,
    this.showLoadingIndicator = true,
    this.margin,
    this.borderRadius,
    this.backgroundColor,
    this.testMode = false,
  }) : super();

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget>
    with WidgetsBindingObserver, AutomaticKeepAliveClientMixin {
  final AdManager _adManager = di.sl<AdManager>();
  
  BannerAd? _bannerAd;
  BannerAdLoadingState _loadingState = BannerAdLoadingState.initial;
  int _retryAttempts = 0;
  Timer? _loadTimeout;
  Timer? _retryTimer;
  StreamSubscription<AdEvent>? _adEventSubscription;
  
  // Viewability tracking
  bool _isVisible = false;
  DateTime? _viewStartTime;
  
  // Offline mode
  bool _isOffline = false;

  @override
  bool get wantKeepAlive => _loadingState == BannerAdLoadingState.loaded;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkConnectivity();
    _loadCachedConfig();
    _initializeAd();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cleanup();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        _onWidgetHidden();
        break;
      case AppLifecycleState.resumed:
        _onWidgetVisible();
        _checkConnectivity();
        // Retry ad loading if it failed due to manager state
        if (_loadingState == BannerAdLoadingState.failed || 
            _loadingState == BannerAdLoadingState.timeout) {
          debugPrint('🔄 App resumed, retrying failed ad for ${widget.placement}');
          _retryAttempts = 0; // Reset retry count
          Future.delayed(const Duration(milliseconds: 1000), () {
            if (mounted) {
              _initializeAd();
            }
          });
        }
        break;
      case AppLifecycleState.inactive:
        // Don't change state for inactive - it's temporary
        break;
    }
  }

  /// Initialize ad loading process
  void _initializeAd() {
    if (_isOffline && !widget.config.enableOfflineMode) {
      _setLoadingState(BannerAdLoadingState.offline);
      return;
    }

    // Check if AdManager is ready with more detailed logging
    if (!_adManager.isInitialized) {
      debugPrint('⚠️ AdManager not initialized, waiting for ${widget.placement}');
      _scheduleRetry();
      return;
    }
    
    if (_adManager.isPaused) {
      debugPrint('⚠️ AdManager is paused, waiting for resume for ${widget.placement}');
      _scheduleRetry();
      return;
    }
    
    if (_adManager.isInBackground) {
      debugPrint('⚠️ AdManager is in background, waiting for foreground for ${widget.placement}');
      _scheduleRetry();
      return;
    }

    _loadAd();
  }

  /// Load the banner ad with timeout and retry logic
  void _loadAd() {
    if (_retryAttempts >= widget.config.maxRetryAttempts) {
      debugPrint('❌ Max retry attempts reached for ${widget.placement}');
      _setLoadingState(BannerAdLoadingState.failed, 'Max retry attempts reached');
      return;
    }

    _setLoadingState(BannerAdLoadingState.loading);
    _retryAttempts++;

    // Set up timeout
    _loadTimeout?.cancel();
    _loadTimeout = Timer(widget.config.loadTimeout, () {
      if (_loadingState == BannerAdLoadingState.loading) {
        debugPrint('⏰ Banner ad load timeout for ${widget.placement}');
        _setLoadingState(BannerAdLoadingState.timeout, 'Load timeout');
        _scheduleRetry();
      }
    });

    // Listen for ad events
    _adEventSubscription?.cancel();
    _adEventSubscription = _adManager.adEventStream.listen((event) {
      if (event.placement == widget.placement && event.adType == AdType.banner) {
        _handleAdEvent(event);
      }
    });

    // Request ad from AdManager
    _adManager.showBannerAd(widget.placement);
  }

  /// Handle ad events from AdManager
  void _handleAdEvent(AdEvent event) {
    if (!mounted) return;

    switch (event.type) {
      case AdEventType.loaded:
        _loadTimeout?.cancel();
        _bannerAd = _adManager.getBannerAd(widget.placement);
        if (_bannerAd != null) {
          _setLoadingState(BannerAdLoadingState.loaded);
          _retryAttempts = 0; // Reset retry count on success
          _cacheAdConfig();
          
          // Start viewability tracking if enabled
          if (widget.config.enableViewabilityTracking) {
            _startViewabilityTracking();
          }
        }
        break;
        
      case AdEventType.failedToLoad:
        _loadTimeout?.cancel();
        _bannerAd = null;
        _setLoadingState(BannerAdLoadingState.failed, event.error ?? 'Unknown error');
        _scheduleRetry();
        break;
        
      case AdEventType.clicked:
        _trackAdClick();
        break;
        
      default:
        break;
    }
  }

  /// Set loading state and update UI
  void _setLoadingState(BannerAdLoadingState state, [String? error]) {
    if (!mounted) return;
    
    setState(() {
      _loadingState = state;
    });
  }

  /// Schedule a retry attempt
  void _scheduleRetry() {
    if (_retryAttempts >= widget.config.maxRetryAttempts) {
      debugPrint('❌ Max retry attempts reached for ${widget.placement}');
      _setLoadingState(BannerAdLoadingState.failed, 'Max retry attempts reached');
      return;
    }

    _retryTimer?.cancel();
    
    // Use exponential backoff for retries
    final retryDelay = Duration(
      milliseconds: widget.config.retryDelay.inMilliseconds * (1 << _retryAttempts)
    );
    
    _retryTimer = Timer(retryDelay, () {
      if (mounted && _loadingState != BannerAdLoadingState.loaded) {
        debugPrint('🔄 Retrying banner ad load for ${widget.placement} (attempt ${_retryAttempts + 1})');
        
        // If we've been stuck for too long, try force resuming the ad manager
        if (_retryAttempts >= 2 && _adManager.isPaused) {
          debugPrint('🔧 Attempting to force resume stuck AdManager for ${widget.placement}');
          _adManager.forceResumeAds();
          
          // Wait a bit for the force resume to take effect
          Future.delayed(const Duration(milliseconds: 200), () {
            if (mounted) {
              _initializeAd();
            }
          });
        } else {
          _initializeAd(); // Use _initializeAd instead of _loadAd to check manager state
        }
      }
    });
  }

  /// Check network connectivity
  Future<void> _checkConnectivity() async {
    try {
      final result = await InternetAddress.lookup('google.com');
      final wasOffline = _isOffline;
      _isOffline = result.isEmpty;
      
      if (wasOffline && !_isOffline && _loadingState == BannerAdLoadingState.offline) {
        // Came back online, retry loading
        debugPrint('📶 Network restored, retrying ad load for ${widget.placement}');
        _retryAttempts = 0;
        _initializeAd();
      }
    } catch (e) {
      final wasOffline = _isOffline;
      _isOffline = true;
      
      if (!wasOffline && widget.config.enableOfflineMode) {
        debugPrint('📵 Network unavailable for ${widget.placement}');
        _setLoadingState(BannerAdLoadingState.offline);
      }
    }
  }

  /// Load cached ad configuration
  Future<void> _loadCachedConfig() async {
    if (!widget.config.enableOfflineMode) return;
    
    try {
      final prefs = await SharedPreferences.getInstance();
      // Load cached config if needed for offline mode
      prefs.getString('banner_ad_config_${widget.placement.name}');
    } catch (e) {
      debugPrint('⚠️ Failed to load cached ad config: $e');
    }
  }

  /// Cache successful ad configuration
  Future<void> _cacheAdConfig() async {
    if (!widget.config.enableOfflineMode) return;
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final config = {
        'placement': widget.placement.name,
        'adSize': '${widget.adSize.width}x${widget.adSize.height}',
        'timestamp': DateTime.now().toIso8601String(),
      };
      await prefs.setString('banner_ad_config_${widget.placement.name}', config.toString());
    } catch (e) {
      debugPrint('⚠️ Failed to cache ad config: $e');
    }
  }

  /// Start viewability tracking
  void _startViewabilityTracking() {
    if (!widget.config.enableViewabilityTracking) return;
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkViewability();
    });
  }

  /// Check if the ad is currently viewable
  void _checkViewability() {
    if (!mounted || _bannerAd == null) return;

    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final position = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;
    final screenSize = MediaQuery.of(context).size;

    // Check if at least 50% of the ad is visible
    final visibleArea = _calculateVisibleArea(position, size, screenSize);
    final totalArea = size.width * size.height;
    final visibilityRatio = totalArea > 0 ? visibleArea / totalArea : 0;

    final isCurrentlyVisible = visibilityRatio >= 0.5;

    if (isCurrentlyVisible && !_isVisible) {
      _onWidgetVisible();
    } else if (!isCurrentlyVisible && _isVisible) {
      _onWidgetHidden();
    }
  }

  /// Calculate visible area of the widget
  double _calculateVisibleArea(Offset position, Size size, Size screenSize) {
    final left = position.dx.clamp(0.0, screenSize.width);
    final top = position.dy.clamp(0.0, screenSize.height);
    final right = (position.dx + size.width).clamp(0.0, screenSize.width);
    final bottom = (position.dy + size.height).clamp(0.0, screenSize.height);

    final visibleWidth = (right - left).clamp(0.0, size.width);
    final visibleHeight = (bottom - top).clamp(0.0, size.height);

    return visibleWidth * visibleHeight;
  }

  /// Handle widget becoming visible
  void _onWidgetVisible() {
    if (_isVisible) return;
    
    _isVisible = true;
    _viewStartTime = DateTime.now();
    
    debugPrint('👁️ Banner ad became visible for ${widget.placement}');
  }

  /// Handle widget becoming hidden
  void _onWidgetHidden() {
    if (!_isVisible || _viewStartTime == null) return;
    
    _isVisible = false;
    final viewDuration = DateTime.now().difference(_viewStartTime!);
    
    // Track viewability if threshold is met
    if (viewDuration >= widget.config.viewabilityThreshold) {
      _trackViewability(viewDuration);
    }
    
    _viewStartTime = null;
    debugPrint('👁️ Banner ad hidden for ${widget.placement}, viewed for ${viewDuration.inSeconds}s');
  }

  /// Track ad viewability
  void _trackViewability(Duration viewDuration) {
    debugPrint('📊 Banner ad viewability tracked: ${viewDuration.inSeconds}s for ${widget.placement}');
    // Here you could send analytics data to your tracking service
  }

  /// Track ad click
  void _trackAdClick() {
    debugPrint('👆 Banner ad clicked for ${widget.placement}');
    // Here you could send analytics data to your tracking service
  }

  /// Clean up resources
  void _cleanup() {
    _loadTimeout?.cancel();
    _retryTimer?.cancel();
    _adEventSubscription?.cancel();
    
    if (_isVisible) {
      _onWidgetHidden();
    }
  }

  /// Build loading widget
  Widget _buildLoadingWidget() {
    if (widget.loadingWidget != null) {
      return widget.loadingWidget!;
    }

    if (!widget.showLoadingIndicator) {
      return const SizedBox.shrink();
    }

    return Container(
      width: widget.adSize.width.toDouble(),
      height: widget.adSize.height.toDouble(),
      decoration: BoxDecoration(
        color: widget.backgroundColor ?? Colors.grey[100],
        borderRadius: widget.borderRadius,
      ),
      child: const Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.grey),
          ),
        ),
      ),
    );
  }

  /// Build error widget
  Widget _buildErrorWidget() {
    if (widget.errorWidget != null) {
      return widget.errorWidget!;
    }

    // Return empty widget for graceful failure
    return const SizedBox.shrink();
  }

  /// Build offline widget
  Widget _buildOfflineWidget() {
    if (widget.offlineWidget != null) {
      return widget.offlineWidget!;
    }

    // Return empty widget when offline
    return const SizedBox.shrink();
  }

  /// Build the ad widget
  Widget _buildAdWidget() {
    if (_bannerAd == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        borderRadius: widget.borderRadius,
      ),
      child: ClipRRect(
        borderRadius: widget.borderRadius ?? BorderRadius.zero,
        child: _buildAdContent(),
      ),
    );
  }

  /// Build the actual ad content - separated for testability
  Widget _buildAdContent() {
    // In test mode, show a placeholder
    if (widget.testMode) {
      return Container(
        color: Colors.grey[200],
        child: const Center(
          child: Text(
            'Test Ad',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    // In production, use the real AdWidget
    try {
      return AdWidget(ad: _bannerAd!);
    } catch (e) {
      // Fallback for when ad is not properly loaded
      debugPrint('⚠️ AdWidget error: $e');
      return Container(
        color: Colors.grey[200],
        child: const Center(
          child: Text(
            'Ad',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin

    Widget child;

    switch (_loadingState) {
      case BannerAdLoadingState.initial:
      case BannerAdLoadingState.loading:
        child = _buildLoadingWidget();
        break;
      case BannerAdLoadingState.loaded:
        child = _buildAdWidget();
        break;
      case BannerAdLoadingState.failed:
      case BannerAdLoadingState.timeout:
        child = _buildErrorWidget();
        break;
      case BannerAdLoadingState.offline:
        child = _buildOfflineWidget();
        break;
    }

    return Container(
      margin: widget.margin,
      child: child,
    );
  }
}
