import 'dart:async';
import 'package:flutter/material.dart';
import 'notification_listener/notification_listener_service.dart';
import 'permission_manager.dart';

/// Monitors the health of the notification listener service
class ServiceHealthMonitor {
  static final ServiceHealthMonitor _instance = ServiceHealthMonitor._internal();
  factory ServiceHealthMonitor() => _instance;
  ServiceHealthMonitor._internal();
  
  Timer? _healthCheckTimer;
  final StreamController<ServiceHealth> _healthController =
      StreamController<ServiceHealth>.broadcast();
  
  Stream<ServiceHealth> get healthStream => _healthController.stream;
  ServiceHealth? _lastHealth;
  
  /// Start monitoring service health
  void startMonitoring({Duration interval = const Duration(seconds: 30)}) {
    stopMonitoring(); // Stop any existing timer
    
    // Initial check
    _performHealthCheck();
    
    // Periodic checks
    _healthCheckTimer = Timer.periodic(interval, (_) {
      _performHealthCheck();
    });
    
    debugPrint('✅ Service health monitoring started');
  }
  
  /// Stop monitoring
  void stopMonitoring() {
    _healthCheckTimer?.cancel();
    _healthCheckTimer = null;
    debugPrint('🛑 Service health monitoring stopped');
  }
  
  /// Perform a health check
  Future<ServiceHealth> _performHealthCheck() async {
    try {
      final isRunning = await NotificationListenerService.isRunning();
      final hasNotificationPermission = await PermissionManager.hasNotificationPermission();
      final hasBatteryExemption = await PermissionManager.isBatteryOptimizationDisabled();
      
      final health = ServiceHealth(
        isServiceRunning: isRunning,
        hasNotificationPermission: hasNotificationPermission,
        hasBatteryOptimizationDisabled: hasBatteryExemption,
        lastChecked: DateTime.now(),
      );
      
      _lastHealth = health;
      _healthController.add(health);
      
      // Auto-restart if service stopped but permissions are OK
      if (!isRunning && hasNotificationPermission && hasBatteryExemption) {
        debugPrint('⚠️ Service stopped but permissions OK, attempting restart...');
        await _attemptRestart();
      }
      
      return health;
      
    } catch (e) {
      debugPrint('❌ Health check failed: $e');
      final health = ServiceHealth.unhealthy();
      _lastHealth = health;
      _healthController.add(health);
      return health;
    }
  }
  
  /// Attempt to restart the service
  Future<bool> _attemptRestart() async {
    try {
      final started = await NotificationListenerService.startService();
      if (started) {
        debugPrint('✅ Service restarted successfully');
        return true;
      } else {
        debugPrint('⚠️ Service restart returned false');
        return false;
      }
    } catch (e) {
      debugPrint('❌ Service restart failed: $e');
      return false;
    }
  }
  
  /// Get current health status
  Future<ServiceHealth> getCurrentHealth() async {
    return await _performHealthCheck();
  }
  
  /// Get last known health status
  ServiceHealth? get lastHealth => _lastHealth;
  
  /// Dispose resources
  void dispose() {
    stopMonitoring();
    _healthController.close();
  }
}

/// Service health status
class ServiceHealth {
  final bool isServiceRunning;
  final bool hasNotificationPermission;
  final bool hasBatteryOptimizationDisabled;
  final DateTime lastChecked;
  
  const ServiceHealth({
    required this.isServiceRunning,
    required this.hasNotificationPermission,
    required this.hasBatteryOptimizationDisabled,
    required this.lastChecked,
  });
  
  factory ServiceHealth.unhealthy() {
    return ServiceHealth(
      isServiceRunning: false,
      hasNotificationPermission: false,
      hasBatteryOptimizationDisabled: false,
      lastChecked: DateTime.now(),
    );
  }
  
  /// Check if service is healthy
  bool get isHealthy =>
      isServiceRunning &&
      hasNotificationPermission &&
      hasBatteryOptimizationDisabled;
  
  /// Get health status
  HealthStatus get status {
    if (isHealthy) {
      return HealthStatus.healthy;
    } else if (isServiceRunning && hasNotificationPermission) {
      return HealthStatus.warning; // Missing battery exemption
    } else if (!isServiceRunning && hasNotificationPermission) {
      return HealthStatus.warning; // Service stopped
    } else {
      return HealthStatus.critical; // Missing permissions
    }
  }
  
  /// Get status message
  String get statusMessage {
    if (isHealthy) {
      return 'Service is running normally';
    }
    
    final issues = <String>[];
    if (!isServiceRunning) {
      issues.add('Service is not running');
    }
    if (!hasNotificationPermission) {
      issues.add('Notification permission not granted');
    }
    if (!hasBatteryOptimizationDisabled) {
      issues.add('Battery optimization not disabled');
    }
    
    return issues.join(', ');
  }
  
  /// Get status color
  Color get statusColor {
    switch (status) {
      case HealthStatus.healthy:
        return Colors.green;
      case HealthStatus.warning:
        return Colors.orange;
      case HealthStatus.critical:
        return Colors.red;
    }
  }
  
  /// Get status icon
  IconData get statusIcon {
    switch (status) {
      case HealthStatus.healthy:
        return Icons.check_circle;
      case HealthStatus.warning:
        return Icons.warning;
      case HealthStatus.critical:
        return Icons.error;
    }
  }
}

/// Health status enum
enum HealthStatus {
  healthy,
  warning,
  critical,
}
