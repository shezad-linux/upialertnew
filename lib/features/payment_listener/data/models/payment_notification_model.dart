import '../../domain/entities/payment_notification.dart';

class PaymentNotificationModel extends PaymentNotification {
  const PaymentNotificationModel({
    required super.packageName,
    required super.title,
    required super.content,
    required super.timestamp,
  });

  factory PaymentNotificationModel.fromEvent(dynamic event) {
    // Assuming event has title, content, packageName
    // Adjust based on actual package API
    return PaymentNotificationModel(
      packageName: event.packageName ?? '',
      title: event.title ?? '',
      content: event.content ?? '',
      timestamp: DateTime.now(),
    );
  }
}
