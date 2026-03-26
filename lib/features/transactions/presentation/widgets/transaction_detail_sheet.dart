import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../config/theme/colors.dart';
import '../../../../config/theme/text_styles.dart';
import '../../domain/entities/transaction.dart';

class TransactionDetailSheet extends StatelessWidget {
  final Transaction transaction;

  const TransactionDetailSheet({super.key, required this.transaction});

  static void show(BuildContext context, Transaction transaction) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TransactionDetailSheet(transaction: transaction),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fullDateFormat = DateFormat('dd MMMM yyyy, hh:mm:ss a');
    final hasUpiId = transaction.upiId?.isNotEmpty == true;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      margin: const EdgeInsets.only(top: 100), // Prevent filling whole screen
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),

          // Icon and App Name
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Center(
              child: Text(
                transaction.appName[0].toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 32,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            transaction.appName,
            style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Text(
            '₹${transaction.amount.toStringAsFixed(2)}',
            style: AppTextStyles.heading1.copyWith(
              color: transaction.status == TransactionStatus.success
                  ? AppColors.success
                  : AppColors.textPrimary,
              fontSize: 40,
            ),
          ),
          const SizedBox(height: 8),
          _buildStatusChip(transaction.status),

          const SizedBox(height: 32),
          const Divider(height: 1),
          const SizedBox(height: 24),

          // Details List
          _buildDetailRow('Sender', transaction.senderName ?? '-'),
          if (hasUpiId) _buildDetailRow('UPI ID', transaction.upiId!),
          _buildDetailRow('Date & Time', fullDateFormat.format(transaction.timestamp)),
          _buildDetailRow('Transaction ID', transaction.id),

          const SizedBox(height: 40),

          // Actions
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                  label: const Text('Close'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: BorderSide(color: AppColors.divider, width: 2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _shareTransaction(transaction),
                  icon: const Icon(Icons.share_rounded, color: Colors.white, size: 20),
                  label: const Text('Share Receipt', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildStatusChip(TransactionStatus status) {
    Color color;
    String label;
    IconData icon;

    switch (status) {
      case TransactionStatus.success:
        color = AppColors.success;
        label = 'Payment Successful';
        icon = Icons.check_circle_rounded;
        break;
      case TransactionStatus.pending:
        color = AppColors.warning;
        label = 'Payment Pending';
        icon = Icons.access_time_filled_rounded;
        break;
      case TransactionStatus.failed:
        color = AppColors.error;
        label = 'Payment Failed';
        icon = Icons.error_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w700, fontSize: 14),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  void _shareTransaction(Transaction transaction) {
    final text = '''
UPI Payment Receipt
-------------------
Amount: ₹${transaction.amount.toStringAsFixed(2)}
Sender: ${transaction.senderName ?? 'N/A'}
App: ${transaction.appName}
Date: ${DateFormat('dd MMM yyyy, hh:mm a').format(transaction.timestamp)}
Ref ID: ${transaction.id}
Status: ${transaction.status.name.toUpperCase()}

Shared via UPI Alert App
''';
    Share.share(text, subject: 'Payment Receipt');
  }
}
