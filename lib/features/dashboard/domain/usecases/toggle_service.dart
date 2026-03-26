import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/dashboard_repository.dart';

class ToggleService {
  final DashboardRepository repository;

  ToggleService(this.repository);

  Future<Either<Failure, bool>> call(bool isEnabled) async {
    return await repository.toggleService(isEnabled);
  }
}
