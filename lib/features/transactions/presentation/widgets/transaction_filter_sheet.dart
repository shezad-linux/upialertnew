import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../config/theme/colors.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/transaction_filters.dart';
import '../bloc/transactions_bloc.dart';
import '../bloc/transactions_event.dart';

class TransactionFilterSheet extends StatefulWidget {
  final DateTime? currentStartDate;
  final DateTime? currentEndDate;
  final TransactionStatus? currentStatus;

  const TransactionFilterSheet({
    super.key,
    this.currentStartDate,
    this.currentEndDate,
    this.currentStatus,
  });

  @override
  State<TransactionFilterSheet> createState() => _TransactionFilterSheetState();
}

class _TransactionFilterSheetState extends State<TransactionFilterSheet> {
  DateTime? startDate;
  DateTime? endDate;
  TransactionStatus? selectedStatus;
  
  @override
  void initState() {
    super.initState();
    startDate = widget.currentStartDate;
    endDate = widget.currentEndDate;
    selectedStatus = widget.currentStatus;
  }

  Future<void> _selectStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        startDate = DateTime(picked.year, picked.month, picked.day, 0, 0, 0);
      });
    }
  }

  Future<void> _selectEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: endDate ?? DateTime.now(),
      firstDate: startDate ?? DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        endDate = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
      });
    }
  }

  void _clearFilters() {
    setState(() {
      startDate = null;
      endDate = null;
      selectedStatus = null;
    });
  }

  void _applyFilters() {
    final filters = TransactionFilters(
      dateRange: (startDate != null && endDate != null)
          ? DateTimeRange(start: startDate!, end: endDate!)
          : null,
    );
    
    context.read<TransactionsBloc>().add(
          LoadTransactions(filters: filters),
        );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Filter Transactions',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Date Range Section
          const Text(
            'Date Range',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _selectStartDate,
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text(
                    startDate != null
                        ? '${startDate!.day}/${startDate!.month}/${startDate!.year}'
                        : 'Start Date',
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _selectEndDate,
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text(
                    endDate != null
                        ? '${endDate!.day}/${endDate!.month}/${endDate!.year}'
                        : 'End Date',
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Quick Date Filters
          const Text(
            'Quick Filters',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildQuickFilterChip('Today', () {
                final now = DateTime.now();
                setState(() {
                  startDate = DateTime(now.year, now.month, now.day, 0, 0, 0);
                  endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
                });
              }),
              _buildQuickFilterChip('Last 7 Days', () {
                final now = DateTime.now();
                setState(() {
                  startDate = now.subtract(const Duration(days: 7));
                  endDate = now;
                });
              }),
              _buildQuickFilterChip('Last 30 Days', () {
                final now = DateTime.now();
                setState(() {
                  startDate = now.subtract(const Duration(days: 30));
                  endDate = now;
                });
              }),
              _buildQuickFilterChip('This Month', () {
                final now = DateTime.now();
                setState(() {
                  startDate = DateTime(now.year, now.month, 1);
                  endDate = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
                });
              }),
            ],
          ),
          const SizedBox(height: 24),

          // Status Filter
          const Text(
            'Transaction Status',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildStatusChip('All', null),
              _buildStatusChip('Success', TransactionStatus.success),
              _buildStatusChip('Pending', TransactionStatus.pending),
              _buildStatusChip('Failed', TransactionStatus.failed),
            ],
          ),
          const SizedBox(height: 32),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _clearFilters,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                  ),
                  child: const Text('Clear All'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _applyFilters,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Apply Filters'),
                ),
              ),
            ],
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
        ],
      ),
    );
  }

  Widget _buildQuickFilterChip(String label, VoidCallback onTap) {
    return ActionChip(
      label: Text(label),
      onPressed: onTap,
      backgroundColor: Colors.grey[100],
      side: BorderSide(color: Colors.grey[300]!),
    );
  }

  Widget _buildStatusChip(String label, TransactionStatus? status) {
    final isSelected = selectedStatus == status;
    Color chipColor;
    Color textColor;

    if (isSelected) {
      switch (status) {
        case TransactionStatus.success:
          chipColor = AppColors.success;
          textColor = Colors.white;
          break;
        case TransactionStatus.pending:
          chipColor = AppColors.warning;
          textColor = Colors.white;
          break;
        case TransactionStatus.failed:
          chipColor = AppColors.error;
          textColor = Colors.white;
          break;
        default:
          chipColor = AppColors.primary;
          textColor = Colors.white;
      }
    } else {
      chipColor = Colors.grey[100]!;
      textColor = Colors.black87;
    }

    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          selectedStatus = selected ? status : null;
        });
      },
      backgroundColor: chipColor,
      selectedColor: chipColor,
      labelStyle: TextStyle(color: textColor),
      checkmarkColor: textColor,
    );
  }
}
