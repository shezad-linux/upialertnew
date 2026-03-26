import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ad_manager.dart';

/// Date range for performance reports
class DateRange {
  final DateTime start;
  final DateTime end;

  const DateRange({
    required this.start,
    required this.end,
  });

  factory DateRange.today() {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    return DateRange(start: startOfDay, end: now);
  }

  factory DateRange.last7Days() {
    final now = DateTime.now();
    final sevenDaysAgo = now.subtract(const Duration(days: 7));
    return DateRange(start: sevenDaysAgo, end: now);
  }

  factory DateRange.last30Days() {
    final now = DateTime.now();
    final thirtyDaysAgo = now.subtract(const Duration(days: 30));
    return DateRange(start: thirtyDaysAgo, end: now);
  }
}

/// Ad performance metrics model
class AdPerformanceMetrics {
  final String adUnitId;
  final AdType type;
  final AdPlacement? placement;
  final int impressions;
  final int clicks;
  final int failures;
  final double revenue;
  final double fillRate;
  final Duration averageViewTime;
  final DateTime lastUpdated;

  const AdPerformanceMetrics({
    required this.adUnitId,
    required this.type,
    this.placement,
    required this.impressions,
    required this.clicks,
    required this.failures,
    required this.revenue,
    required this.fillRate,
    required this.averageViewTime,
    required this.lastUpdated,
  });

  /// Click-through rate
  double get ctr {
    if (impressions == 0) return 0.0;
    return clicks / impressions;
  }

  /// Success rate (successful loads vs failures)
  double get successRate {
    final totalAttempts = impressions + failures;
    if (totalAttempts == 0) return 0.0;
    return impressions / totalAttempts;
  }

  /// Revenue per impression
  double get rpm {
    if (impressions == 0) return 0.0;
    return (revenue / impressions) * 1000; // Revenue per 1000 impressions
  }

  AdPerformanceMetrics copyWith({
    String? adUnitId,
    AdType? type,
    AdPlacement? placement,
    int? impressions,
    int? clicks,
    int? failures,
    double? revenue,
    double? fillRate,
    Duration? averageViewTime,
    DateTime? lastUpdated,
  }) {
    return AdPerformanceMetrics(
      adUnitId: adUnitId ?? this.adUnitId,
      type: type ?? this.type,
      placement: placement ?? this.placement,
      impressions: impressions ?? this.impressions,
      clicks: clicks ?? this.clicks,
      failures: failures ?? this.failures,
      revenue: revenue ?? this.revenue,
      fillRate: fillRate ?? this.fillRate,
      averageViewTime: averageViewTime ?? this.averageViewTime,
      lastUpdated: lastUpdated ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'adUnitId': adUnitId,
      'type': type.index,
      'placement': placement?.index,
      'impressions': impressions,
      'clicks': clicks,
      'failures': failures,
      'revenue': revenue,
      'fillRate': fillRate,
      'averageViewTime': averageViewTime.inMilliseconds,
      'lastUpdated': lastUpdated.toIso8601String(),
    };
  }

  factory AdPerformanceMetrics.fromJson(Map<String, dynamic> json) {
    return AdPerformanceMetrics(
      adUnitId: json['adUnitId'] as String,
      type: AdType.values[json['type'] as int],
      placement: json['placement'] != null ? AdPlacement.values[json['placement'] as int] : null,
      impressions: json['impressions'] as int? ?? 0,
      clicks: json['clicks'] as int? ?? 0,
      failures: json['failures'] as int? ?? 0,
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0.0,
      fillRate: (json['fillRate'] as num?)?.toDouble() ?? 0.0,
      averageViewTime: Duration(milliseconds: json['averageViewTime'] as int? ?? 0),
      lastUpdated: DateTime.tryParse(json['lastUpdated'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

/// Performance report containing aggregated metrics
class PerformanceReport {
  final DateRange dateRange;
  final Map<AdType, AdPerformanceMetrics> metricsByType;
  final Map<AdPlacement, AdPerformanceMetrics> metricsByPlacement;
  final double totalRevenue;
  final int totalImpressions;
  final int totalClicks;
  final double overallCtr;
  final double overallFillRate;
  final Duration totalSessionTime;
  final int activeUsers;
  final Map<String, dynamic> abTestResults;

  const PerformanceReport({
    required this.dateRange,
    required this.metricsByType,
    required this.metricsByPlacement,
    required this.totalRevenue,
    required this.totalImpressions,
    required this.totalClicks,
    required this.overallCtr,
    required this.overallFillRate,
    required this.totalSessionTime,
    required this.activeUsers,
    required this.abTestResults,
  });

  /// Revenue per user
  double get revenuePerUser {
    if (activeUsers == 0) return 0.0;
    return totalRevenue / activeUsers;
  }

  /// Revenue per session
  double get revenuePerSession {
    if (totalSessionTime.inHours == 0) return 0.0;
    return totalRevenue / totalSessionTime.inHours;
  }
}

/// A/B test configuration
class ABTestConfig {
  final String testId;
  final String name;
  final String description;
  final Map<String, dynamic> variantA;
  final Map<String, dynamic> variantB;
  final double trafficSplit; // 0.0 to 1.0, percentage for variant A
  final DateTime startDate;
  final DateTime? endDate;
  final bool isActive;

  const ABTestConfig({
    required this.testId,
    required this.name,
    required this.description,
    required this.variantA,
    required this.variantB,
    this.trafficSplit = 0.5,
    required this.startDate,
    this.endDate,
    this.isActive = true,
  });

  Map<String, dynamic> toJson() {
    return {
      'testId': testId,
      'name': name,
      'description': description,
      'variantA': variantA,
      'variantB': variantB,
      'trafficSplit': trafficSplit,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'isActive': isActive,
    };
  }

  factory ABTestConfig.fromJson(Map<String, dynamic> json) {
    return ABTestConfig(
      testId: json['testId'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      variantA: Map<String, dynamic>.from(json['variantA'] as Map),
      variantB: Map<String, dynamic>.from(json['variantB'] as Map),
      trafficSplit: (json['trafficSplit'] as num?)?.toDouble() ?? 0.5,
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: json['endDate'] != null ? DateTime.parse(json['endDate'] as String) : null,
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}

/// Service for tracking and analyzing ad performance metrics
class PerformanceManager {
  static final PerformanceManager _instance = PerformanceManager._internal();
  factory PerformanceManager() => _instance;
  PerformanceManager._internal();

  static const String _metricsKey = 'ad_performance_metrics';
  static const String _sessionsKey = 'user_sessions';
  static const String _abTestsKey = 'ab_tests';
  static const String _revenueKey = 'ad_revenue_data';

  final Map<String, AdPerformanceMetrics> _metricsCache = {};
  final Map<String, ABTestConfig> _activeTests = {};
  final List<DateTime> _sessionStarts = [];
  Timer? _saveTimer;
  bool _isInitialized = false;

  /// Initialize the performance manager
  Future<void> initialize() async {
    if (_isInitialized) {
      debugPrint('ℹ️ PerformanceManager already initialized');
      return;
    }

    try {
      await _loadMetrics();
      await _loadABTests();
      await _loadSessionData();
      
      // Start periodic save timer
      _saveTimer = Timer.periodic(const Duration(minutes: 5), (_) => _saveMetrics());
      
      _isInitialized = true;
      debugPrint('✅ PerformanceManager initialized successfully');
    } catch (e) {
      debugPrint('❌ Failed to initialize PerformanceManager: $e');
      rethrow;
    }
  }

  /// Track ad impression
  void trackAdImpression(AdType type, AdPlacement? placement, {String? adUnitId}) {
    if (!_isInitialized) return;

    final key = _getMetricsKey(type, placement, adUnitId);
    final existing = _metricsCache[key] ?? _createDefaultMetrics(type, placement, adUnitId ?? 'unknown');
    
    _metricsCache[key] = existing.copyWith(
      impressions: existing.impressions + 1,
      lastUpdated: DateTime.now(),
    );

    debugPrint('📊 Ad impression tracked: $type at $placement');
  }

  /// Track ad click
  void trackAdClick(AdType type, AdPlacement? placement, {String? adUnitId}) {
    if (!_isInitialized) return;

    final key = _getMetricsKey(type, placement, adUnitId);
    final existing = _metricsCache[key] ?? _createDefaultMetrics(type, placement, adUnitId ?? 'unknown');
    
    _metricsCache[key] = existing.copyWith(
      clicks: existing.clicks + 1,
      lastUpdated: DateTime.now(),
    );

    debugPrint('👆 Ad click tracked: $type at $placement');
  }

  /// Track ad loading failure
  void trackAdFailure(AdType type, AdPlacement? placement, String error, {String? adUnitId}) {
    if (!_isInitialized) return;

    final key = _getMetricsKey(type, placement, adUnitId);
    final existing = _metricsCache[key] ?? _createDefaultMetrics(type, placement, adUnitId ?? 'unknown');
    
    _metricsCache[key] = existing.copyWith(
      failures: existing.failures + 1,
      lastUpdated: DateTime.now(),
    );

    debugPrint('❌ Ad failure tracked: $type at $placement - $error');
  }

  /// Track ad revenue (when available from AdMob)
  void trackAdRevenue(double revenue, AdType type, AdPlacement? placement, {String? adUnitId}) {
    if (!_isInitialized) return;

    final key = _getMetricsKey(type, placement, adUnitId);
    final existing = _metricsCache[key] ?? _createDefaultMetrics(type, placement, adUnitId ?? 'unknown');
    
    _metricsCache[key] = existing.copyWith(
      revenue: existing.revenue + revenue,
      lastUpdated: DateTime.now(),
    );

    // Also save revenue data separately for detailed tracking
    _saveRevenueData(revenue, type, placement);

    debugPrint('💰 Ad revenue tracked: \$${revenue.toStringAsFixed(4)} for $type at $placement');
  }

  /// Track user session start
  void trackSessionStart() {
    if (!_isInitialized) return;

    _sessionStarts.add(DateTime.now());
    
    // Keep only last 30 days of session data
    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    _sessionStarts.removeWhere((start) => start.isBefore(thirtyDaysAgo));

    debugPrint('📱 User session started');
  }

  /// Track user retention (session length)
  void trackUserRetention(Duration sessionLength) {
    if (!_isInitialized) return;

    // Update average session time in metrics
    // This is a simplified implementation - in production, you'd want more sophisticated tracking
    debugPrint('⏱️ Session length tracked: ${sessionLength.inMinutes} minutes');
  }

  /// Generate performance report for date range
  Future<PerformanceReport> generateReport(DateRange range) async {
    if (!_isInitialized) {
      throw StateError('PerformanceManager not initialized');
    }

    // Filter metrics by date range
    final filteredMetrics = _metricsCache.values.where((metrics) =>
        metrics.lastUpdated.isAfter(range.start) && 
        metrics.lastUpdated.isBefore(range.end)).toList();

    // Aggregate by ad type
    final metricsByType = <AdType, AdPerformanceMetrics>{};
    for (final adType in AdType.values) {
      final typeMetrics = filteredMetrics.where((m) => m.type == adType).toList();
      if (typeMetrics.isNotEmpty) {
        metricsByType[adType] = _aggregateMetrics(typeMetrics);
      }
    }

    // Aggregate by placement
    final metricsByPlacement = <AdPlacement, AdPerformanceMetrics>{};
    for (final placement in AdPlacement.values) {
      final placementMetrics = filteredMetrics.where((m) => m.placement == placement).toList();
      if (placementMetrics.isNotEmpty) {
        metricsByPlacement[placement] = _aggregateMetrics(placementMetrics);
      }
    }

    // Calculate totals
    final totalRevenue = filteredMetrics.fold(0.0, (sum, m) => sum + m.revenue);
    final totalImpressions = filteredMetrics.fold(0, (sum, m) => sum + m.impressions);
    final totalClicks = filteredMetrics.fold(0, (sum, m) => sum + m.clicks);
    final overallCtr = totalImpressions > 0 ? totalClicks / totalImpressions : 0.0;
    
    // Calculate fill rate (simplified)
    final totalFailures = filteredMetrics.fold(0, (sum, m) => sum + m.failures);
    final totalAttempts = totalImpressions + totalFailures;
    final overallFillRate = totalAttempts > 0 ? totalImpressions / totalAttempts : 0.0;

    // Count active users (sessions in date range)
    final activeSessions = _sessionStarts.where((start) =>
        start.isAfter(range.start) && start.isBefore(range.end)).length;

    // Get A/B test results
    final abTestResults = await _getABTestResults(range);

    return PerformanceReport(
      dateRange: range,
      metricsByType: metricsByType,
      metricsByPlacement: metricsByPlacement,
      totalRevenue: totalRevenue,
      totalImpressions: totalImpressions,
      totalClicks: totalClicks,
      overallCtr: overallCtr,
      overallFillRate: overallFillRate,
      totalSessionTime: Duration(hours: activeSessions), // Simplified
      activeUsers: activeSessions,
      abTestResults: abTestResults,
    );
  }

  /// Start A/B test
  void startABTest(String testId, ABTestConfig config) {
    if (!_isInitialized) return;

    _activeTests[testId] = config;
    _saveABTests();
    
    debugPrint('🧪 A/B test started: ${config.name} (${config.testId})');
  }

  /// Stop A/B test
  void stopABTest(String testId) {
    if (!_isInitialized) return;

    final test = _activeTests[testId];
    if (test != null) {
      _activeTests[testId] = ABTestConfig(
        testId: test.testId,
        name: test.name,
        description: test.description,
        variantA: test.variantA,
        variantB: test.variantB,
        trafficSplit: test.trafficSplit,
        startDate: test.startDate,
        endDate: DateTime.now(),
        isActive: false,
      );
      _saveABTests();
      debugPrint('🧪 A/B test stopped: ${test.name}');
    }
  }

  /// Get active A/B test variant for user
  String? getABTestVariant(String testId, String userId) {
    final test = _activeTests[testId];
    if (test == null || !test.isActive) return null;

    // Simple hash-based assignment (in production, use proper randomization)
    final hash = userId.hashCode.abs();
    final assignment = (hash % 100) / 100.0;
    
    return assignment < test.trafficSplit ? 'A' : 'B';
  }

  /// Get current metrics for debugging
  Map<String, AdPerformanceMetrics> getCurrentMetrics() {
    return Map.unmodifiable(_metricsCache);
  }

  /// Create metrics key for caching
  String _getMetricsKey(AdType type, AdPlacement? placement, String? adUnitId) {
    return '${type.name}_${placement?.name ?? 'none'}_${adUnitId ?? 'unknown'}';
  }

  /// Create default metrics object
  AdPerformanceMetrics _createDefaultMetrics(AdType type, AdPlacement? placement, String adUnitId) {
    return AdPerformanceMetrics(
      adUnitId: adUnitId,
      type: type,
      placement: placement,
      impressions: 0,
      clicks: 0,
      failures: 0,
      revenue: 0.0,
      fillRate: 0.0,
      averageViewTime: Duration.zero,
      lastUpdated: DateTime.now(),
    );
  }

  /// Aggregate multiple metrics into one
  AdPerformanceMetrics _aggregateMetrics(List<AdPerformanceMetrics> metricsList) {
    if (metricsList.isEmpty) {
      throw ArgumentError('Cannot aggregate empty metrics list');
    }

    final first = metricsList.first;
    final totalImpressions = metricsList.fold(0, (sum, m) => sum + m.impressions);
    final totalClicks = metricsList.fold(0, (sum, m) => sum + m.clicks);
    final totalFailures = metricsList.fold(0, (sum, m) => sum + m.failures);
    final totalRevenue = metricsList.fold(0.0, (sum, m) => sum + m.revenue);
    
    final totalAttempts = totalImpressions + totalFailures;
    final fillRate = totalAttempts > 0 ? totalImpressions / totalAttempts : 0.0;

    return AdPerformanceMetrics(
      adUnitId: 'aggregated',
      type: first.type,
      placement: first.placement,
      impressions: totalImpressions,
      clicks: totalClicks,
      failures: totalFailures,
      revenue: totalRevenue,
      fillRate: fillRate,
      averageViewTime: Duration.zero, // Would need more sophisticated calculation
      lastUpdated: DateTime.now(),
    );
  }

  /// Load metrics from storage
  Future<void> _loadMetrics() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final metricsJson = prefs.getStringList(_metricsKey) ?? [];
      
      _metricsCache.clear();
      for (final metricJson in metricsJson) {
        try {
          final data = json.decode(metricJson) as Map<String, dynamic>;
          final metrics = AdPerformanceMetrics.fromJson(data);
          final key = _getMetricsKey(metrics.type, metrics.placement, metrics.adUnitId);
          _metricsCache[key] = metrics;
        } catch (e) {
          debugPrint('⚠️ Failed to parse metric: $e');
        }
      }
      
      debugPrint('📊 Loaded ${_metricsCache.length} performance metrics');
    } catch (e) {
      debugPrint('❌ Failed to load performance metrics: $e');
    }
  }

  /// Save metrics to storage
  Future<void> _saveMetrics() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final metricsJson = _metricsCache.values
          .map((metrics) => json.encode(metrics.toJson()))
          .toList();
      
      await prefs.setStringList(_metricsKey, metricsJson);
    } catch (e) {
      debugPrint('❌ Failed to save performance metrics: $e');
    }
  }

  /// Load A/B tests from storage
  Future<void> _loadABTests() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final testsJson = prefs.getStringList(_abTestsKey) ?? [];
      
      _activeTests.clear();
      for (final testJson in testsJson) {
        try {
          final data = json.decode(testJson) as Map<String, dynamic>;
          final test = ABTestConfig.fromJson(data);
          _activeTests[test.testId] = test;
        } catch (e) {
          debugPrint('⚠️ Failed to parse A/B test: $e');
        }
      }
      
      debugPrint('🧪 Loaded ${_activeTests.length} A/B tests');
    } catch (e) {
      debugPrint('❌ Failed to load A/B tests: $e');
    }
  }

  /// Save A/B tests to storage
  Future<void> _saveABTests() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final testsJson = _activeTests.values
          .map((test) => json.encode(test.toJson()))
          .toList();
      
      await prefs.setStringList(_abTestsKey, testsJson);
    } catch (e) {
      debugPrint('❌ Failed to save A/B tests: $e');
    }
  }

  /// Load session data from storage
  Future<void> _loadSessionData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sessionStrings = prefs.getStringList(_sessionsKey) ?? [];
      
      _sessionStarts.clear();
      for (final sessionString in sessionStrings) {
        final sessionTime = DateTime.tryParse(sessionString);
        if (sessionTime != null) {
          _sessionStarts.add(sessionTime);
        }
      }
      
      debugPrint('📱 Loaded ${_sessionStarts.length} session records');
    } catch (e) {
      debugPrint('❌ Failed to load session data: $e');
    }
  }

  /// Save session data to storage
  Future<void> _saveSessionData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sessionStrings = _sessionStarts
          .map((session) => session.toIso8601String())
          .toList();
      
      await prefs.setStringList(_sessionsKey, sessionStrings);
    } catch (e) {
      debugPrint('❌ Failed to save session data: $e');
    }
  }

  /// Save revenue data for detailed tracking
  Future<void> _saveRevenueData(double revenue, AdType type, AdPlacement? placement) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existingData = prefs.getStringList(_revenueKey) ?? [];
      
      final revenueEntry = {
        'timestamp': DateTime.now().toIso8601String(),
        'revenue': revenue,
        'type': type.name,
        'placement': placement?.name,
      };
      
      existingData.add(json.encode(revenueEntry));
      
      // Keep only last 1000 revenue entries
      if (existingData.length > 1000) {
        existingData.removeRange(0, existingData.length - 1000);
      }
      
      await prefs.setStringList(_revenueKey, existingData);
    } catch (e) {
      debugPrint('❌ Failed to save revenue data: $e');
    }
  }

  /// Get A/B test results for date range
  Future<Map<String, dynamic>> _getABTestResults(DateRange range) async {
    // Simplified A/B test results - in production, this would be more sophisticated
    final results = <String, dynamic>{};
    
    for (final test in _activeTests.values) {
      if (test.startDate.isBefore(range.end) && 
          (test.endDate == null || test.endDate!.isAfter(range.start))) {
        results[test.testId] = {
          'name': test.name,
          'variantA_performance': 'baseline',
          'variantB_performance': 'test',
          'statistical_significance': 'pending',
        };
      }
    }
    
    return results;
  }

  /// Check if service is initialized
  bool get isInitialized => _isInitialized;

  /// Dispose resources
  void dispose() {
    _saveTimer?.cancel();
    _saveMetrics();
    _saveSessionData();
    _saveABTests();
    debugPrint('🗑️ PerformanceManager disposed');
  }
}