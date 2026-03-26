import 'package:hive/hive.dart';
import '../../domain/entities/transaction.dart';

part 'transaction_model.g.dart';

@HiveType(typeId: 0)
class TransactionModel extends Transaction {
  @HiveField(0)
  @override
  final String id;
  
  @HiveField(1)
  @override
  final String appName;
  
  @HiveField(2)
  @override
  final double amount;
  
  @HiveField(3)
  final String timestampIso;
  
  @HiveField(4)
  final int statusIndex;
  
  @HiveField(5)
  @override
  final String? senderName;
  
  @HiveField(6)
  @override
  final String? upiId;
  
  @HiveField(7)
  final String? dedupeHash;

  TransactionModel({
    required this.id,
    required this.appName,
    required this.amount,
    required this.timestampIso,
    required this.statusIndex,
    this.senderName,
    this.upiId,
    this.dedupeHash,
  }) : super(
          id: id,
          appName: appName,
          amount: amount,
          timestamp: DateTime.parse(timestampIso),
          status: TransactionStatus.values[statusIndex],
          senderName: senderName,
          upiId: upiId,
        );
  
  // Helper factory for easier creation
  factory TransactionModel.create({
    required String id,
    required String appName,
    required double amount,
    required DateTime timestamp,
    required TransactionStatus status,
    String? senderName,
    String? upiId,
    String? dedupeHash,
  }) {
    return TransactionModel(
      id: id,
      appName: appName,
      amount: amount,
      timestampIso: timestamp.toIso8601String(),
      statusIndex: status.index,
      senderName: senderName,
      upiId: upiId,
      dedupeHash: dedupeHash,
    );
  }

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String,
      appName: json['appName'] as String,
      amount: (json['amount'] as num).toDouble(),
      timestampIso: json['timestamp'] as String,
      statusIndex: json['status'] as int,
      senderName: json['senderName'] as String?,
      upiId: json['upiId'] as String?,
      dedupeHash: json['dedupeHash'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'appName': appName,
      'amount': amount,
      'timestamp': timestampIso,
      'status': statusIndex,
      'senderName': senderName,
      'upiId': upiId,
      'dedupeHash': dedupeHash,
    };
  }

  factory TransactionModel.fromEntity(Transaction transaction) {
    return TransactionModel.create(
      id: transaction.id,
      appName: transaction.appName,
      amount: transaction.amount,
      timestamp: transaction.timestamp,
      status: transaction.status,
      senderName: transaction.senderName,
      upiId: transaction.upiId,
    );
  }
}
