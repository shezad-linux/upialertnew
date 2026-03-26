import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// GDPR consent status
enum ConsentStatus {
  unknown,
  granted,
  denied,
  notRequired
}

/// Privacy configuration for different regions
enum PrivacyRegion {
  eu,      // European Union - GDPR
  us,      // United States - CCPA
  global,  // Global - General privacy
}

/// User consent data
class UserConsent {
  final bool personalizedAds;
  final bool analyticsTracking;
  final bool dataSharing;
  final DateTime consentDate;
  final String consentVersion;
  final PrivacyRegion region;
  final ConsentStatus status;

  const UserConsent({
    required this.personalizedAds,
    required this.analyticsTracking,
    required this.dataSharing,
    required this.consentDate,
    required this.consentVersion,
    required this.region,
    required this.status,
  });

  factory UserConsent.defaults(PrivacyRegion region) {
    return UserConsent(
      personalizedAds: false, // Default to non-personalized for privacy
      analyticsTracking: false,
      dataSharing: false,
      consentDate: DateTime.now(),
      consentVersion: '1.0',
      region: region,
      status: ConsentStatus.unknown,
    );
  }

  UserConsent copyWith({
    bool? personalizedAds,
    bool? analyticsTracking,
    bool? dataSharing,
    DateTime? consentDate,
    String? consentVersion,
    PrivacyRegion? region,
    ConsentStatus? status,
  }) {
    return UserConsent(
      personalizedAds: personalizedAds ?? this.personalizedAds,
      analyticsTracking: analyticsTracking ?? this.analyticsTracking,
      dataSharing: dataSharing ?? this.dataSharing,
      consentDate: consentDate ?? this.consentDate,
      consentVersion: consentVersion ?? this.consentVersion,
      region: region ?? this.region,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'personalizedAds': personalizedAds,
      'analyticsTracking': analyticsTracking,
      'dataSharing': dataSharing,
      'consentDate': consentDate.toIso8601String(),
      'consentVersion': consentVersion,
      'region': region.index,
      'status': status.index,
    };
  }

  factory UserConsent.fromJson(Map<String, dynamic> json) {
    return UserConsent(
      personalizedAds: json['personalizedAds'] as bool? ?? false,
      analyticsTracking: json['analyticsTracking'] as bool? ?? false,
      dataSharing: json['dataSharing'] as bool? ?? false,
      consentDate: DateTime.tryParse(json['consentDate'] as String? ?? '') ?? DateTime.now(),
      consentVersion: json['consentVersion'] as String? ?? '1.0',
      region: PrivacyRegion.values[json['region'] as int? ?? 2], // Default to global
      status: ConsentStatus.values[json['status'] as int? ?? 0], // Default to unknown
    );
  }

  /// Check if consent is valid (not expired)
  bool get isValid {
    final now = DateTime.now();
    final expiryDate = consentDate.add(const Duration(days: 365)); // 1 year validity
    return now.isBefore(expiryDate) && status != ConsentStatus.unknown;
  }

  /// Check if personalized ads are allowed
  bool get allowsPersonalizedAds {
    return personalizedAds && status == ConsentStatus.granted;
  }

  /// Check if analytics tracking is allowed
  bool get allowsAnalytics {
    return analyticsTracking && status == ConsentStatus.granted;
  }

  /// Check if data sharing is allowed
  bool get allowsDataSharing {
    return dataSharing && status == ConsentStatus.granted;
  }
}

/// Child safety configuration
class ChildSafetyConfig {
  final bool isChildUser;
  final int? userAge;
  final bool restrictedMode;
  final bool parentalControlsEnabled;
  final List<String> blockedAdCategories;

  const ChildSafetyConfig({
    required this.isChildUser,
    this.userAge,
    required this.restrictedMode,
    required this.parentalControlsEnabled,
    required this.blockedAdCategories,
  });

  factory ChildSafetyConfig.defaults() {
    return const ChildSafetyConfig(
      isChildUser: false,
      userAge: null,
      restrictedMode: false,
      parentalControlsEnabled: false,
      blockedAdCategories: [],
    );
  }

  ChildSafetyConfig copyWith({
    bool? isChildUser,
    int? userAge,
    bool? restrictedMode,
    bool? parentalControlsEnabled,
    List<String>? blockedAdCategories,
  }) {
    return ChildSafetyConfig(
      isChildUser: isChildUser ?? this.isChildUser,
      userAge: userAge ?? this.userAge,
      restrictedMode: restrictedMode ?? this.restrictedMode,
      parentalControlsEnabled: parentalControlsEnabled ?? this.parentalControlsEnabled,
      blockedAdCategories: blockedAdCategories ?? this.blockedAdCategories,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'isChildUser': isChildUser,
      'userAge': userAge,
      'restrictedMode': restrictedMode,
      'parentalControlsEnabled': parentalControlsEnabled,
      'blockedAdCategories': blockedAdCategories,
    };
  }

  factory ChildSafetyConfig.fromJson(Map<String, dynamic> json) {
    return ChildSafetyConfig(
      isChildUser: json['isChildUser'] as bool? ?? false,
      userAge: json['userAge'] as int?,
      restrictedMode: json['restrictedMode'] as bool? ?? false,
      parentalControlsEnabled: json['parentalControlsEnabled'] as bool? ?? false,
      blockedAdCategories: List<String>.from(json['blockedAdCategories'] as List? ?? []),
    );
  }

  /// Check if user is under age limit for data collection
  bool get requiresParentalConsent {
    if (userAge == null) return isChildUser;
    return userAge! < 13; // COPPA age limit
  }

  /// Check if ads should be restricted
  bool get shouldRestrictAds {
    return isChildUser || restrictedMode || requiresParentalConsent;
  }
}

/// Data isolation configuration to prevent payment data sharing
class DataIsolationConfig {
  final bool isolatePaymentData;
  final bool isolatePersonalInfo;
  final bool isolateLocationData;
  final List<String> allowedDataTypes;
  final List<String> blockedDataTypes;

  const DataIsolationConfig({
    required this.isolatePaymentData,
    required this.isolatePersonalInfo,
    required this.isolateLocationData,
    required this.allowedDataTypes,
    required this.blockedDataTypes,
  });

  factory DataIsolationConfig.strict() {
    return const DataIsolationConfig(
      isolatePaymentData: true,
      isolatePersonalInfo: true,
      isolateLocationData: true,
      allowedDataTypes: ['app_usage', 'ad_interactions'],
      blockedDataTypes: ['payment_data', 'transaction_history', 'personal_info', 'location'],
    );
  }

  /// Check if data type is allowed to be shared
  bool isDataTypeAllowed(String dataType) {
    if (blockedDataTypes.contains(dataType)) return false;
    return allowedDataTypes.contains(dataType);
  }

  /// Check if payment data should be isolated
  bool get shouldIsolatePaymentData => isolatePaymentData;
}

/// Privacy and compliance manager for GDPR, COPPA, and data protection
class PrivacyManager {
  static final PrivacyManager _instance = PrivacyManager._internal();
  factory PrivacyManager() => _instance;
  PrivacyManager._internal();

  static const String _consentKey = 'user_consent';
  static const String _childSafetyKey = 'child_safety_config';
  static const String _dataIsolationKey = 'data_isolation_config';
  static const String _privacyVersionKey = 'privacy_version';
  static const String _currentPrivacyVersion = '1.0';

  UserConsent? _currentConsent;
  ChildSafetyConfig? _childSafetyConfig;
  DataIsolationConfig? _dataIsolationConfig;
  bool _isInitialized = false;

  final StreamController<UserConsent> _consentController = StreamController<UserConsent>.broadcast();

  /// Stream of consent changes
  Stream<UserConsent> get consentStream => _consentController.stream;

  /// Initialize the privacy manager
  Future<void> initialize() async {
    if (_isInitialized) {
      debugPrint('ℹ️ PrivacyManager already initialized');
      return;
    }

    try {
      await _loadConsent();
      await _loadChildSafetyConfig();
      await _loadDataIsolationConfig();
      await _checkPrivacyVersionUpdate();
      
      _isInitialized = true;
      debugPrint('✅ PrivacyManager initialized successfully');
    } catch (e) {
      debugPrint('❌ Failed to initialize PrivacyManager: $e');
      rethrow;
    }
  }

  /// Get current user consent
  UserConsent getCurrentConsent() {
    if (_currentConsent == null) {
      // Return default consent for the detected region
      final region = _detectUserRegion();
      return UserConsent.defaults(region);
    }
    return _currentConsent!;
  }

  /// Check if consent is required for the user's region
  bool isConsentRequired() {
    final region = _detectUserRegion();
    return region == PrivacyRegion.eu; // GDPR requires explicit consent
  }

  /// Check if consent is valid and up-to-date
  bool isConsentValid() {
    final consent = getCurrentConsent();
    return consent.isValid && consent.status != ConsentStatus.unknown;
  }

  /// Request user consent (should trigger UI)
  Future<UserConsent> requestConsent({
    required bool personalizedAds,
    required bool analyticsTracking,
    required bool dataSharing,
  }) async {
    final region = _detectUserRegion();
    final consent = UserConsent(
      personalizedAds: personalizedAds,
      analyticsTracking: analyticsTracking,
      dataSharing: dataSharing,
      consentDate: DateTime.now(),
      consentVersion: _currentPrivacyVersion,
      region: region,
      status: ConsentStatus.granted,
    );

    await _saveConsent(consent);
    _currentConsent = consent;
    _consentController.add(consent);

    debugPrint('✅ User consent granted: personalized=$personalizedAds, analytics=$analyticsTracking, sharing=$dataSharing');
    return consent;
  }

  /// Withdraw user consent
  Future<void> withdrawConsent() async {
    final currentConsent = getCurrentConsent();
    final withdrawnConsent = currentConsent.copyWith(
      personalizedAds: false,
      analyticsTracking: false,
      dataSharing: false,
      status: ConsentStatus.denied,
      consentDate: DateTime.now(),
    );

    await _saveConsent(withdrawnConsent);
    _currentConsent = withdrawnConsent;
    _consentController.add(withdrawnConsent);

    debugPrint('❌ User consent withdrawn');
  }

  /// Configure child safety settings
  Future<void> configureChildSafety({
    required bool isChildUser,
    int? userAge,
    bool restrictedMode = true,
    bool parentalControlsEnabled = false,
    List<String>? blockedAdCategories,
  }) async {
    final config = ChildSafetyConfig(
      isChildUser: isChildUser,
      userAge: userAge,
      restrictedMode: restrictedMode,
      parentalControlsEnabled: parentalControlsEnabled,
      blockedAdCategories: blockedAdCategories ?? _getDefaultBlockedCategories(),
    );

    await _saveChildSafetyConfig(config);
    _childSafetyConfig = config;

    // If child user, automatically restrict consent
    if (config.shouldRestrictAds) {
      await _applyChildSafetyRestrictions();
    }

    debugPrint('👶 Child safety configured: isChild=$isChildUser, age=$userAge, restricted=$restrictedMode');
  }

  /// Get current child safety configuration
  ChildSafetyConfig getChildSafetyConfig() {
    return _childSafetyConfig ?? ChildSafetyConfig.defaults();
  }

  /// Check if personalized ads are allowed
  bool allowsPersonalizedAds() {
    final consent = getCurrentConsent();
    final childConfig = getChildSafetyConfig();
    
    // Child users cannot have personalized ads
    if (childConfig.shouldRestrictAds) return false;
    
    return consent.allowsPersonalizedAds;
  }

  /// Check if analytics tracking is allowed
  bool allowsAnalyticsTracking() {
    final consent = getCurrentConsent();
    final childConfig = getChildSafetyConfig();
    
    // Restricted analytics for child users
    if (childConfig.shouldRestrictAds) return false;
    
    return consent.allowsAnalytics;
  }

  /// Check if data sharing is allowed
  bool allowsDataSharing() {
    final consent = getCurrentConsent();
    final childConfig = getChildSafetyConfig();
    
    // No data sharing for child users
    if (childConfig.shouldRestrictAds) return false;
    
    return consent.allowsDataSharing;
  }

  /// Check if specific data type can be shared
  bool canShareDataType(String dataType) {
    final isolationConfig = _dataIsolationConfig ?? DataIsolationConfig.strict();
    
    // Always block payment data sharing
    if (dataType.contains('payment') || dataType.contains('transaction')) {
      return false;
    }
    
    // Always allow essential AdMob parameters
    const essentialAdParams = {
      'npa',           // Non-personalized ads
      'tfcd',          // Tag for child-directed treatment
      'tfua',          // Tag for users under age of consent
      'rdp',           // Restricted data processing
      'app_category',  // General app category (not sensitive)
      'user_segment',  // Generic user segmentation (not sensitive)
      'max_ad_content_rating',
      'tag_for_child_directed_treatment',
      'tag_for_under_age_of_consent',
      'restricted_data_processing',
    };
    
    if (essentialAdParams.contains(dataType.toLowerCase())) {
      return true;
    }
    
    return isolationConfig.isDataTypeAllowed(dataType);
  }

  /// Get privacy-compliant ad request parameters
  Map<String, dynamic> getAdRequestParameters() {
    final consent = getCurrentConsent();
    final childConfig = getChildSafetyConfig();
    
    final params = <String, dynamic>{};
    
    // Non-personalized ads if consent not granted or child user
    if (!allowsPersonalizedAds()) {
      params['npa'] = '1'; // Non-personalized ads
    }
    
    // Child-directed treatment
    if (childConfig.shouldRestrictAds) {
      params['tfcd'] = '1'; // Tag for child-directed treatment
      params['tfua'] = '1'; // Tag for users under age of consent
    }
    
    // Restricted data processing for GDPR
    if (consent.region == PrivacyRegion.eu && !consent.allowsDataSharing) {
      params['rdp'] = '1'; // Restricted data processing
    }
    
    return params;
  }

  /// Export user data (GDPR right to data portability)
  Future<Map<String, dynamic>> exportUserData() async {
    final consent = getCurrentConsent();
    final childConfig = getChildSafetyConfig();
    
    return {
      'consent': consent.toJson(),
      'childSafety': childConfig.toJson(),
      'exportDate': DateTime.now().toIso8601String(),
      'privacyVersion': _currentPrivacyVersion,
    };
  }

  /// Delete user data (GDPR right to erasure)
  Future<void> deleteUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Remove privacy-related data
      await prefs.remove(_consentKey);
      await prefs.remove(_childSafetyKey);
      await prefs.remove(_dataIsolationKey);
      
      // Reset in-memory state
      _currentConsent = null;
      _childSafetyConfig = null;
      _dataIsolationConfig = null;
      
      debugPrint('🗑️ User privacy data deleted');
    } catch (e) {
      debugPrint('❌ Failed to delete user data: $e');
      rethrow;
    }
  }

  /// Detect user's privacy region (simplified implementation)
  PrivacyRegion _detectUserRegion() {
    // In production, use proper geolocation or locale detection
    // For now, default to global with GDPR-like protections
    return PrivacyRegion.global;
  }

  /// Apply child safety restrictions to consent
  Future<void> _applyChildSafetyRestrictions() async {
    final currentConsent = getCurrentConsent();
    final restrictedConsent = currentConsent.copyWith(
      personalizedAds: false,
      analyticsTracking: false,
      dataSharing: false,
      consentDate: DateTime.now(),
    );

    await _saveConsent(restrictedConsent);
    _currentConsent = restrictedConsent;
    _consentController.add(restrictedConsent);
  }

  /// Get default blocked ad categories for children
  List<String> _getDefaultBlockedCategories() {
    return [
      'alcohol',
      'gambling',
      'dating',
      'mature_content',
      'financial_services',
      'political',
      'healthcare',
    ];
  }

  /// Load consent from storage
  Future<void> _loadConsent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final consentJson = prefs.getString(_consentKey);
      
      if (consentJson != null) {
        final consentData = json.decode(consentJson) as Map<String, dynamic>;
        _currentConsent = UserConsent.fromJson(consentData);
      }
    } catch (e) {
      debugPrint('❌ Failed to load consent: $e');
    }
  }

  /// Save consent to storage
  Future<void> _saveConsent(UserConsent consent) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final consentJson = json.encode(consent.toJson());
      await prefs.setString(_consentKey, consentJson);
    } catch (e) {
      debugPrint('❌ Failed to save consent: $e');
    }
  }

  /// Load child safety config from storage
  Future<void> _loadChildSafetyConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final configJson = prefs.getString(_childSafetyKey);
      
      if (configJson != null) {
        final configData = json.decode(configJson) as Map<String, dynamic>;
        _childSafetyConfig = ChildSafetyConfig.fromJson(configData);
      }
    } catch (e) {
      debugPrint('❌ Failed to load child safety config: $e');
    }
  }

  /// Save child safety config to storage
  Future<void> _saveChildSafetyConfig(ChildSafetyConfig config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final configJson = json.encode(config.toJson());
      await prefs.setString(_childSafetyKey, configJson);
    } catch (e) {
      debugPrint('❌ Failed to save child safety config: $e');
    }
  }

  /// Load data isolation config from storage
  Future<void> _loadDataIsolationConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final configJson = prefs.getString(_dataIsolationKey);
      
      if (configJson != null) {
        // In production, implement proper JSON parsing for DataIsolationConfig
        _dataIsolationConfig = DataIsolationConfig.strict();
      } else {
        _dataIsolationConfig = DataIsolationConfig.strict();
      }
    } catch (e) {
      debugPrint('❌ Failed to load data isolation config: $e');
      _dataIsolationConfig = DataIsolationConfig.strict();
    }
  }

  /// Check if privacy version has been updated
  Future<void> _checkPrivacyVersionUpdate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedVersion = prefs.getString(_privacyVersionKey);
      
      if (storedVersion != _currentPrivacyVersion) {
        // Privacy policy updated - may need to re-request consent
        debugPrint('📋 Privacy policy updated from $storedVersion to $_currentPrivacyVersion');
        await prefs.setString(_privacyVersionKey, _currentPrivacyVersion);
        
        // In production, you might want to invalidate existing consent here
        // and require users to re-consent to the updated privacy policy
      }
    } catch (e) {
      debugPrint('❌ Failed to check privacy version: $e');
    }
  }

  /// Check if manager is initialized
  bool get isInitialized => _isInitialized;

  /// Dispose resources
  void dispose() {
    _consentController.close();
    debugPrint('🗑️ PrivacyManager disposed');
  }
}