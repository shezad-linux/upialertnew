import 'package:equatable/equatable.dart';
import '../../domain/entities/transaction_filters.dart';
import '../../domain/entities/transaction.dart';

abstract class TransactionsEvent extends Equatable {
  const TransactionsEvent();

  @override
  List<Object?> get props => [];
}

class LoadTransactions extends TransactionsEvent {
  final TransactionFilters? filters;
  final int? limit;

  const LoadTransactions({this.filters, this.limit});

  @override
  List<Object?> get props => [filters, limit];
}

class SearchTransactions extends TransactionsEvent {
  final String query;

  const SearchTransactions(this.query);

  @override
  List<Object?> get props => [query];
}

class ApplyFilters extends TransactionsEvent {
  final TransactionFilters filters;

  const ApplyFilters(this.filters);

  @override
  List<Object?> get props => [filters];
}

class ClearFilters extends TransactionsEvent {}

enum ExportFormat { csv, pdf }

class ExportTransactions extends TransactionsEvent {
  final ExportFormat format;
  final List<Transaction> transactions;

  const ExportTransactions(this.format, this.transactions);

  @override
  List<Object?> get props => [format, transactions];
}
