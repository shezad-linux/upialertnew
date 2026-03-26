import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:alertpay/core/services/privacy_manager.dart';
import 'package:alertpay/core/services/data_isolation_service.dart';

void main() {
  group('Ads Integration Services', () {
    setUpAll(() async {
      // Mock SharedPreferences
      SharedPreferences.setMockInitialValues({});
    });

    test('PrivacyManager initializes correctly', () async {
      final privacyManager = PrivacyManager();
      await privacyManager.initialize();
      
      expect(privacyManager.isInitialized, isTrue);
      
      // Test basic functionality
      final consent = privacyManager.getCurrentConsent();
      expect(consent, isNotNull);
      
      final allowsPersonalized = privacyManager.allowsPersonalizedAds();
      expect(allowsPersonalized, isA<bool>());
      
      final adParams = privacyManager.getAdRequestParameters();
      expect(adParams, isA<Map<String, dynamic>>());
      
      privacyManager.dispose();
    });

    test('DataIsolationService initializes correctly', () async {
      final dataIsolationService = DataIsolationService();
      await dataIsolationService.initialize();
      
      expect(dataIsolationService.isInitialized, isTrue);
      
      // Test data isolation functionality
      expect(dataIsolationService.canShareDataType('app_usage_time'), isTrue);
      expect(dataIsolationService.canShareDataType('payment_data'), isFalse);
      expect(dataIsolationService.canShareDataType('transaction_amount'), isFalse);
      
      // Test data sanitization
      final testData = {
        'app_usage_time': '30min',
        'payment_data': 'sensitive_info',
        'transaction_amount': '₹500',
        'ad_interaction': 'click',
      };
      
      final sanitized = dataIsolationService.sanitizeDataForSharing(testData);
      expect(sanitized.containsKey('app_usage_time'), isTrue);
      expect(sanitized.containsKey('ad_interaction'), isTrue);
      expect(sanitized.containsKey('payment_data'), isFalse);
      expect(sanitized.containsKey('transaction_amount'), isFalse);
      
      // Test ad request parameters
      final adParams = dataIsolationService.createIsolatedAdRequestParams();
      expect(dataIsolationService.validateAdRequestSafety(adParams), isTrue);
      
      dataIsolationService.dispose();
    });

    test('Services integration works correctly', () async {
      // Initialize services
      final privacyManager = PrivacyManager();
      final dataIsolationService = DataIsolationService();
      
      await privacyManager.initialize();
      await dataIsolationService.initialize();
      
      // Test integrated functionality
      final adParams = privacyManager.getAdRequestParameters();
      final sanitizedParams = dataIsolationService.sanitizeDataForSharing(adParams);
      final isValid = dataIsolationService.validateAdRequestSafety(sanitizedParams);
      
      expect(isValid, isTrue);
      
      // Cleanup
      privacyManager.dispose();
      dataIsolationService.dispose();
    });
  });
}