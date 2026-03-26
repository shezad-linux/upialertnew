import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/notification_repository.dart';

class StopListenerService {
  final NotificationRepository repository;

  StopListenerService(this.repository);

  Future<Either<Failure, bool>> call() async {
    return await repository.stopListening();
  }
}
