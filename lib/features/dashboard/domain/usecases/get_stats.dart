import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/dashboard_stats.dart';
import '../repositories/dashboard_repository.dart';

class GetStats {
  final DashboardRepository repository;

  GetStats(this.repository);

  Future<Either<Failure, DashboardStats>> call(String period) async {
    return await repository.getStats(period);
  }
}
