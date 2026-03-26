import 'package:flutter/widgets.dart';
import 'ad_manager.dart';
import 'performance_manager.dart';
import 'injection.dart' as di;

/// Manages app lifecycle events and coordinates with AdManager
class AppLifecycleManager with WidgetsBindingObserver {
  static final AppLifecycleManager _instance = AppLifecycleManager._internal();
  factory AppLifecycleManager() => _instance;
  AppLifecycleManager._internal();

  late final AdManager _adManager;
  PerformanceManager? _performanceManager;
  bool _isInitialized = false;
  DateTime? _sessionStartTime;

  /// Initialize the lifecycle manager
  void initialize() {
    if (_isInitialized) return;

    _adManager = di.sl<AdManager>();
    
    // Get performance manager if available
    try {
      _performanceManager = di.sl<PerformanceManager>();
    } catch (e) {
      debugPrint('⚠️ PerformanceManager not available in AppLifecycleManager');
    }
    
    WidgetsBinding.instance.addObserver(this);
    _isInitialized = true;
    
    // Track initial session start
    _sessionStartTime = DateTime.now();
    _performanceManager?.trackSessionStart();
    
    debugPrint('✅ AppLifecycleManager initialized');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    
    switch (state) {
      case AppLifecycleState.resumed:
        debugPrint('📱 App resumed - resuming ads');
        _adManager.resumeAds();
        
        // Track new session start
        _sessionStartTime = DateTime.now();
        _performanceManager?.trackSessionStart();
        _adManager.resetSessionLimits();
        break;
        
      case AppLifecycleState.paused:
        debugPrint('📱 App paused - pausing ads');
        _adManager.pauseAds();
        
        // Track session length
        if (_sessionStartTime != null) {
          final sessionLength = DateTime.now().difference(_sessionStartTime!);
          _performanceManager?.trackUserRetention(sessionLength);
        }
        break;
        
      case AppLifecycleState.detached:
        debugPrint('📱 App detached - pausing ads');
        _adManager.pauseAds();
        
        // Track session length
        if (_sessionStartTime != null) {
          final sessionLength = DateTime.now().difference(_sessionStartTime!);
          _performanceManager?.trackUserRetention(sessionLength);
        }
        break;
        
      case AppLifecycleState.inactive:
        // Don't pause ads for inactive state as it's temporary
        break;
        
      case AppLifecycleState.hidden:
        debugPrint('📱 App hidden - pausing ads');
        _adManager.pauseAds();
        break;
    }
  }

  /// Dispose the lifecycle manager
  void dispose() {
    if (_isInitialized) {
      WidgetsBinding.instance.removeObserver(this);
      _isInitialized = false;
      debugPrint('🗑️ AppLifecycleManager disposed');
    }
  }
}