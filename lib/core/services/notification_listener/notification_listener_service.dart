import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:notification_listener_service/notification_listener_service.dart' as notification_listener_service;
import 'package:notification_listener_service/notification_event.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'notification_handler.dart';
import 'payment_announcer.dart';
import 'transaction_saver.dart';
import 'service_config.dart';
import '../../../features/transactions/data/models/transaction_model.dart';
import '../../../features/settings/data/models/settings_model.dart';

/// Entry point for the background service
@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(NotificationTaskHandler());
}

/// Task handler for the foreground service
class NotificationTaskHandler extends TaskHandler {
  StreamSubscription<ServiceNotificationEvent>? _notificationSubscription;
  
  NotificationHandler? _notificationHandler;
  PaymentAnnouncer? _paymentAnnouncer;
  TransactionSaver? _transactionSaver;
  
  Box<dynamic>? _transactionsBox;
  Box<dynamic>? _settingsBox;
  
  // Crash prevention: Async operation serialization
  bool _isProcessingNotification = false;
  final List<ServiceNotificationEvent> _pendingNotifications = [];
  
  @override
  void onStart(DateTime timestamp, SendPort? sendPort) async {
    try {
      ServiceConfig.log('🚀 UPI Alert Notification Service Started');
      
      // Initialize Hive with proper error handling
      final hiveInitialized = await _initializeHive();
      if (!hiveInitialized) {
        ServiceConfig.logError('CRITICAL: Failed to initialize Hive - service cannot start');
        return;
      }
      
      // Validate boxes are properly initialized
      if (_settingsBox == null || _transactionsBox == null) {
        ServiceConfig.logError('CRITICAL: Hive boxes are null after initialization');
        return;
      }
      
      // Initialize handlers with null safety
      try {
        _notificationHandler = NotificationHandler();
        _paymentAnnouncer = PaymentAnnouncer(_settingsBox!);
        _transactionSaver = TransactionSaver(_transactionsBox!);
        
        // Initialize TTS with error handling
        await _paymentAnnouncer?.initialize();
        
        ServiceConfig.log('✅ All handlers initialized successfully');
      } catch (e) {
        ServiceConfig.logError('CRITICAL: Handler initialization failed', error: e);
        return;
      }
      
      // Start listening to notifications
      await _startListening();
      
    } catch (e) {
      ServiceConfig.logError('CRITICAL: Service startup failed', error: e);
    }
  }
  
  /// Initialize Hive for background isolate
  Future<bool> _initializeHive() async {
    try {
      if (Platform.isAndroid) {
        final appDocumentDir = await getApplicationDocumentsDirectory();
        Hive.init(appDocumentDir.path);
      } else {
        await Hive.initFlutter();
      }
      
      // CRITICAL: Register adapters in background isolate
      // Import the models at the top of this file
      if (!Hive.isAdapterRegistered(0)) {
        // Register TransactionModel adapter
        Hive.registerAdapter(TransactionModelAdapter());
      }
      if (!Hive.isAdapterRegistered(1)) {
        // Register SettingsModel adapter  
        Hive.registerAdapter(SettingsModelAdapter());
      }
      
      ServiceConfig.log('✅ Hive adapters registered in background');
      
      // Open boxes with error handling
      try {
        _transactionsBox = await Hive.openBox('transactions');
        _settingsBox = await Hive.openBox('settings');
        
        // Validate boxes are actually opened
        if (_transactionsBox == null || _settingsBox == null) {
          ServiceConfig.logError('CRITICAL: Boxes are null after opening');
          return false;
        }
        
        ServiceConfig.log('✅ Hive initialized in background');
        return true;
        
      } catch (e) {
        ServiceConfig.logError('CRITICAL: Failed to open Hive boxes', error: e);
        return false;
      }
      
    } catch (e) {
      ServiceConfig.logError('CRITICAL: Hive initialization failed', error: e);
      return false;
    }
  }
  
  // Reconnection tracking
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 5;
  static const Duration _baseReconnectDelay = Duration(seconds: 2);
  
  /// Start listening to notifications with robust reconnection
  Future<void> _startListening() async {
    try {
      ServiceConfig.log('🎧 Starting notification listener...');
      
      _notificationSubscription = notification_listener_service.NotificationListenerService.notificationsStream.listen(
        (event) {
          // Reset reconnect attempts on successful event
          _reconnectAttempts = 0;
          _handleNotification(event);
        },
        onError: (error) {
          ServiceConfig.log('❌ Notification stream error: $error');
          _attemptReconnect();
        },
        onDone: () {
          ServiceConfig.log('⚠️ Notification stream closed unexpectedly');
          _attemptReconnect();
        },
        cancelOnError: false,
      );
      
      ServiceConfig.log('✅ Notification listener active');
    } catch (e) {
      ServiceConfig.log('❌ Could not start notification listener: $e');
      _attemptReconnect();
    }
  }
  
  /// Attempt to reconnect with exponential backoff
  Future<void> _attemptReconnect() async {
    if (_reconnectAttempts >= _maxReconnectAttempts) {
      ServiceConfig.logError('CRITICAL: Max reconnect attempts reached ($_maxReconnectAttempts)');
      return;
    }
    
    _reconnectAttempts++;
    final delay = _baseReconnectDelay * (1 << (_reconnectAttempts - 1)); // Exponential backoff
    
    ServiceConfig.log('🔄 Reconnecting in ${delay.inSeconds}s (attempt $_reconnectAttempts/$_maxReconnectAttempts)');
    
    await Future.delayed(delay);
    
    // Cancel existing subscription before reconnecting
    await _notificationSubscription?.cancel();
    _notificationSubscription = null;
    
    await _startListening();
  }
  
  /// Handle incoming notification with crash prevention
  Future<void> _handleNotification(ServiceNotificationEvent event) async {
    try {
      // CRASH FIX 1: Prevent concurrent processing (DartMessenger$Reply.reply IllegalStateException)
      if (_isProcessingNotification) {
        ServiceConfig.log('⏳ Already processing notification, queuing...');
        _pendingNotifications.add(event);
        return;
      }
      
      _isProcessingNotification = true;
      
      await _processNotificationSafely(event);
      
      // Process any pending notifications
      while (_pendingNotifications.isNotEmpty) {
        final pendingEvent = _pendingNotifications.removeAt(0);
        await _processNotificationSafely(pendingEvent);
      }
      
    } catch (e) {
      ServiceConfig.logError('CRITICAL: Notification handling failed', error: e);
    } finally {
      _isProcessingNotification = false;
    }
  }
  
  /// Process notification with comprehensive null safety
  Future<void> _processNotificationSafely(ServiceNotificationEvent event) async {
    try {
      // Validate event properties with null safety
      final packageName = event.packageName;
      final title = event.title ?? '';
      
      if (packageName == null || packageName.isEmpty) {
        ServiceConfig.log('⚠️ Notification has null/empty package name');
        return;
      }
      
      ServiceConfig.log('📬 Processing notification: $packageName - $title');
      
      // CRASH FIX 3: Validate service state before processing
      if (_settingsBox == null || _transactionsBox == null || _notificationHandler == null) {
        ServiceConfig.logError('CRITICAL: Service not properly initialized - skipping notification');
        return;
      }
      
      // Check if service is enabled before processing
      final isServiceEnabled = _settingsBox!.get('service_status', defaultValue: true) ?? true;
      if (!isServiceEnabled) {
        ServiceConfig.log('🔇 Service disabled - SKIPPING notification processing');
        return;
      }
      
      // Process notification with null safety
      final paymentInfo = _notificationHandler!.processNotification(event);
      
      if (paymentInfo == null) {
        return; // Not a valid payment notification
      }
      
      // Validate payment info before proceeding
      if (paymentInfo.amount == null || paymentInfo.appName == null) {
        ServiceConfig.log('⚠️ Invalid payment info - missing required fields');
        return;
      }
      
      // Save to database (with deduplication) - null safety
      if (_transactionSaver != null) {
        final saved = await _transactionSaver!.saveTransaction(paymentInfo);
        if (saved != true) {
          return; // Duplicate or save failed
        }
      }
      
      // Announce payment - null safety
      if (_paymentAnnouncer != null) {
        await _paymentAnnouncer!.announcePayment(
          amount: paymentInfo.amount!,
          appName: paymentInfo.appName!,
          senderName: paymentInfo.senderName,
        );
      }
      
      // Update service notification with timeout protection
      await _updateServiceNotificationSafely(
        amount: paymentInfo.amount!,
        appName: paymentInfo.appName!,
        senderName: paymentInfo.senderName,
      );
      
    } catch (e) {
      ServiceConfig.logError('Error in notification processing', error: e);
    }
  }
  
  /// Update the foreground service notification with crash prevention
  Future<void> _updateServiceNotificationSafely({
    required double amount,
    required String appName,
    String? senderName,
  }) async {
    try {
      final sender = senderName ?? 'Unknown';
      
      // Add timeout to prevent hanging
      await Future.any([
        FlutterForegroundTask.updateService(
          notificationTitle: 'Payment Received',
          notificationText: '₹$amount from $sender ($appName)',
        ),
        Future.delayed(const Duration(seconds: 5), () => throw TimeoutException('Update notification timeout')),
      ]);
      
      // Reset notification after delay with timeout protection
      Future.delayed(
        Duration(seconds: ServiceConfig.paymentNotificationDurationSeconds),
        () async {
          try {
            await Future.any([
              FlutterForegroundTask.updateService(
                notificationTitle: ServiceConfig.serviceNotificationTitle,
                notificationText: ServiceConfig.serviceNotificationText,
              ),
              Future.delayed(const Duration(seconds: 5), () => throw TimeoutException('Reset notification timeout')),
            ]);
          } catch (e) {
            ServiceConfig.logError('Error resetting notification', error: e);
          }
        },
      );
      
    } catch (e) {
      ServiceConfig.logError('Error updating notification', error: e);
    }
  }
  
  @override
  void onRepeatEvent(DateTime timestamp, SendPort? sendPort) async {
    // Keep service alive
    // This is called every 30 seconds (configured in init)
  }
  
  @override
  void onDestroy(DateTime timestamp, SendPort? sendPort) async {
    ServiceConfig.log('🛑 UPI Alert Notification Service Stopped');
    
    // Cleanup
    await _notificationSubscription?.cancel();
    await _paymentAnnouncer?.dispose();
    await _transactionsBox?.close();
    await _settingsBox?.close();
  }
  
  @override
  void onNotificationPressed() {
    // Launch app when notification is tapped
    FlutterForegroundTask.launchApp();
  }
}

/// Background service manager
class NotificationListenerService {
  /// Initialize the service
  static Future<void> init() async {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: ServiceConfig.serviceChannelId,
        channelName: ServiceConfig.serviceChannelName,
        channelDescription: ServiceConfig.serviceChannelDescription,
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
        showWhen: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: true,
        playSound: false,
      ),
      foregroundTaskOptions: const ForegroundTaskOptions(
        interval: ServiceConfig.updateIntervalMs,
        isOnceEvent: true,
        autoRunOnBoot: true,
        allowWakeLock: false,
        allowWifiLock: false,
      ),
    );
    
    ServiceConfig.log('✅ Service initialized');
  }
  
  /// Start the service
  static Future<bool> startService() async {
    try {
      // Check if already running
      if (await FlutterForegroundTask.isRunningService) {
        ServiceConfig.log('✅ Service already running');
        return true;
      }
      
      // Check notification permission (safe, doesn't trigger popups)
      final hasPermission = await notification_listener_service.NotificationListenerService.isPermissionGranted();
      if (!hasPermission) {
        ServiceConfig.log('⚠️ Notification permission not granted');
        // Don't return false, let UI handle permission request
      }
      
      // DON'T request battery optimization here - it triggers popups on OEM ROMs
      // Battery optimization should be requested from the permissions screen
      // where user explicitly taps to enable it
      
      // Start the service
      await FlutterForegroundTask.startService(
        notificationTitle: ServiceConfig.serviceNotificationTitle,
        notificationText: ServiceConfig.serviceNotificationText,
        callback: startCallback,
      );
      
      ServiceConfig.log('✅ Service started');
      return true;
      
    } catch (e) {
      ServiceConfig.log('❌ Failed to start service: $e');
      return false;
    }
  }
  
  /// Stop the service
  static Future<bool> stopService() async {
    try {
      if (!await FlutterForegroundTask.isRunningService) {
        return true;
      }
      
      await FlutterForegroundTask.stopService();
      ServiceConfig.log('🛑 Service stopped');
      return true;
      
    } catch (e) {
      ServiceConfig.log('❌ Failed to stop service: $e');
      return false;
    }
  }
  
  /// Check if service is running
  static Future<bool> isRunning() async {
    return await FlutterForegroundTask.isRunningService;
  }
  
  /// Check if notification permission is granted
  static Future<bool> hasNotificationPermission() async {
    return await notification_listener_service.NotificationListenerService.isPermissionGranted();
  }
  
  /// Request notification permission
  static Future<void> requestNotificationPermission() async {
    await notification_listener_service.NotificationListenerService.requestPermission();
  }
}
