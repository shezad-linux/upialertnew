import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/notification_repository.dart';

class StartListenerService {
  final NotificationRepository repository;

  StartListenerService(this.repository);

  Future<Either<Failure, bool>> call() async {
    return await repository.startListening();
  }
}
