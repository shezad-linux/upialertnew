import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:notification_listener_service/notification_listener_service.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/payment_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../models/payment_notification_model.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  final StreamController<PaymentNotification> _controller = StreamController.broadcast();

  NotificationRepositoryImpl() {
    NotificationListenerService.notificationsStream.listen((event) {
      _controller.add(PaymentNotificationModel.fromEvent(event));
    });
  }

  @override
  Stream<PaymentNotification> get notificationStream => _controller.stream;

  @override
  Future<Either<Failure, bool>> startListening() async {
    try {
      // The package doesn't have a start method, it just streams.
      // But we might need to check permissions here.
      final bool hasPermission = await NotificationListenerService.isPermissionGranted();
      if (!hasPermission) {
        return const Left(GeneralFailure('Permission not granted'));
      }
      return const Right(true);
    } catch (e) {
      return Left(GeneralFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> stopListening() async {
    // We can't really stop the service from here easily without platform channels
    // but we can stop listening to the stream.
    return const Right(true);
  }

  @override
  Future<Either<Failure, bool>> isListening() async {
    return const Right(true); // Placeholder
  }

  @override
  Future<Either<Failure, bool>> requestPermissions() async {
    try {
      final bool granted = await NotificationListenerService.requestPermission();
      return Right(granted);
    } catch (e) {
      return Left(GeneralFailure(e.toString()));
    }
  }
}
