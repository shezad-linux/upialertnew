import 'package:flutter/foundation.dart';
import 'privacy_manager.dart';
import 'injection.dart' as di;

/// Service to ensure payment data isolation and prevent sharing with ad networks
class DataIsolationService {
  static final DataIsolationService _instance = DataIsolationService._internal();
  factory DataIsolationService() => _instance;
  DataIsolationService._internal();

  PrivacyManager? _privacyManager;
  bool _isInitialized = false;

  /// Blocked data types that should never be shared
  static const Set<String> _blockedDataTypes = {
    'payment_data',
    'transaction_history',
    'transaction_amount',
    'transaction_sender',
    'transaction_receiver',
    'bank_details',
    'upi_id',
    'account_number',
    'personal_financial_info',
    'sms_content',
    'notification_content',
  };

  /// Allowed data types for ad optimization (non-sensitive)
  static const Set<String> _allowedDataTypes = {
    'app_usage_time',
    'ad_interaction',
    'screen_navigation',
    'feature_usage',
    'app_version',
    'device_type',
    'os_version',
    'app_category',
    'user_segment',
    // Essential AdMob parameters
    'npa',           // Non-personalized ads
    'tfcd',          // Tag for child-directed treatment
    'tfua',          // Tag for users under age of consent
    'rdp',           // Restricted data processing
    'max_ad_content_rating', // Content rating
    'tag_for_child_directed_treatment',
    'tag_for_under_age_of_consent',
    'restricted_data_processing',
  };

  /// Initialize the data isolation service
  Future<void> initialize() async {
    if (_isInitialized) {
      debugPrint('ℹ️ DataIsolationService already initialized');
      return;
    }

    try {
      // Get privacy manager if available
      try {
        _privacyManager = di.sl<PrivacyManager>();
      } catch (e) {
        debugPrint('⚠️ PrivacyManager not available in DataIsolationService: $e');
        // Continue without privacy manager - use strict defaults
      }
      
      _isInitialized = true;
      debugPrint('✅ DataIsolationService initialized successfully');
    } catch (e) {
      debugPrint('❌ Failed to initialize DataIsolationService: $e');
      rethrow;
    }
  }

  /// Check if data type can be shared with ad networks
  bool canShareDataType(String dataType) {
    // Always block sensitive payment data
    if (_blockedDataTypes.contains(dataType.toLowerCase())) {
      debugPrint('🚫 Data sharing blocked: $dataType (sensitive payment data)');
      return false;
    }

    // Check if data type contains payment-related keywords
    final lowerDataType = dataType.toLowerCase();
    if (_containsPaymentKeywords(lowerDataType)) {
      debugPrint('🚫 Data sharing blocked: $dataType (contains payment keywords)');
      return false;
    }

    // Always allow essential AdMob parameters (override privacy restrictions for these)
    const essentialAdParams = {
      'npa',           // Non-personalized ads
      'tfcd',          // Tag for child-directed treatment
      'tfua',          // Tag for users under age of consent
      'rdp',           // Restricted data processing
      'app_category',  // General app category (not sensitive)
      'max_ad_content_rating',
      'tag_for_child_directed_treatment',
      'tag_for_under_age_of_consent',
      'restricted_data_processing',
    };
    
    if (essentialAdParams.contains(lowerDataType)) {
      return true;
    }

    // Check privacy manager restrictions for non-essential data
    if (_privacyManager != null && !_privacyManager!.canShareDataType(dataType)) {
      debugPrint('🚫 Data sharing blocked: $dataType (privacy restrictions)');
      return false;
    }

    // Only allow explicitly approved data types
    if (!_allowedDataTypes.contains(dataType.toLowerCase())) {
      debugPrint('🚫 Data sharing blocked: $dataType (not in allowed list)');
      return false;
    }

    return true;
  }

  /// Sanitize data before sharing (remove sensitive information)
  Map<String, dynamic> sanitizeDataForSharing(Map<String, dynamic> data) {
    final sanitizedData = <String, dynamic>{};

    for (final entry in data.entries) {
      final key = entry.key;
      final value = entry.value;

      // Skip sensitive keys
      if (!canShareDataType(key)) {
        continue;
      }

      // Sanitize string values
      if (value is String) {
        sanitizedData[key] = _sanitizeStringValue(value);
      } else if (value is Map<String, dynamic>) {
        // Recursively sanitize nested objects
        sanitizedData[key] = sanitizeDataForSharing(value);
      } else if (value is List) {
        // Sanitize lists
        sanitizedData[key] = _sanitizeListValue(value);
      } else {
        // Keep non-sensitive primitive values
        sanitizedData[key] = value;
      }
    }

    return sanitizedData;
  }

  /// Create isolated ad request parameters (no payment data)
  Map<String, dynamic> createIsolatedAdRequestParams() {
    final params = <String, dynamic>{};

    // Only include non-sensitive app usage data
    params['app_category'] = 'finance'; // General category only
    params['user_segment'] = 'mobile_user'; // Generic segment
    
    // Add privacy-compliant parameters from privacy manager
    if (_privacyManager != null) {
      final privacyParams = _privacyManager!.getAdRequestParameters();
      params.addAll(privacyParams);
    }

    return params;
  }

  /// Validate that no payment data is included in ad requests
  bool validateAdRequestSafety(Map<String, dynamic> adRequestData) {
    for (final key in adRequestData.keys) {
      if (!canShareDataType(key)) {
        debugPrint('❌ Ad request validation failed: contains sensitive data ($key)');
        return false;
      }
    }

    // Check for payment-related values
    final jsonString = adRequestData.toString().toLowerCase();
    if (_containsPaymentKeywords(jsonString)) {
      debugPrint('❌ Ad request validation failed: contains payment-related content');
      return false;
    }

    return true;
  }

  /// Log data sharing attempt for audit
  void logDataSharingAttempt(String dataType, bool allowed, String destination) {
    final logEntry = {
      'timestamp': DateTime.now().toIso8601String(),
      'dataType': dataType,
      'allowed': allowed,
      'destination': destination,
      'reason': allowed ? 'approved_data_type' : 'blocked_sensitive_data',
    };

    debugPrint('📋 Data sharing log: $logEntry');
    
    // In production, you might want to store these logs for compliance auditing
  }

  /// Check if string contains payment-related keywords
  bool _containsPaymentKeywords(String text) {
    const paymentKeywords = [
      'payment', 'transaction', 'amount', 'rupee', 'rs', '₹',
      'upi', 'bank', 'account', 'balance', 'transfer',
      'paytm', 'gpay', 'phonepe', 'bhim', 'amazon pay',
      'debit', 'credit', 'wallet', 'money', 'cash',
      'sender', 'receiver', 'beneficiary', 'payer',
      'sms', 'notification', 'alert', 'message',
    ];

    for (final keyword in paymentKeywords) {
      if (text.contains(keyword)) {
        return true;
      }
    }

    return false;
  }

  /// Sanitize string value by removing sensitive information
  String _sanitizeStringValue(String value) {
    String sanitized = value;

    // Remove potential phone numbers
    sanitized = sanitized.replaceAll(RegExp(r'\b\d{10}\b'), '[PHONE]');
    
    // Remove potential amounts
    sanitized = sanitized.replaceAll(RegExp(r'₹\s*\d+'), '[AMOUNT]');
    sanitized = sanitized.replaceAll(RegExp(r'Rs\.?\s*\d+'), '[AMOUNT]');
    
    // Remove potential UPI IDs
    sanitized = sanitized.replaceAll(RegExp(r'\b\w+@\w+\b'), '[UPI_ID]');
    
    // Remove potential account numbers
    sanitized = sanitized.replaceAll(RegExp(r'\b\d{9,18}\b'), '[ACCOUNT]');

    return sanitized;
  }

  /// Sanitize list values
  List<dynamic> _sanitizeListValue(List<dynamic> list) {
    final sanitizedList = <dynamic>[];

    for (final item in list) {
      if (item is String) {
        sanitizedList.add(_sanitizeStringValue(item));
      } else if (item is Map<String, dynamic>) {
        sanitizedList.add(sanitizeDataForSharing(item));
      } else {
        sanitizedList.add(item);
      }
    }

    return sanitizedList;
  }

  /// Get list of blocked data types
  Set<String> getBlockedDataTypes() {
    return Set.unmodifiable(_blockedDataTypes);
  }

  /// Get list of allowed data types
  Set<String> getAllowedDataTypes() {
    return Set.unmodifiable(_allowedDataTypes);
  }

  /// Check if service is initialized
  bool get isInitialized => _isInitialized;

  /// Dispose resources
  void dispose() {
    debugPrint('🗑️ DataIsolationService disposed');
  }
}