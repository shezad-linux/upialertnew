import 'package:dartz/dartz.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/dashboard_stats.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../datasources/stats_local_datasource.dart';
import '../../../../features/transactions/domain/repositories/transaction_repository.dart';
import '../../../../core/services/notification_listener/notification_listener_service.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  final StatsLocalDataSource localDataSource;
  final TransactionRepository transactionRepository;

  DashboardRepositoryImpl({
    required this.localDataSource,
    required this.transactionRepository,
  });

  @override
  @override
  Future<Either<Failure, DashboardStats>> getStats(String period) async {
    try {
      final stats = await localDataSource.getStats(period);
      return Right(stats);
    } on CacheException {
      return const Left(CacheFailure('Failed to load dashboard stats'));
    }
  }

  @override
  Future<Either<Failure, bool>> toggleService(bool value) async {
    try {
      // Import at top: import '../../../../core/services/notification_listener/notification_listener_service.dart';
      // Import: import '../../../../core/services/sms_listener/sms_listener_service.dart';
      if (value) {
        // Cache status first
        await localDataSource.cacheServiceStatus(true);
        
        // Start the notification service
        final started = await NotificationListenerService.startService();
        if (!started) {
          await localDataSource.cacheServiceStatus(false);
          return const Left(CacheFailure('Failed to start notification service'));
        }
        
        return const Right(true);
      } else {
        // Cache status first
        await localDataSource.cacheServiceStatus(false);
        
        // Stop the notification service
        final stopped = await NotificationListenerService.stopService();
        
        if (stopped) {
          return const Right(false);
        } else {
          return const Left(CacheFailure('Failed to stop notification service'));
        }
      }
    } on CacheException {
      return const Left(CacheFailure('Failed to toggle service'));
    } catch (e) {
      return Left(CacheFailure('Error toggling service: $e'));
    }
  }
  
  Future<Either<Failure, bool>> checkServiceStatus() async {
     try {
      final isEnabled = await localDataSource.isServiceEnabled();
      return Right(isEnabled);
    } on CacheException {
      return const Left(CacheFailure('Failed to check service status'));
    }
  }

  @override
  Future<Either<Failure, bool>> getServiceStatus() => checkServiceStatus();
}
