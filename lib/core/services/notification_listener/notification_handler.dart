import 'package:notification_listener_service/notification_event.dart';
import '../../../core/constants/upi_apps.dart';
import '../../../features/payment_listener/data/parsers/amount_parser.dart';
import '../../../features/transactions/domain/entities/transaction.dart';
import 'service_config.dart';

/// Handles incoming notifications and extracts payment information
class NotificationHandler {
  /// Process a notification and extract payment info
  /// Returns null if notification is not a valid payment
  PaymentInfo? processNotification(ServiceNotificationEvent? event) {
    try {
      // CRASH FIX: Comprehensive null safety validation
      if (event == null) {
        ServiceConfig.log('⚠️ Received null notification event');
        return null;
      }
      
      // Validate package name with null safety
      final packageName = event.packageName;
      if (packageName == null || packageName.isEmpty) {
        ServiceConfig.log('⚠️ Notification has null/empty package name');
        return null;
      }
      
      // Check if it's a supported UPI app
      if (!UpiApps.isSupported(packageName)) {
        return null;
      }
      
      ServiceConfig.log('📱 UPI notification from: ${UpiApps.getAppName(packageName)}');
      
      // Extract notification text with null safety
      final title = event.title ?? '';
      final body = event.content ?? '';
      final fullText = '$title $body'.trim();
      
      if (fullText.isEmpty) {
        ServiceConfig.log('⚠️ Empty notification text');
        return null;
      }
      
      // Pre-filter: Check if this looks like a payment RECEIVED notification
      // This prevents processing of debits, promotional content, etc.
      final lowerText = fullText.toLowerCase();
      
      // Keywords that indicate money RECEIVED (credit)
      final receivedKeywords = [
        'received', 'credited', 'credit', 'got', 'incoming', 'added', 'sent you', 'sent to you', 'transferred to you',
        'प्राप्त', 'मिले', 'जमा', 'क्रेडिट' // Hindi: Received, Got, Deposited, Credit
      ];
      bool hasReceivedKeyword = receivedKeywords.any((kw) => lowerText.contains(kw));
      
      // Keywords that indicate money SENT (debit) - we want to SKIP these
      final sentKeywords = ['sent', 'debited', 'debit', 'paid', 'transferred', 'withdrawn', 'purchase', 'payment to'];
      final hasSentKeyword = sentKeywords.any((kw) => lowerText.contains(kw));
      
      // Amount markers
      final hasAmountMarker = lowerText.contains('₹') || lowerText.contains('rs.') || lowerText.contains('rupees');

      // Keywords for promotional/non-payment notifications - SKIP these
      final promotionalKeywords = ['offer', 'cashback offer', 'win', 'earn', 'get up to', 'limited time', 'expired', 'expiring', 'reminder', 'failed', 'declined'];
      final isPromotional = promotionalKeywords.any((kw) => lowerText.contains(kw));
      
      if (isPromotional) {
        ServiceConfig.log('⚠️ Skipping promotional/non-payment notification');
        return null;
      }

      // Logic for determining if this is a RECEIVED payment:
      // 1. Must NOT be an unambiguous debit (contains "paid", "debited", or "sent" without "sent you")
      final isUnambiguousDebit = hasSentKeyword && 
          !lowerText.contains('sent you') && 
          !lowerText.contains('sent to you') &&
          !lowerText.contains('transferred to you');

      if (isUnambiguousDebit) {
        ServiceConfig.log('⚠️ Skipping: Unambiguous debit/sent notification');
        return null;
      }

      // 2. Must have either a RECEIVED keyword OR an amount marker (₹) without being a debit
      if (!hasReceivedKeyword && !hasAmountMarker) {
        ServiceConfig.log('⚠️ Skipping: No received/credit keywords or amount markers found');
        return null;
      }
      
      // Parse payment information with null safety
      final paymentInfo = AmountParser.parse(
        fullText,
        packageName: packageName,
      );
      
      // Validate payment info
      if (!paymentInfo.isValid) {
        ServiceConfig.log('⚠️ Invalid payment info (confidence: ${paymentInfo.confidence})');
        return null;
      }
      
      // Only process successful received payments
      if (paymentInfo.status != TransactionStatus.success) {
        ServiceConfig.log('⚠️ Payment status: ${paymentInfo.status}');
        return null;
      }
      
      // Validate required fields
      if (paymentInfo.amount == null || paymentInfo.appName == null) {
        ServiceConfig.log('⚠️ Payment info missing required fields');
        return null;
      }
      
      ServiceConfig.log('✅ Valid RECEIVED payment: ₹${paymentInfo.amount} from ${paymentInfo.appName}');
      
      return paymentInfo;
      
    } catch (e) {
      ServiceConfig.logError('Error processing notification', error: e);
      return null;
    }
  }
  
  /// Check if notification text contains payment keywords
  bool isPaymentNotification(String text) {
    final lowerText = text.toLowerCase();
    
    final paymentKeywords = [
      'received', 'credited', 'payment', 'paid', 'rupees', '₹', 'rs.',
      'debited', 'sent', 'transferred', 'upi', 'transaction'
    ];
    
    return paymentKeywords.any((keyword) => lowerText.contains(keyword));
  }
}
