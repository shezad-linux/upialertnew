import 'package:flutter/material.dart';
import 'package:notification_listener_service/notification_listener_service.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

/// Manages all permissions required by the app
class PermissionManager {
  /// Check if notification listener permission is granted
  static Future<bool> hasNotificationPermission() async {
    try {
      return await NotificationListenerService.isPermissionGranted();
    } catch (e) {
      debugPrint('❌ Error checking notification permission: $e');
      return false;
    }
  }
  
  /// Request notification listener permission
  static Future<void> requestNotificationPermission() async {
    try {
      await NotificationListenerService.requestPermission();
    } catch (e) {
      debugPrint('❌ Error requesting notification permission: $e');
    }
  }
  
  /// Check if battery optimization is disabled
  static Future<bool> isBatteryOptimizationDisabled() async {
    try {
      return await FlutterForegroundTask.isIgnoringBatteryOptimizations;
    } catch (e) {
      debugPrint('❌ Error checking battery optimization: $e');
      return false;
    }
  }
  
  /// Request to disable battery optimization
  static Future<bool> requestBatteryOptimizationExemption() async {
    try {
      return await FlutterForegroundTask.requestIgnoreBatteryOptimization();
    } catch (e) {
      debugPrint('❌ Error requesting battery optimization exemption: $e');
      return false;
    }
  }
  
  /// Check if all required permissions are granted
  static Future<PermissionStatus> checkAllPermissions() async {
    final hasNotification = await hasNotificationPermission();
    final hasBatteryExemption = await isBatteryOptimizationDisabled();
    
    if (hasNotification && hasBatteryExemption) {
      return PermissionStatus.allGranted;
    } else if (hasNotification) {
      return PermissionStatus.notificationOnly;
    } else if (hasBatteryExemption) {
      return PermissionStatus.batteryOnly;
    } else {
      return PermissionStatus.none;
    }
  }
  
  /// Get permission status details
  static Future<PermissionDetails> getPermissionDetails() async {
    return PermissionDetails(
      hasNotificationPermission: await hasNotificationPermission(),
      hasBatteryOptimizationDisabled: await isBatteryOptimizationDisabled(),
    );
  }
  
  /// Show dialog explaining why permissions are needed
  static Future<void> showPermissionExplanationDialog(
    BuildContext context, {
    required PermissionType type,
  }) async {
    String title;
    String message;
    
    switch (type) {
      case PermissionType.notification:
        title = 'Notification Access Required';
        message = 'AlertPay needs notification access to detect UPI payment notifications '
            'and announce them to you. Without this permission, the app cannot function.\n\n'
            'Your privacy is protected - we only read UPI payment notifications.';
        break;
      case PermissionType.battery:
        title = 'Battery Optimization';
        message = 'Please disable battery optimization for AlertPay to ensure the app '
            'continues to work in the background.\n\n'
            'Without this, Android may kill the service and you\'ll miss payment notifications.';
        break;
    }
    
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
  
  /// Show manufacturer-specific battery optimization instructions
  static Future<void> showBatteryOptimizationInstructions(
    BuildContext context,
  ) async {
    // Detect manufacturer (simplified - in production, use device_info_plus)
    const manufacturer = 'Generic';
    
    String instructions;
    
    switch (manufacturer.toLowerCase()) {
      case 'xiaomi':
      case 'redmi':
      case 'poco':
        instructions = '1. Go to Settings → Battery & Performance\n'
            '2. Tap "Choose apps"\n'
            '3. Find AlertPay\n'
            '4. Select "No restrictions"';
        break;
      case 'samsung':
        instructions = '1. Go to Settings → Apps → AlertPay\n'
            '2. Tap "Battery"\n'
            '3. Select "Unrestricted"';
        break;
      case 'oneplus':
        instructions = '1. Go to Settings → Battery → Battery Optimization\n'
            '2. Find AlertPay\n'
            '3. Select "Don\'t optimize"';
        break;
      case 'oppo':
      case 'realme':
        instructions = '1. Go to Settings → Battery → Power Saving Mode\n'
            '2. Find AlertPay\n'
            '3. Disable power saving';
        break;
      case 'vivo':
        instructions = '1. Go to Settings → Battery → Background Power Consumption\n'
            '2. Find AlertPay\n'
            '3. Allow background activity';
        break;
      default:
        instructions = '1. Go to Settings → Apps → AlertPay\n'
            '2. Find Battery or Power options\n'
            '3. Disable battery optimization';
    }
    
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Disable Battery Optimization'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Follow these steps to ensure AlertPay works in the background:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Text(instructions),
              const SizedBox(height: 16),
              const Text(
                'Note: Steps may vary slightly based on your Android version.',
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              requestBatteryOptimizationExemption();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }
}

/// Permission status enum
enum PermissionStatus {
  allGranted,
  notificationOnly,
  batteryOnly,
  none,
}

/// Permission type enum
enum PermissionType {
  notification,
  battery,
}

/// Permission details
class PermissionDetails {
  final bool hasNotificationPermission;
  final bool hasBatteryOptimizationDisabled;
  
  const PermissionDetails({
    required this.hasNotificationPermission,
    required this.hasBatteryOptimizationDisabled,
  });
  
  bool get hasAllPermissions =>
      hasNotificationPermission && hasBatteryOptimizationDisabled;
  
  bool get hasNoPermissions =>
      !hasNotificationPermission && !hasBatteryOptimizationDisabled;
  
  List<String> get missingPermissions {
    final missing = <String>[];
    if (!hasNotificationPermission) {
      missing.add('Notification Access');
    }
    if (!hasBatteryOptimizationDisabled) {
      missing.add('Battery Optimization Exemption');
    }
    return missing;
  }
}
