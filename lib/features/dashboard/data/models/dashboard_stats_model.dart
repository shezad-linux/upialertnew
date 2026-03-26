import '../../domain/entities/dashboard_stats.dart';

class DashboardStatsModel extends DashboardStats {
  const DashboardStatsModel({
    required super.totalBalance,
    required super.periodIncome,
    required super.activeAlerts,
    required super.isServiceActive,
    super.dailyIncome,
    super.appDistribution,
  });

  factory DashboardStatsModel.empty() {
    return const DashboardStatsModel(
      totalBalance: 0,
      periodIncome: 0,
      activeAlerts: 0,
      isServiceActive: false,
      dailyIncome: {},
      appDistribution: {},
    );
  }

  // Will add fromJson/toJson when we have actual data persistence structure
  // For now, we calculate these on the fly from transactions
}
