import '../logger_service.dart';

/// Configuration for the notification listener service
class ServiceConfig {
  // Service notification
  static const String serviceChannelId = 'upialert_service';
  static const String serviceChannelName = 'UPI Alert Service';
  static const String serviceChannelDescription = 'Listens for UPI payment notifications and announces them';
  
  static const String serviceNotificationTitle = 'UPI Alert Active';
  static const String serviceNotificationText = 'Monitoring payment notifications';
  
  // Update interval (not used in once-event mode)
  static const int updateIntervalMs = 5000;
  
  // Deduplication window (15 seconds)
  static const int deduplicationWindowSeconds = 15;
  
  // Payment notification display duration
  static const int paymentNotificationDurationSeconds = 5;
  
  // Retry configuration
  static const int maxRetries = 3;
  static const int retryDelayMs = 1000;
  
  // Logging
  static const bool enableDebugLogs = true;
  
  /// Log a service message
  static void log(String message) {
    if (enableDebugLogs) {
      LoggerService.service(message);
    }
  }
  
  /// Log an error
  static void logError(String message, {Object? error}) {
    LoggerService.service(message, isError: true);
    if (error != null) {
      LoggerService.error('Error details: $error', tag: 'Service');
    }
  }
}
