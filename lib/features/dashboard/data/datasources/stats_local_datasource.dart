import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../transactions/domain/entities/transaction.dart';
import '../models/dashboard_stats_model.dart';

abstract class StatsLocalDataSource {
  Future<DashboardStatsModel> getStats(String period);
  Future<bool> toggleService(bool isEnabled);
  Future<bool> getServiceStatus();
  Future<bool> isServiceEnabled();
  Future<void> cacheServiceStatus(bool value);
}

class StatsLocalDataSourceImpl implements StatsLocalDataSource {
  final Box settingsBox;
  final Box transactionsBox;

  StatsLocalDataSourceImpl({
    required this.settingsBox,
    required this.transactionsBox,
  });

  static const String _serviceStatusKey = 'service_status';

  @override
  Future<DashboardStatsModel> getStats(String period) async {
    try {
      // Get all transactions from Hive (they're TransactionModel objects which extend Transaction)
      final allTransactions = transactionsBox.values
          .whereType<Transaction>()
          .toList();

      // Sort by timestamp descending
      allTransactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      // Calculate date range based on period
      final now = DateTime.now();
      DateTime startDate;
      
      switch (period.toLowerCase()) {
        case 'today':
          startDate = DateTime(now.year, now.month, now.day);
          break;
        case 'week':
          startDate = now.subtract(const Duration(days: 7));
          break;
        case 'month':
          startDate = DateTime(now.year, now.month, 1);
          break;
        default:
          startDate = DateTime(now.year, now.month, now.day);
      }

      // Filter transactions by period
      final periodTransactions = allTransactions
          .where((t) => t.timestamp.isAfter(startDate))
          .toList();

      // Calculate stats
      final totalBalance = allTransactions
          .where((t) => t.status == TransactionStatus.success)
          .fold<double>(0, (sum, t) => sum + t.amount);

      final periodIncome = periodTransactions
          .where((t) => t.status == TransactionStatus.success)
          .fold<double>(0, (sum, t) => sum + t.amount);

      final activeAlerts = periodTransactions
          .where((t) => t.status == TransactionStatus.success)
          .length;

      final isServiceActive = await getServiceStatus();

      // Calculate daily income for chart
      final Map<DateTime, double> dailyIncome = {};
      for (var t in periodTransactions) {
        if (t.status == TransactionStatus.success) {
          final date = DateTime(t.timestamp.year, t.timestamp.month, t.timestamp.day);
          dailyIncome[date] = (dailyIncome[date] ?? 0) + t.amount;
        }
      }

      // Calculate app distribution for chart
      final Map<String, int> appDistribution = {};
      for (var t in periodTransactions) {
        if (t.status == TransactionStatus.success) {
          appDistribution[t.appName] = (appDistribution[t.appName] ?? 0) + 1;
        }
      }

      return DashboardStatsModel(
        totalBalance: totalBalance,
        periodIncome: periodIncome,
        activeAlerts: activeAlerts,
        isServiceActive: isServiceActive,
        dailyIncome: dailyIncome,
        appDistribution: appDistribution,
      );
    } catch (e) {
      debugPrint('Error calculating stats: $e');
      return DashboardStatsModel.empty();
    }
  }



  @override
  Future<bool> toggleService(bool isEnabled) async {
    try {
      await settingsBox.put(_serviceStatusKey, isEnabled);
      return isEnabled;
    } catch (e) {
      throw CacheException();
    }
  }

  @override
  Future<bool> getServiceStatus() async {
    try {
      return settingsBox.get(_serviceStatusKey, defaultValue: true) ?? true;
    } catch (e) {
      throw CacheException();
    }
  }

  @override
  Future<bool> isServiceEnabled() => getServiceStatus();

  @override
  Future<void> cacheServiceStatus(bool value) => toggleService(value);
}
