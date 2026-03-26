import 'package:equatable/equatable.dart';

class PaymentNotification extends Equatable {
  final String packageName;
  final String title;
  final String content;
  final DateTime timestamp;

  const PaymentNotification({
    required this.packageName,
    required this.title,
    required this.content,
    required this.timestamp,
  });

  @override
  List<Object> get props => [packageName, title, content, timestamp];
}
