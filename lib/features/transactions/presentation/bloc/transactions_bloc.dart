import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';
import '../../../../core/services/export_service.dart';
import '../../domain/usecases/get_transactions.dart';
import '../../domain/entities/transaction_filters.dart';
import 'transactions_event.dart';
import 'transactions_state.dart';

class TransactionsBloc extends Bloc<TransactionsEvent, TransactionsState> {
  final GetTransactions getTransactions;
  final ExportService exportService;

  TransactionsBloc({
    required this.getTransactions,
    required this.exportService,
  }) : super(const TransactionsState()) {
    on<LoadTransactions>(_onLoadTransactions);
    on<SearchTransactions>(_onSearchTransactions, transformer: debounce(const Duration(milliseconds: 300)));
    on<ApplyFilters>(_onApplyFilters);
    on<ClearFilters>(_onClearFilters);
    on<ExportTransactions>(_onExportTransactions);
  }

  EventTransformer<T> debounce<T>(Duration duration) {
    return (events, mapper) => events.debounceTime(duration).flatMap(mapper);
  }

  Future<void> _onLoadTransactions(LoadTransactions event, Emitter<TransactionsState> emit) async {
    emit(state.copyWith(status: TransactionsStatus.loading));
    
    // Use filters from event if provided, otherwise use current state filters
    final filters = event.filters ?? state.filters;

    final result = await getTransactions(
      filters: filters,
      limit: event.limit,
    );
    
    result.fold(
      (failure) => emit(state.copyWith(status: TransactionsStatus.error, errorMessage: failure.message)),
      (transactions) => emit(state.copyWith(
        status: TransactionsStatus.loaded, 
        transactions: transactions,
        filters: filters,
      )),
    );
  }

  Future<void> _onSearchTransactions(SearchTransactions event, Emitter<TransactionsState> emit) async {
    final newFilters = state.filters.copyWith(searchQuery: event.query);
    add(LoadTransactions(filters: newFilters));
  }

  Future<void> _onApplyFilters(ApplyFilters event, Emitter<TransactionsState> emit) async {
    add(LoadTransactions(filters: event.filters));
  }

  Future<void> _onClearFilters(ClearFilters event, Emitter<TransactionsState> emit) async {
    const emptyFilters = TransactionFilters();
    add(const LoadTransactions(filters: emptyFilters));
  }

  Future<void> _onExportTransactions(ExportTransactions event, Emitter<TransactionsState> emit) async {
    try {
      if (event.format == ExportFormat.csv) {
        await exportService.exportToCsv(event.transactions);
      } else {
        await exportService.exportToPdf(event.transactions);
      }
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Export failed: $e'));
    }
  }
}
