import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/transaction_model.dart';

abstract class TransactionLocalDataSource {
  Future<List<TransactionModel>> getTransactions();
  Future<void> saveTransaction(TransactionModel transaction);
}

class TransactionLocalDataSourceImpl implements TransactionLocalDataSource {
  final Box box;

  TransactionLocalDataSourceImpl({required this.box});

  @override
  Future<List<TransactionModel>> getTransactions() async {
    try {
      final transactions = box.values.map((e) {
        // Handle both TransactionModel objects and Map/JSON format
        if (e is TransactionModel) {
          return e;
        } else if (e is Map) {
          return TransactionModel.fromJson(Map<String, dynamic>.from(e));
        } else {
          throw CacheException();
        }
      }).toList();
      
      // Sort by date descending
      transactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return transactions;
    } catch (e) {
      throw CacheException();
    }
  }

  @override
  Future<void> saveTransaction(TransactionModel transaction) async {
    try {
      // Save as TransactionModel object directly (consistent with TransactionSaver)
      await box.put(transaction.id, transaction);
    } catch (e) {
      throw CacheException();
    }
  }
}
