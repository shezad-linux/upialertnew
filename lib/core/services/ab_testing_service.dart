import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'performance_manager.dart';

/// A/B test variant assignment
class VariantAssignment {
  final String testId;
  final String variant;
  final DateTime assignedAt;
  final Map<String, dynamic> config;

  const VariantAssignment({
    required this.testId,
    required this.variant,
    required this.assignedAt,
    required this.config,
  });

  Map<String, dynamic> toJson() {
    return {
      'testId': testId,
      'variant': variant,
      'assignedAt': assignedAt.toIso8601String(),
      'config': config,
    };
  }

  factory VariantAssignment.fromJson(Map<String, dynamic> json) {
    return VariantAssignment(
      testId: json['testId'] as String,
      variant: json['variant'] as String,
      assignedAt: DateTime.parse(json['assignedAt'] as String),
      config: Map<String, dynamic>.from(json['config'] as Map),
    );
  }
}

/// A/B test event for tracking
class ABTestEvent {
  final String testId;
  final String variant;
  final String eventType;
  final Map<String, dynamic> properties;
  final DateTime timestamp;

  const ABTestEvent({
    required this.testId,
    required this.variant,
    required this.eventType,
    required this.properties,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'testId': testId,
      'variant': variant,
      'eventType': eventType,
      'properties': properties,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory ABTestEvent.fromJson(Map<String, dynamic> json) {
    return ABTestEvent(
      testId: json['testId'] as String,
      variant: json['variant'] as String,
      eventType: json['eventType'] as String,
      properties: Map<String, dynamic>.from(json['properties'] as Map),
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}

/// Service for managing A/B tests and variant assignments
class ABTestingService {
  static final ABTestingService _instance = ABTestingService._internal();
  factory ABTestingService() => _instance;
  ABTestingService._internal();

  static const String _assignmentsKey = 'ab_test_assignments';
  static const String _eventsKey = 'ab_test_events';
  static const String _userIdKey = 'ab_test_user_id';

  final Map<String, VariantAssignment> _assignments = {};
  final List<ABTestEvent> _events = [];
  String? _userId;
  bool _isInitialized = false;

  /// Initialize the A/B testing service
  Future<void> initialize() async {
    if (_isInitialized) {
      debugPrint('ℹ️ ABTestingService already initialized');
      return;
    }

    try {
      await _loadUserId();
      await _loadAssignments();
      await _loadEvents();
      
      _isInitialized = true;
      debugPrint('✅ ABTestingService initialized successfully');
    } catch (e) {
      debugPrint('❌ Failed to initialize ABTestingService: $e');
      rethrow;
    }
  }

  /// Get variant for a test (assigns if not already assigned)
  String getVariant(String testId, ABTestConfig config) {
    if (!_isInitialized) {
      debugPrint('⚠️ ABTestingService not initialized, returning default variant');
      return 'A';
    }

    // Check if user is already assigned to this test
    final existingAssignment = _assignments[testId];
    if (existingAssignment != null) {
      return existingAssignment.variant;
    }

    // Check if test is active
    if (!config.isActive) {
      return 'A'; // Default to control variant
    }

    // Check if test is within date range
    final now = DateTime.now();
    if (now.isBefore(config.startDate) || 
        (config.endDate != null && now.isAfter(config.endDate!))) {
      return 'A'; // Default to control variant
    }

    // Assign variant based on traffic split
    final variant = _assignVariant(testId, config.trafficSplit);
    
    // Store assignment
    final assignment = VariantAssignment(
      testId: testId,
      variant: variant,
      assignedAt: now,
      config: variant == 'A' ? config.variantA : config.variantB,
    );
    
    _assignments[testId] = assignment;
    _saveAssignments();
    
    // Track assignment event
    trackEvent(testId, variant, 'assigned', {});
    
    debugPrint('🧪 A/B test assignment: $testId -> $variant');
    return variant;
  }

  /// Get configuration for assigned variant
  Map<String, dynamic>? getVariantConfig(String testId) {
    final assignment = _assignments[testId];
    return assignment?.config;
  }

  /// Track A/B test event
  void trackEvent(String testId, String variant, String eventType, Map<String, dynamic> properties) {
    if (!_isInitialized) return;

    final event = ABTestEvent(
      testId: testId,
      variant: variant,
      eventType: eventType,
      properties: properties,
      timestamp: DateTime.now(),
    );

    _events.add(event);
    
    // Keep only last 1000 events
    if (_events.length > 1000) {
      _events.removeRange(0, _events.length - 1000);
    }
    
    _saveEvents();
    debugPrint('📊 A/B test event: $testId/$variant -> $eventType');
  }

  /// Track conversion for A/B test
  void trackConversion(String testId, String conversionType, {double? value}) {
    final assignment = _assignments[testId];
    if (assignment == null) return;

    final properties = <String, dynamic>{
      'conversionType': conversionType,
    };
    
    if (value != null) {
      properties['value'] = value;
    }

    trackEvent(testId, assignment.variant, 'conversion', properties);
  }

  /// Get A/B test results for analysis
  Map<String, dynamic> getTestResults(String testId) {
    final testEvents = _events.where((event) => event.testId == testId).toList();
    
    final variantAEvents = testEvents.where((event) => event.variant == 'A').toList();
    final variantBEvents = testEvents.where((event) => event.variant == 'B').toList();
    
    final variantAConversions = variantAEvents.where((event) => event.eventType == 'conversion').length;
    final variantBConversions = variantBEvents.where((event) => event.eventType == 'conversion').length;
    
    final variantAAssignments = variantAEvents.where((event) => event.eventType == 'assigned').length;
    final variantBAssignments = variantBEvents.where((event) => event.eventType == 'assigned').length;
    
    final variantAConversionRate = variantAAssignments > 0 ? variantAConversions / variantAAssignments : 0.0;
    final variantBConversionRate = variantBAssignments > 0 ? variantBConversions / variantBAssignments : 0.0;
    
    return {
      'testId': testId,
      'variantA': {
        'assignments': variantAAssignments,
        'conversions': variantAConversions,
        'conversionRate': variantAConversionRate,
      },
      'variantB': {
        'assignments': variantBAssignments,
        'conversions': variantBConversions,
        'conversionRate': variantBConversionRate,
      },
      'improvement': variantAConversionRate > 0 
          ? ((variantBConversionRate - variantAConversionRate) / variantAConversionRate) * 100
          : 0.0,
      'totalEvents': testEvents.length,
    };
  }

  /// Get all active test assignments
  Map<String, VariantAssignment> getActiveAssignments() {
    return Map.unmodifiable(_assignments);
  }

  /// Clear assignment for a test (for testing purposes)
  void clearAssignment(String testId) {
    _assignments.remove(testId);
    _saveAssignments();
    debugPrint('🧪 Cleared A/B test assignment for: $testId');
  }

  /// Assign variant based on user ID and traffic split
  String _assignVariant(String testId, double trafficSplit) {
    if (_userId == null) {
      // Fallback to random assignment
      return Random().nextDouble() < trafficSplit ? 'A' : 'B';
    }

    // Use deterministic assignment based on user ID and test ID
    final combinedString = '$_userId:$testId';
    final hash = combinedString.hashCode.abs();
    final assignment = (hash % 100) / 100.0;
    
    return assignment < trafficSplit ? 'A' : 'B';
  }

  /// Load user ID from storage or generate new one
  Future<void> _loadUserId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _userId = prefs.getString(_userIdKey);
      
      if (_userId == null) {
        // Generate new user ID
        _userId = 'user_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(10000)}';
        await prefs.setString(_userIdKey, _userId!);
        debugPrint('🆔 Generated new A/B test user ID: $_userId');
      } else {
        debugPrint('🆔 Loaded A/B test user ID: $_userId');
      }
    } catch (e) {
      debugPrint('❌ Failed to load user ID: $e');
      _userId = 'fallback_${Random().nextInt(100000)}';
    }
  }

  /// Load assignments from storage
  Future<void> _loadAssignments() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final assignmentsJson = prefs.getStringList(_assignmentsKey) ?? [];
      
      _assignments.clear();
      for (final assignmentJson in assignmentsJson) {
        try {
          final data = json.decode(assignmentJson) as Map<String, dynamic>;
          final assignment = VariantAssignment.fromJson(data);
          _assignments[assignment.testId] = assignment;
        } catch (e) {
          debugPrint('⚠️ Failed to parse assignment: $e');
        }
      }
      
      debugPrint('🧪 Loaded ${_assignments.length} A/B test assignments');
    } catch (e) {
      debugPrint('❌ Failed to load assignments: $e');
    }
  }

  /// Save assignments to storage
  Future<void> _saveAssignments() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final assignmentsJson = _assignments.values
          .map((assignment) => json.encode(assignment.toJson()))
          .toList();
      
      await prefs.setStringList(_assignmentsKey, assignmentsJson);
    } catch (e) {
      debugPrint('❌ Failed to save assignments: $e');
    }
  }

  /// Load events from storage
  Future<void> _loadEvents() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final eventsJson = prefs.getStringList(_eventsKey) ?? [];
      
      _events.clear();
      for (final eventJson in eventsJson) {
        try {
          final data = json.decode(eventJson) as Map<String, dynamic>;
          final event = ABTestEvent.fromJson(data);
          _events.add(event);
        } catch (e) {
          debugPrint('⚠️ Failed to parse event: $e');
        }
      }
      
      debugPrint('📊 Loaded ${_events.length} A/B test events');
    } catch (e) {
      debugPrint('❌ Failed to load events: $e');
    }
  }

  /// Save events to storage
  Future<void> _saveEvents() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final eventsJson = _events
          .map((event) => json.encode(event.toJson()))
          .toList();
      
      await prefs.setStringList(_eventsKey, eventsJson);
    } catch (e) {
      debugPrint('❌ Failed to save events: $e');
    }
  }

  /// Check if service is initialized
  bool get isInitialized => _isInitialized;

  /// Get current user ID
  String? get userId => _userId;

  /// Dispose resources
  void dispose() {
    _saveAssignments();
    _saveEvents();
    debugPrint('🗑️ ABTestingService disposed');
  }
}