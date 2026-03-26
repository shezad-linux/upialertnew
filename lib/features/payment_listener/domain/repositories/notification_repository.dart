import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/payment_notification.dart';

abstract class NotificationRepository {
  Future<Either<Failure, bool>> startListening();
  Future<Either<Failure, bool>> stopListening();
  Future<Either<Failure, bool>> isListening();
  Stream<PaymentNotification> get notificationStream;
  Future<Either<Failure, bool>> requestPermissions();
}
