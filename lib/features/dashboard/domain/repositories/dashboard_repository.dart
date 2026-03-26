import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/dashboard_stats.dart';

abstract class DashboardRepository {
  Future<Either<Failure, DashboardStats>> getStats(String period);
  Future<Either<Failure, bool>> toggleService(bool isEnabled);
  Future<Either<Failure, bool>> getServiceStatus();
}
