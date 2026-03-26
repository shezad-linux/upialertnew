import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'injection.dart' as di;
import 'local_storage.dart';
import 'notification_listener/notification_listener_service.dart';
import 'service_health_monitor.dart';
import 'admob_service.dart';
import 'ad_manager.dart';
import 'app_lifecycle_manager.dart';
import 'performance_manager.dart';
import 'privacy_manager.dart';
import 'user_preference_manager.dart';
import 'ab_testing_service.dart';
import 'data_isolation_service.dart';
import 'volume_control_service.dart';
import '../../features/payment_listener/data/services/tts_service.dart';
import '../../features/transactions/data/models/transaction_model.dart';
import '../../features/settings/data/models/settings_model.dart';

/// Centralized app initialization service
class AppInitializer {
  static Future<void> initialize() async {
    try {
      await _initializeStorage();
      await _registerAdapters();
      await _initializeDependencies();
      await _initializeServices();
      
      debugPrint('✅ UPI Alert initialization complete');
    } catch (e, stackTrace) {
      debugPrint('❌ FATAL ERROR: $e');
      debugPrint('Stack: $stackTrace');
      rethrow;
    }
  }
  
  static Future<void> _initializeStorage() async {
    await LocalStorageService.init();
    debugPrint('✅ Local storage initialized');
  }
  
  static Future<void> _registerAdapters() async {
    Hive.registerAdapter(TransactionModelAdapter());
    Hive.registerAdapter(SettingsModelAdapter());
    debugPrint('✅ Hive adapters registered');
  }
  
  static Future<void> _initializeDependencies() async {
    await di.init();
    debugPrint('✅ Dependency injection initialized');
  }
  
  static Future<void> _initializeServices() async {
    await _initializeNotificationService();
    await _initializeTtsService();
    await _initializePrivacyManager();
    await _initializePerformanceManager();
    await _initializeUserPreferenceManager();
    await _initializeABTestingService();
    await _initializeDataIsolationService();
    await _initializeVolumeControlService();
    await _initializeAdMob();
    await _initializeAdManager();
    _initializeAppLifecycleManager();
    // DON'T scan SMS history during initialization - causes crashes on OEM ROMs
    // SMS scanning will be triggered after user grants permission
    await _startServicesIfEnabled();
  }
  
  static Future<void> _initializeAdMob() async {
    try {
      await AdMobService().initialize();
      debugPrint('✅ AdMob initialized');
    } catch (e) {
      debugPrint('⚠️ AdMob initialization failed: $e');
    }
  }
  
  static Future<void> _initializeAdManager() async {
    try {
      final adManager = di.sl<AdManager>();
      await adManager.initialize();
      debugPrint('✅ AdManager initialized');
    } catch (e) {
      debugPrint('⚠️ AdManager initialization failed: $e');
    }
  }
  
  static void _initializeAppLifecycleManager() {
    try {
      final lifecycleManager = di.sl<AppLifecycleManager>();
      lifecycleManager.initialize();
      debugPrint('✅ AppLifecycleManager initialized');
    } catch (e) {
      debugPrint('⚠️ AppLifecycleManager initialization failed: $e');
    }
  }
  
  static Future<void> _initializeNotificationService() async {
    try {
      await NotificationListenerService.init();
    } catch (e) {
      debugPrint('⚠️ Notification service init failed: $e');
    }
  }
  
  static Future<void> _initializeTtsService() async {
    try {
      final ttsService = di.sl<TtsService>();
      await ttsService.init();
    } catch (e) {
      debugPrint('⚠️ TTS service failed: $e');
    }
  }
  
  static Future<void> _initializePrivacyManager() async {
    try {
      final privacyManager = di.sl<PrivacyManager>();
      await privacyManager.initialize();
      debugPrint('✅ PrivacyManager initialized');
    } catch (e) {
      debugPrint('⚠️ PrivacyManager initialization failed: $e');
    }
  }
  
  static Future<void> _initializePerformanceManager() async {
    try {
      final performanceManager = di.sl<PerformanceManager>();
      await performanceManager.initialize();
      debugPrint('✅ PerformanceManager initialized');
    } catch (e) {
      debugPrint('⚠️ PerformanceManager initialization failed: $e');
    }
  }
  
  static Future<void> _initializeUserPreferenceManager() async {
    try {
      final userPreferenceManager = di.sl<UserPreferenceManager>();
      await userPreferenceManager.initialize();
      debugPrint('✅ UserPreferenceManager initialized');
    } catch (e) {
      debugPrint('⚠️ UserPreferenceManager initialization failed: $e');
    }
  }
  
  static Future<void> _initializeABTestingService() async {
    try {
      final abTestingService = di.sl<ABTestingService>();
      await abTestingService.initialize();
      debugPrint('✅ ABTestingService initialized');
    } catch (e) {
      debugPrint('⚠️ ABTestingService initialization failed: $e');
    }
  }
  
  static Future<void> _initializeDataIsolationService() async {
    try {
      final dataIsolationService = di.sl<DataIsolationService>();
      await dataIsolationService.initialize();
      debugPrint('✅ DataIsolationService initialized');
    } catch (e) {
      debugPrint('⚠️ DataIsolationService initialization failed: $e');
    }
  }
  
  static Future<void> _initializeVolumeControlService() async {
    try {
      final volumeControlService = di.sl<VolumeControlService>();
      await volumeControlService.initialize();
      debugPrint('✅ VolumeControlService initialized');
    } catch (e) {
      debugPrint('⚠️ VolumeControlService initialization failed: $e');
    }
  }
  

  static Future<void> _startServicesIfEnabled() async {
    try {
      final settingsBox = di.sl<Box<dynamic>>(instanceName: 'settingsBox');
      final isServiceEnabled = settingsBox.get('service_status', defaultValue: true) ?? true;
      
      if (!isServiceEnabled) {
        debugPrint('ℹ️ Services disabled by user');
        return;
      }
      
      await _startNotificationService();
    } catch (e) {
      debugPrint('⚠️ Could not start services: $e');
    }
  }
  
  static Future<void> _startNotificationService() async {
    try {
      final started = await NotificationListenerService.startService();
      if (started) {
        debugPrint('✅ Notification listener service started');
        ServiceHealthMonitor().startMonitoring();
      }
    } catch (e) {
      debugPrint('⚠️ Could not start notification service: $e');
    }
  }
  
}
