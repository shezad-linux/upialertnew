import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import '../../features/transactions/data/models/transaction_model.dart';
import '../../features/transactions/domain/entities/transaction.dart';

class DataSeeder {
  static Future<void> seedTransactions() async {
    final box = Hive.box('transactions');
    
    if (box.isNotEmpty) return; // Don't seed if data exists

    final random = Random();
    final apps = ['GPay', 'PhonePe', 'Paytm', 'Amazon Pay', 'BHIM'];
    final senders = [
      'Rahul Kumar',
      'Amit Singh',
      'Priya Sharma',
      'Vijay Patel',
      'Sneha Reddy',
      'Arjun Mehta',
      'Kavita Desai',
      'Rohan Gupta',
      'Anjali Verma',
      'Karan Shah',
      'Shop Payment',
      'Tea Stall',
      'Restaurant',
      'Grocery Store',
      'Cab Driver',
    ];

    final List<TransactionModel> dummyTransactions = [];
    final now = DateTime.now();

    // Create 15 transactions with varied timestamps
    // First 5 transactions are from TODAY (within last 12 hours)
    // Next 5 are from YESTERDAY
    // Last 5 are from last week
    for (int i = 0; i < 15; i++) {
      final app = apps[random.nextInt(apps.length)];
      final sender = senders[random.nextInt(senders.length)];
      final amount = [50.0, 100.0, 150.0, 200.0, 500.0, 1000.0, 1500.0, 2000.0][random.nextInt(8)];
      final status = i < 13 ? TransactionStatus.success : 
                     (i == 13 ? TransactionStatus.pending : TransactionStatus.failed);
      
      // Smart timestamp distribution
      DateTime timestamp;
      if (i < 5) {
        // TODAY - within last 12 hours
        final minutesAgo = i * 120 + random.nextInt(60); // 0-2 hours, 2-4 hours, etc.
        timestamp = now.subtract(Duration(minutes: minutesAgo));
      } else if (i < 10) {
        // YESTERDAY - 24-48 hours ago
        final hoursAgo = 24 + (i - 5) * 4 + random.nextInt(4);
        timestamp = now.subtract(Duration(hours: hoursAgo));
      } else {
        // LAST WEEK - 2-7 days ago
        final daysAgo = 2 + (i - 10);
        final hoursOffset = random.nextInt(24);
        timestamp = now.subtract(Duration(days: daysAgo, hours: hoursOffset));
      }
      
      dummyTransactions.add(TransactionModel.create(
        id: (i + 1).toString(),
        appName: app,
        amount: amount,
        timestamp: timestamp,
        status: status,
        senderName: sender,
        upiId: '${sender.split(' ')[0].toLowerCase()}@${app.toLowerCase().replaceAll(' ', '')}',
      ));
    }

    for (var t in dummyTransactions) {
      await box.put(t.id, t);
    }
    
    debugPrint('✅ Seeded ${dummyTransactions.length} transactions');
    debugPrint('   - 5 from TODAY');
    debugPrint('   - 5 from YESTERDAY');
    debugPrint('   - 5 from LAST WEEK');
  }
}
