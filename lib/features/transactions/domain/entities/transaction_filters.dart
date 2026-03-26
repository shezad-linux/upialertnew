import 'package:flutter/material.dart';

enum SortOption {
  recentFirst,
  oldestFirst,
  amountHighToLow,
  amountLowToHigh,
}

class TransactionFilters {
  final String? searchQuery;
  final DateTimeRange? dateRange;
  final double? minAmount;
  final double? maxAmount;
  final String? appName; // GPay, PhonePe, etc.
  final SortOption sortBy;

  const TransactionFilters({
    this.searchQuery,
    this.dateRange,
    this.minAmount,
    this.maxAmount,
    this.appName,
    this.sortBy = SortOption.recentFirst,
  });

  // Note: To clear a filter value, pass an explicit null using the constructor
  // This copyWith only updates non-null values
  TransactionFilters copyWith({
    String? searchQuery,
    DateTimeRange? dateRange,
    double? minAmount,
    double? maxAmount,
    String? appName,
    SortOption? sortBy,
  }) {
    return TransactionFilters(
      searchQuery: searchQuery ?? this.searchQuery,
      dateRange: dateRange ?? this.dateRange,
      minAmount: minAmount ?? this.minAmount,
      maxAmount: maxAmount ?? this.maxAmount,
      appName: appName ?? this.appName,
      sortBy: sortBy ?? this.sortBy,
    );
  }

  bool get isEmpty =>
      searchQuery == null &&
      dateRange == null &&
      minAmount == null &&
      maxAmount == null &&
      appName == null &&
      sortBy == SortOption.recentFirst;
}
