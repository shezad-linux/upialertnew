import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/transaction.dart';

import '../entities/transaction_filters.dart';

abstract class TransactionRepository {
  Future<Either<Failure, List<Transaction>>> getTransactions({
    TransactionFilters? filters,
    int? limit,
  });
  
  Future<Either<Failure, void>> saveTransaction(Transaction transaction);
  Future<Either<Failure, String>> exportTransactions(List<Transaction> transactions);
}
