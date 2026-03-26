import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/get_stats.dart';
import '../../domain/usecases/toggle_service.dart';
import 'dashboard_event.dart';
import 'dashboard_state.dart';
import '../../../../core/services/notification_listener/notification_listener_service.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final GetStats getStats;
  final ToggleService toggleService;

  DashboardBloc({
    required this.getStats,
    required this.toggleService,
  }) : super(const DashboardState()) {
    on<LoadDashboardStats>(_onLoadStats);
    on<ToggleServiceEvent>(_onToggleService);
    on<CheckServiceStatus>(_onCheckServiceStatus);
  }

  Future<void> _onLoadStats(LoadDashboardStats event, Emitter<DashboardState> emit) async {
    emit(state.copyWith(status: DashboardStatus.loading, selectedPeriod: event.period));
    final result = await getStats(event.period.name);
    result.fold(
      (failure) => emit(state.copyWith(status: DashboardStatus.error, errorMessage: failure.message)),
      (stats) => emit(state.copyWith(
        status: DashboardStatus.loaded, 
        stats: stats,
        dailyIncome: stats.dailyIncome,
        appDistribution: stats.appDistribution,
      )),
    );
  }

  Future<void> _onToggleService(ToggleServiceEvent event, Emitter<DashboardState> emit) async {
    final result = await toggleService(event.isEnabled);
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (isEnabled) => emit(state.copyWith(isServiceEnabled: isEnabled)),
    );
  }

  Future<void> _onCheckServiceStatus(CheckServiceStatus event, Emitter<DashboardState> emit) async {
    // Import at top: import '../../../../core/services/notification_listener/notification_listener_service.dart';
    try {
      final isRunning = await NotificationListenerService.isRunning();
      emit(state.copyWith(isServiceEnabled: isRunning));
    } catch (e) {
      // If check fails, assume service is not running
      emit(state.copyWith(isServiceEnabled: false));
    }
  }
}
