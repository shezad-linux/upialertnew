import 'package:dartz/dartz.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../datasources/transaction_local_datasource.dart';
import '../models/transaction_model.dart';

import '../../domain/entities/transaction_filters.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  final TransactionLocalDataSource localDataSource;

  TransactionRepositoryImpl({required this.localDataSource});

  @override
  Future<Either<Failure, List<Transaction>>> getTransactions({
    TransactionFilters? filters,
    int? limit,
  }) async {
    try {
      var transactions = await localDataSource.getTransactions();

      if (filters != null) {
        // Search Query
        if (filters.searchQuery != null && filters.searchQuery!.isNotEmpty) {
          final query = filters.searchQuery!.toLowerCase();
          transactions = transactions.where((t) =>
            t.appName.toLowerCase().contains(query) ||
            (t.senderName?.toLowerCase().contains(query) ?? false) ||
            t.amount.toString().contains(query)
          ).toList();
        }

        // Date Range
        if (filters.dateRange != null) {
          transactions = transactions.where((t) =>
            t.timestamp.isAfter(filters.dateRange!.start) &&
            t.timestamp.isBefore(filters.dateRange!.end.add(const Duration(days: 1))) // Include end date
          ).toList();
        }

        // Amount Range
        if (filters.minAmount != null) {
          transactions = transactions.where((t) => t.amount >= filters.minAmount!).toList();
        }
        if (filters.maxAmount != null) {
          transactions = transactions.where((t) => t.amount <= filters.maxAmount!).toList();
        }

        // App Name
        if (filters.appName != null && filters.appName != 'All') {
          transactions = transactions.where((t) => t.appName == filters.appName).toList();
        }

        // Sorting
        switch (filters.sortBy) {
          case SortOption.recentFirst:
            transactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
            break;
          case SortOption.oldestFirst:
            transactions.sort((a, b) => a.timestamp.compareTo(b.timestamp));
            break;
          case SortOption.amountHighToLow:
            transactions.sort((a, b) => b.amount.compareTo(a.amount));
            break;
          case SortOption.amountLowToHigh:
            transactions.sort((a, b) => a.amount.compareTo(b.amount));
            break;
        }
      } else {
        // Default sort
        transactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      }

      // Apply limit if specified
      if (limit != null && limit > 0 && limit < transactions.length) {
        transactions = transactions.take(limit).toList();
      }

      return Right(transactions);
    } on CacheException {
      return const Left(CacheFailure('Failed to load transactions'));
    }
  }

  @override
  Future<Either<Failure, void>> saveTransaction(Transaction transaction) async {
    try {
      await localDataSource.saveTransaction(TransactionModel.fromEntity(transaction));
      return const Right(null);
    } on CacheException {
      return const Left(CacheFailure('Failed to save transaction'));
    }
  }

  @override
  Future<Either<Failure, String>> exportTransactions(List<Transaction> transactions) async {
    // TODO: Implement export logic (CSV/PDF)
    return const Right('path/to/file.csv');
  }
}
