import 'package:hive_flutter/hive_flutter.dart';
import '../../../features/transactions/data/models/transaction_model.dart';
import '../../../features/payment_listener/data/parsers/amount_parser.dart';
import 'service_config.dart';

/// Handles saving transactions to the database with deduplication
class TransactionSaver {
  final Box<dynamic> transactionsBox;
  
  TransactionSaver(this.transactionsBox);
  
  /// Save a transaction to the database
  /// Returns true if saved, false if duplicate
  Future<bool> saveTransaction(PaymentInfo paymentInfo) async {
    try {
      // Generate unique hash for deduplication
      final dedupeHash = _generateDedupeHash(
        amount: paymentInfo.amount ?? 0.0,
        appName: paymentInfo.appName ?? 'Unknown',
        senderName: paymentInfo.senderName,
        upiId: paymentInfo.upiId,
        timestamp: DateTime.now(),
      );
      
      // Check for duplicates using hash
      if (await isDuplicateByHash(dedupeHash)) {
        ServiceConfig.log('⚠️ Duplicate transaction detected by hash, skipping save');
        return false;
      }
      
      // Create transaction model with hash
      final transaction = TransactionModel.create(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        appName: paymentInfo.appName ?? 'Unknown',
        amount: paymentInfo.amount ?? 0.0,
        timestamp: DateTime.now(),
        status: paymentInfo.status,
        senderName: paymentInfo.senderName,
        upiId: paymentInfo.upiId ?? '',
        dedupeHash: dedupeHash,
      );
      
      // Fallback: Check for duplicates using time window
      if (await isDuplicate(transaction)) {
        ServiceConfig.log('⚠️ Duplicate transaction detected by time window, skipping save');
        return false;
      }
      
      // Save to Hive
      await transactionsBox.put(transaction.id, transaction);
      
      ServiceConfig.log('✅ Transaction saved: ${transaction.id} (hash: $dedupeHash)');
      return true;
      
    } catch (e) {
      ServiceConfig.log('❌ Error saving transaction: $e');
      return false;
    }
  }
  
  /// Generate a deduplication hash from transaction details
  String _generateDedupeHash({
    required double amount,
    required String appName,
    String? senderName,
    String? upiId,
    required DateTime timestamp,
  }) {
    // Round timestamp to nearest 5 seconds for fuzzy matching
    final roundedSeconds = (timestamp.millisecondsSinceEpoch / 5000).floor() * 5000;
    
    // Include sender name or UPI ID if available to distinguish between different senders 
    // sending same amount at same time.
    final senderKey = upiId ?? senderName ?? 'Unknown';
    
    final hashInput = '${amount.toStringAsFixed(2)}_${appName.toLowerCase()}_${senderKey.toLowerCase()}_$roundedSeconds';
    return hashInput.hashCode.toRadixString(16);
  }
  
  /// Check if a transaction is a duplicate by hash
  Future<bool> isDuplicateByHash(String hash) async {
    try {
      final allTransactions = transactionsBox.values.toList();
      
      for (final item in allTransactions) {
        try {
          TransactionModel existing;
          if (item is TransactionModel) {
            existing = item;
          } else if (item is Map) {
            existing = TransactionModel.fromJson(Map<String, dynamic>.from(item));
          } else {
            continue;
          }
          
          // Check hash match if available
          if (existing.dedupeHash == hash) {
            ServiceConfig.log('🔍 Found duplicate by hash: ${existing.id}');
            return true;
          }
        } catch (e) {
          continue;
        }
      }
      
      return false;
    } catch (e) {
      ServiceConfig.log('❌ Error checking hash duplicates: $e');
      return false;
    }
  }

  
  /// Check if a transaction is a duplicate
  /// A transaction is considered duplicate if:
  /// - Same amount
  /// - Same app
  /// - Within deduplication window (5 seconds)
  Future<bool> isDuplicate(TransactionModel transaction) async {
    try {
      // Get all transactions
      final allTransactions = transactionsBox.values.toList();
      
      // Check for duplicates
      for (final item in allTransactions) {
        try {
          // Handle both old JSON format and new typed format
          TransactionModel existing;
          if (item is TransactionModel) {
            existing = item;
          } else if (item is Map) {
            existing = TransactionModel.fromJson(Map<String, dynamic>.from(item));
          } else {
            continue;
          }
          
          // Check if same amount and app
          if (existing.amount == transaction.amount &&
              existing.appName == transaction.appName) {
            
            // Check if within deduplication window
            final timeDiff = transaction.timestamp.difference(existing.timestamp).abs();
            if (timeDiff.inSeconds <= ServiceConfig.deduplicationWindowSeconds) {
              ServiceConfig.log('🔍 Found duplicate: ${existing.id} (${timeDiff.inSeconds}s ago)');
              return true;
            }
          }
        } catch (e) {
          // Skip invalid transactions
          ServiceConfig.log('⚠️ Skipping invalid transaction: $e');
          continue;
        }
      }
      
      return false;
      
    } catch (e) {
      ServiceConfig.log('❌ Error checking duplicates: $e');
      return false; // If error, allow save to be safe
    }
  }
  
  /// Get transaction count
  int getTransactionCount() {
    return transactionsBox.length;
  }
  
  /// Clear all transactions (for testing)
  Future<void> clearAll() async {
    await transactionsBox.clear();
    ServiceConfig.log('🗑️ All transactions cleared');
  }
}
