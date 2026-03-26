import 'package:flutter/material.dart';
import '../../domain/entities/transaction_filters.dart';

class FilterBottomSheet extends StatefulWidget {
  final TransactionFilters currentFilters;
  final Function(TransactionFilters) onApply;

  const FilterBottomSheet({
    super.key,
    required this.currentFilters,
    required this.onApply,
  });

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late TransactionFilters _filters;
  final TextEditingController _minAmountController = TextEditingController();
  final TextEditingController _maxAmountController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filters = widget.currentFilters;
    if (_filters.minAmount != null) {
      _minAmountController.text = _filters.minAmount!.toStringAsFixed(0);
    }
    if (_filters.maxAmount != null) {
      _maxAmountController.text = _filters.maxAmount!.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _minAmountController.dispose();
    _maxAmountController.dispose();
    super.dispose();
  }

  void _updateDateRange(DateTimeRange? range) {
    setState(() {
      _filters = TransactionFilters(
        searchQuery: _filters.searchQuery,
        dateRange: range,
        minAmount: _filters.minAmount,
        maxAmount: _filters.maxAmount,
        appName: _filters.appName,
        sortBy: _filters.sortBy,
      );
    });
  }

  void _updateAppName(String? appName) {
    setState(() {
      _filters = TransactionFilters(
        searchQuery: _filters.searchQuery,
        dateRange: _filters.dateRange,
        minAmount: _filters.minAmount,
        maxAmount: _filters.maxAmount,
        appName: appName,
        sortBy: _filters.sortBy,
      );
    });
  }

  void _updateSort(SortOption sort) {
    setState(() {
      _filters = TransactionFilters(
        searchQuery: _filters.searchQuery,
        dateRange: _filters.dateRange,
        minAmount: _filters.minAmount,
        maxAmount: _filters.maxAmount,
        appName: _filters.appName,
        sortBy: sort,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final weekStart = now.subtract(Duration(days: now.weekday - 1));

    return Container(
      padding: const EdgeInsets.all(16),
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Filter Transactions',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(),
          Expanded(
            child: ListView(
              children: [
                _buildSectionTitle('Date Range'),
                Wrap(
                  spacing: 8,
                  children: [
                    _buildDateChip('All Time', null),
                    _buildDateChip('Today', DateTimeRange(start: todayStart, end: todayEnd)),
                    _buildDateChip('This Week', DateTimeRange(start: weekStart, end: now)),
                    ActionChip(
                      label: const Text('Custom'),
                      onPressed: () async {
                        final picked = await showDateRangePicker(
                          context: context,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                          initialDateRange: _filters.dateRange,
                        );
                        if (picked != null) {
                          _updateDateRange(picked);
                        }
                      },
                      backgroundColor: _filters.dateRange != null && !_isPredefinedRange(_filters.dateRange!, todayStart, weekStart) 
                          ? Theme.of(context).primaryColor.withValues(alpha: 0.1) 
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSectionTitle('Amount Range'),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _minAmountController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Min Amount',
                          prefixText: '₹',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (val) {
                          setState(() {
                            _filters = TransactionFilters(
                              searchQuery: _filters.searchQuery,
                              dateRange: _filters.dateRange,
                              minAmount: double.tryParse(val),
                              maxAmount: _filters.maxAmount,
                              appName: _filters.appName,
                              sortBy: _filters.sortBy,
                            );
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextField(
                        controller: _maxAmountController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Max Amount',
                          prefixText: '₹',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (val) {
                          setState(() {
                            _filters = TransactionFilters(
                              searchQuery: _filters.searchQuery,
                              dateRange: _filters.dateRange,
                              minAmount: _filters.minAmount,
                              maxAmount: double.tryParse(val),
                              appName: _filters.appName,
                              sortBy: _filters.sortBy,
                            );
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSectionTitle('UPI App'),
                Wrap(
                  spacing: 8,
                  children: [
                    _buildAppChip('All', null),
                    _buildAppChip('GPay', 'GPay'),
                    _buildAppChip('PhonePe', 'PhonePe'),
                    _buildAppChip('Paytm', 'Paytm'),
                    _buildAppChip('Amazon Pay', 'Amazon Pay'),
                    _buildAppChip('BHIM', 'BHIM'),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSectionTitle('Sort By'),
                Wrap(
                  spacing: 8,
                  children: [
                    _buildSortChip('Recent First', SortOption.recentFirst),
                    _buildSortChip('Oldest First', SortOption.oldestFirst),
                    _buildSortChip('Amount: High to Low', SortOption.amountHighToLow),
                    _buildSortChip('Amount: Low to High', SortOption.amountLowToHigh),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _filters = const TransactionFilters();
                      _minAmountController.clear();
                      _maxAmountController.clear();
                    });
                  },
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    widget.onApply(_filters);
                    Navigator.pop(context);
                  },
                  child: const Text('Apply Filters'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildDateChip(String label, DateTimeRange? range) {
    final isSelected = range == null 
        ? _filters.dateRange == null 
        : _filters.dateRange != null && 
          _filters.dateRange!.start.year == range.start.year &&
          _filters.dateRange!.start.month == range.start.month &&
          _filters.dateRange!.start.day == range.start.day;

    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          _updateDateRange(range);
        }
      },
    );
  }

  bool _isPredefinedRange(DateTimeRange range, DateTime todayStart, DateTime weekStart) {
    if (range.start.year == todayStart.year && range.start.month == todayStart.month && range.start.day == todayStart.day) {
      return true;
    }
    if (range.start.year == weekStart.year && range.start.month == weekStart.month && range.start.day == weekStart.day) {
      return true;
    }
    return false;
  }

  Widget _buildAppChip(String label, String? appName) {
    final isSelected = _filters.appName == appName;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          _updateAppName(appName);
        }
      },
    );
  }

  Widget _buildSortChip(String label, SortOption option) {
    final isSelected = _filters.sortBy == option;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          _updateSort(option);
        }
      },
    );
  }
}
