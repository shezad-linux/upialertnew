import 'package:flutter/foundation.dart';

/// Centralized logging service for the app
class LoggerService {
  static final LoggerService _instance = LoggerService._internal();
  factory LoggerService() => _instance;
  LoggerService._internal();
  
  // Log levels
  static const String _debug = '🔍 DEBUG';
  static const String _info = 'ℹ️ INFO';
  static const String _warning = '⚠️ WARNING';
  static const String _error = '❌ ERROR';
  static const String _success = '✅ SUCCESS';
  
  /// Log debug message
  static void debug(String message, {String? tag}) {
    if (kDebugMode) {
      _log(_debug, message, tag);
    }
  }
  
  /// Log info message
  static void info(String message, {String? tag}) {
    _log(_info, message, tag);
  }
  
  /// Log warning message
  static void warning(String message, {String? tag}) {
    _log(_warning, message, tag);
  }
  
  /// Log error message
  static void error(String message, {String? tag, Object? error, StackTrace? stackTrace}) {
    _log(_error, message, tag);
    if (error != null) {
      debugPrint('  Error: $error');
    }
    if (stackTrace != null && kDebugMode) {
      debugPrint('  StackTrace: $stackTrace');
    }
  }
  
  /// Log success message
  static void success(String message, {String? tag}) {
    _log(_success, message, tag);
  }
  
  /// Internal log method
  static void _log(String level, String message, String? tag) {
    final timestamp = DateTime.now().toIso8601String().substring(11, 19);
    final tagStr = tag != null ? '[$tag]' : '';
    debugPrint('$timestamp $level $tagStr $message');
  }
  
  // Specific domain loggers
  
  /// Log notification-related messages
  static void notification(String message, {bool isError = false}) {
    if (isError) {
      error(message, tag: 'Notification');
    } else {
      info(message, tag: 'Notification');
    }
  }
  
  /// Log service-related messages
  static void service(String message, {bool isError = false}) {
    if (isError) {
      error(message, tag: 'Service');
    } else {
      info(message, tag: 'Service');
    }
  }
  
  /// Log database-related messages
  static void database(String message, {bool isError = false}) {
    if (isError) {
      error(message, tag: 'Database');
    } else {
      info(message, tag: 'Database');
    }
  }
  
  /// Log TTS-related messages
  static void tts(String message, {bool isError = false}) {
    if (isError) {
      error(message, tag: 'TTS');
    } else {
      info(message, tag: 'TTS');
    }
  }
  
  /// Log permission-related messages
  static void permission(String message, {bool isError = false}) {
    if (isError) {
      error(message, tag: 'Permission');
    } else {
      info(message, tag: 'Permission');
    }
  }
  
  /// Log payment-related messages
  static void payment(String message, {bool isError = false}) {
    if (isError) {
      error(message, tag: 'Payment');
    } else {
      success(message, tag: 'Payment');
    }
  }
}
