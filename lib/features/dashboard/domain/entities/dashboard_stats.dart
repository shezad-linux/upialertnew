import 'package:equatable/equatable.dart';

class DashboardStats extends Equatable {
  final double totalBalance;
  final double periodIncome;
  final int activeAlerts;
  final bool isServiceActive;
  final Map<DateTime, double> dailyIncome;
  final Map<String, int> appDistribution;

  const DashboardStats({
    required this.totalBalance,
    required this.periodIncome,
    required this.activeAlerts,
    required this.isServiceActive,
    this.dailyIncome = const {},
    this.appDistribution = const {},
  });

  @override
  List<Object?> get props => [totalBalance, periodIncome, activeAlerts, isServiceActive, dailyIncome, appDistribution];
}
