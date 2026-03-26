import 'package:equatable/equatable.dart';

enum TransactionStatus { success, pending, failed }

class Transaction extends Equatable {
  final String id;
  final String appName;
  final double amount;
  final DateTime timestamp;
  final TransactionStatus status;
  final String? senderName;
  final String? upiId;

  const Transaction({
    required this.id,
    required this.appName,
    required this.amount,
    required this.timestamp,
    required this.status,
    this.senderName,
    this.upiId,
  });

  @override
  List<Object?> get props => [id, appName, amount, timestamp, status, senderName, upiId];
}
