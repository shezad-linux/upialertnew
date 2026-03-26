import 'package:equatable/equatable.dart';
import '../../domain/entities/dashboard_stats.dart';
import 'dashboard_event.dart';

enum DashboardStatus { initial, loading, loaded, error }

class DashboardState extends Equatable {
  final DashboardStatus status;
  final DashboardStats? stats;
  final bool isServiceEnabled;
  final DashboardPeriod selectedPeriod;
  final String? errorMessage;
  final Map<DateTime, double> dailyIncome;
  final Map<String, int> appDistribution;

  const DashboardState({
    this.status = DashboardStatus.initial,
    this.stats,
    this.isServiceEnabled = false,
    this.selectedPeriod = DashboardPeriod.today,
    this.errorMessage,
    this.dailyIncome = const {},
    this.appDistribution = const {},
  });

  DashboardState copyWith({
    DashboardStatus? status,
    DashboardStats? stats,
    bool? isServiceEnabled,
    DashboardPeriod? selectedPeriod,
    String? errorMessage,
    Map<DateTime, double>? dailyIncome,
    Map<String, int>? appDistribution,
  }) {
    return DashboardState(
      status: status ?? this.status,
      stats: stats ?? this.stats,
      isServiceEnabled: isServiceEnabled ?? this.isServiceEnabled,
      selectedPeriod: selectedPeriod ?? this.selectedPeriod,
      errorMessage: errorMessage ?? this.errorMessage,
      dailyIncome: dailyIncome ?? this.dailyIncome,
      appDistribution: appDistribution ?? this.appDistribution,
    );
  }

  @override
  List<Object?> get props => [status, stats, isServiceEnabled, selectedPeriod, errorMessage, dailyIncome, appDistribution];
}
