import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/transaction.dart';
import '../entities/transaction_filters.dart';
import '../repositories/transaction_repository.dart';

class GetTransactions {
  final TransactionRepository repository;

  GetTransactions(this.repository);

  Future<Either<Failure, List<Transaction>>> call({
    TransactionFilters? filters,
    int? limit,
  }) async {
    return await repository.getTransactions(
      filters: filters,
      limit: limit,
    );
  }
}
