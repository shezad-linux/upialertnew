import 'package:flutter/foundation.dart';
import '../../../transactions/domain/entities/transaction.dart';
import '../../../../core/constants/upi_apps.dart';

/// Result of parsing a payment notification
class PaymentInfo {
  final double? amount;
  final String? appName;
  final String? senderName;
  final String? upiId;
  final String? transactionId;
  final TransactionStatus status;
  final double confidence; // 0.0 to 1.0

  const PaymentInfo({
    this.amount,
    this.appName,
    this.senderName,
    this.upiId,
    this.transactionId,
    this.status = TransactionStatus.success,
    this.confidence = 0.0,
  });

  bool get isValid => amount != null && amount! > 0 && confidence > 0.5;

  @override
  String toString() {
    return 'PaymentInfo(amount: ₹$amount, app: $appName, sender: $senderName, confidence: ${(confidence * 100).toStringAsFixed(0)}%)';
  }
}

/// Parses UPI payment notifications to extract payment details
class AmountParser {
  // Use centralized UPI apps list
  static Map<String, String> get upiApps => UpiApps.appNames;

  // Regex patterns for amount extraction
  static final List<RegExp> amountPatterns = [
    // ₹500, ₹1,234.56, ₹1,00,000
    RegExp(r'₹\s*([0-9,]+(?:\.[0-9]{1,2})?)', caseSensitive: false),
    // Rs 500, Rs. 1234.56
    RegExp(r'Rs\.?\s*([0-9,]+(?:\.[0-9]{1,2})?)', caseSensitive: false),
    // INR 500
    RegExp(r'INR\s*([0-9,]+(?:\.[0-9]{1,2})?)', caseSensitive: false),
    // 500.00 rupees, 1,234 rupees
    RegExp(r'([0-9,]+(?:\.[0-9]{1,2})?)\s*(?:rupees?|rs)', caseSensitive: false),
    // credited 500, debited 500
    RegExp(r'(?:credited|received|sent|paid)\s*(?:with\s*)?(?:₹|Rs\.?|INR)?\s*([0-9,]+(?:\.[0-9]{1,2})?)', caseSensitive: false),
  ];

  // Common keywords for payment received
  static final List<String> creditKeywords = [
    'received', 'credited', 'credit', 'got', 'incoming',
    'deposit', 'added', 'sent you', 'sent to you', 'transferred to you',
    'प्राप्त', 'मिले', 'जमा', 'क्रेडिट'
  ];

  // Common keywords for payment sent
  static final List<String> debitKeywords = [
    'sent', 'debited', 'debit', 'paid', 'payment to',
    'transferred', 'withdrawn', 'purchase'
  ];

  // Status keywords
  static final List<String> successKeywords = [
    'success', 'successful', 'completed', 'done', 'confirmed'
  ];
  
  static final List<String> pendingKeywords = [
    'pending', 'processing', 'waiting', 'initiated'
  ];
  
  static final List<String> failedKeywords = [
    'failed', 'declined', 'rejected', 'unsuccessful', 'cancelled'
  ];

  /// Parse notification text and extract payment information
  static PaymentInfo parse(String text, {String? packageName}) {
    if (text.isEmpty) {
      return const PaymentInfo(confidence: 0.0);
    }

    double confidence = 0.0;
    double? amount;
    String? senderName;
    String? upiId;
    String? transactionId;
    TransactionStatus status = TransactionStatus.success;

    // Extract app name from package
    String? appName = packageName != null ? UpiApps.getAppName(packageName) : null;
    if (appName != null) {
      confidence += 0.2; // 20% confidence for being from a known UPI app
    }
    
    // Extract amount
    amount = _extractAmount(text);
    if (amount != null && amount > 0) {
      confidence += 0.4; // 40% confidence for having amount
    }

    // Determine transaction type and status
    final lowerText = text.toLowerCase();
    
    // Check if it's a credit (received)
    bool isCredit = creditKeywords.any((kw) => lowerText.contains(kw));
    if (isCredit) {
      confidence += 0.2; // 20% confidence for credit keywords
    }

    // Check status
    if (successKeywords.any((kw) => lowerText.contains(kw))) {
      status = TransactionStatus.success;
      confidence += 0.1;
    } else if (pendingKeywords.any((kw) => lowerText.contains(kw))) {
      status = TransactionStatus.pending;
      confidence += 0.05;
    } else if (failedKeywords.any((kw) => lowerText.contains(kw))) {
      status = TransactionStatus.failed;
      confidence += 0.05;
    }

    // Extract sender name
    senderName = _extractSenderName(text);
    if (senderName != null && senderName.isNotEmpty) {
      confidence += 0.15; // 15% confidence for sender name
    }

    // Extract UPI ID
    upiId = _extractUpiId(text);
    if (upiId != null) {
      confidence += 0.1; // 10% confidence for UPI ID
    }

    // Extract transaction ID
    transactionId = _extractTransactionId(text);
    if (transactionId != null) {
      confidence += 0.05; // 5% confidence for transaction ID
    }

    return PaymentInfo(
      amount: amount,
      appName: appName,
      senderName: senderName,
      upiId: upiId,
      transactionId: transactionId,
      status: status,
      confidence: confidence.clamp(0.0, 1.0),
    );
  }

  /// Extract amount from text
  static double? _extractAmount(String text) {
    for (final pattern in amountPatterns) {
      final match = pattern.firstMatch(text);
      if (match != null && match.groupCount >= 1) {
        final amountStr = match.group(1);
        if (amountStr != null) {
          // Remove commas and parse
          final cleanAmount = amountStr.replaceAll(',', '');
          try {
            return double.parse(cleanAmount);
          } catch (e) {
            continue;
          }
        }
      }
    }
    return null;
  }

  /// Extract sender name from text
  static String? _extractSenderName(String text) {
    // Common patterns:
    // "from NAME"
    // "by NAME"
    // "NAME sent you"
    // "NAME ₹500"
    final patterns = [
      RegExp(r'from\s+([A-Z0-9][A-Za-z0-9\s.&-]{2,60})(?:\s|$|@)', caseSensitive: false),
      RegExp(r'by\s+([A-Z0-9][A-Za-z0-9\s.&-]{2,60})(?:\s|$|@)', caseSensitive: false),
      RegExp(r'([A-Z0-9][A-Za-z0-9\s.&-]{2,60})\s+sent\s+you', caseSensitive: false),
      RegExp(r'received.*?from\s+([A-Z0-9][A-Za-z0-9\s.&-]{2,60})', caseSensitive: false),
      RegExp(r'^([A-Z0-9][A-Za-z0-9\s.&-]{2,60})(?:\s+)?(?:₹|Rs|Rs.|INR)', caseSensitive: false),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match != null && match.groupCount >= 1) {
        final name = match.group(1)?.trim();
        if (name != null && name.length >= 3) {
          return _cleanName(name);
        }
      }
    }
    return null;
  }

  /// Extract UPI ID from text
  static String? _extractUpiId(String text) {
    // UPI ID format: something@bank
    final pattern = RegExp(r'([a-zA-Z0-9._-]+@[a-zA-Z0-9]+)', caseSensitive: false);
    final match = pattern.firstMatch(text);
    if (match != null && match.groupCount >= 1) {
      return match.group(1);
    }
    return null;
  }

  /// Extract transaction ID from text
  static String? _extractTransactionId(String text) {
    // Common patterns for transaction ID
    final patterns = [
      RegExp(r'(?:UTR|Ref|Reference|Transaction ID|TXN)[\s:]+([A-Z0-9]{10,25})', caseSensitive: false),
      RegExp(r'ID[\s:]+([A-Z0-9]{10,25})', caseSensitive: false),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match != null && match.groupCount >= 1) {
        return match.group(1);
      }
    }
    return null;
  }

  /// Clean up extracted name
  static String _cleanName(String name) {
    // Remove common stop words and app names
    final cleaned = name
        .replaceAll(RegExp(r'\b(account|bank|upi|paytm|phonepe|gpay|google\s*pay|amazon\s*pay|via|successful)\b', caseSensitive: false), '')
        .trim();
    
    // Capitalize properly
    return cleaned.split(' ')
        .where((word) => word.isNotEmpty)
        .map((word) => word[0].toUpperCase() + word.substring(1).toLowerCase())
        .join(' ');
  }

  /// Test examples
  static void runTests() {
    final testCases = [
      'You received ₹500 from RAHUL SHARMA via PhonePe',
      'Payment of Rs. 1,234.56 successfully credited to your account',
      '₹5,00,000 received from John Doe. UPI ID: john@paytm',
      'Credited INR 999 from test@okaxis',
      'You got ₹2,500.00 from PRIYA SINGH',
      'Payment failed: ₹100 to merchant@upi',
      'Pending: Rs 750 transfer',
    ];

    debugPrint('=== Amount Parser Tests ===\n');
    for (final test in testCases) {
      final result = parse(test, packageName: 'com.phonepe.app');
      debugPrint('Input: $test');
      debugPrint('Result: $result\n');
    }
  }
}
