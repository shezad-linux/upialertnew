import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
// Ensure these imports match your project structure
import '../../../../config/theme/colors.dart';
import '../../../../core/services/notification_listener/notification_listener_service.dart';

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> with WidgetsBindingObserver {
  bool _notificationListenerGranted = false;
  bool _postNotificationsGranted = false;
  bool _batteryOptimizationDisabled = false;

  // Don't show loader - show UI immediately without checking permissions
  // This prevents OEM ROMs from showing permission popups before our UI
  final bool _isInitialLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // DON'T check permissions in initState - causes popups on OEM ROMs
    // Only check notification listener (it doesn't trigger popups)
    _checkNotificationListenerOnly();
  }
  
  /// Only check notification listener permission (safe, doesn't trigger popups)
  Future<void> _checkNotificationListenerOnly() async {
    if (!mounted) return;
    try {
      final granted = await NotificationListenerService.hasNotificationPermission();
      if (mounted) {
        setState(() => _notificationListenerGranted = granted);
      }
    } catch (e) {
      debugPrint('Error checking notification listener: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Detect when user comes back from Settings screen
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Re-check ALL permissions when user returns from settings
      // This is safe because user explicitly went to settings
      _checkAllPermissions();
    }
  }

  /// Check all permissions - ONLY call this after user returns from settings
  /// Don't call in initState - causes popups on OEM ROMs (Xiaomi, Vivo, Oppo, Samsung)
  Future<void> _checkAllPermissions() async {
    if (!mounted) return;

    try {
      // Check NotificationListenerService (safe, doesn't trigger popups)
      final notifListenerGranted = await NotificationListenerService.hasNotificationPermission();

      // Check post notifications - wrap in try-catch for OEM safety
      bool postNotifGranted = false;
      try {
        final postNotifStatus = await Permission.notification.status;
        postNotifGranted = postNotifStatus.isGranted;
      } catch (e) {
        debugPrint('Error checking notification status: $e');
      }

      // Check battery optimizations - wrap in try-catch for OEM safety
      bool batteryDisabled = false;
      if (Platform.isAndroid) {
        try {
          final batteryStatus = await Permission.ignoreBatteryOptimizations.status;
          batteryDisabled = batteryStatus.isGranted;
        } catch (e) {
          debugPrint('Error checking battery status: $e');
        }
      } else {
        batteryDisabled = true; // iOS doesn't need this
      }

      if (!mounted) return;

      setState(() {
        _notificationListenerGranted = notifListenerGranted;
        _postNotificationsGranted = postNotifGranted;
        _batteryOptimizationDisabled = batteryDisabled;
      });
    } catch (e, st) {
      debugPrint('Error checking permissions: $e\n$st');
    }
  }

  // --- DIALOG LOGIC ---

  Future<void> _showInstructionDialog({
    required String title,
    required String content,
    required IconData icon,
    required VoidCallback onProceed,
  }) async {
    return showDialog(
      context: context,
      barrierDismissible: false, // User must choose an action
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              content,
              style: const TextStyle(fontSize: 15, height: 1.5, color: Colors.black87),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lightbulb_outline, size: 20, color: Colors.amber),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      "Tip: If you don't see the app at the top, scroll to the bottom of the list.",
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              onProceed(); // Execute the actual permission request
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  // --- ACTIONS ---

  Future<void> _handleNotificationListenerClick() async {
    // 1. Show UI FIRST
    await _showInstructionDialog(
      title: 'Enable Notification Access',
      icon: Icons.notifications_active,
      content: '1. We will open "Device & app notifications".\n'
          '2. Scroll down to find "UPI Alert" or "AlertPay".\n'
          '3. Tap it and switch it to ALLOW.',
      onProceed: () async {
        // 2. Open system settings AFTER user clicks proceed
        try {
          await NotificationListenerService.requestNotificationPermission();
          // Permission will be checked in didChangeAppLifecycleState when user returns
        } catch (e) {
          debugPrint('Error requesting notification listener permission: $e');
        }
      },
    );
  }

  Future<void> _handleBatteryOptimizationClick() async {
    await _showInstructionDialog(
      title: 'Background Activity',
      icon: Icons.battery_alert,
      content: 'To announce payments when your screen is locked, the app needs to run in the background without battery restrictions.',
      onProceed: () async {
        try {
          if (!Platform.isAndroid) return;
          
          // Request permission - this will show system dialog
          final status = await Permission.ignoreBatteryOptimizations.request();
          if (mounted) {
            setState(() => _batteryOptimizationDisabled = status.isGranted);
          }
        } catch (e) {
          debugPrint("Battery permission error: $e");
          // Don't crash - just log and continue
        }
      },
    );
  }

  Future<void> _handlePostNotificationClick() async {
    // Show instruction dialog first for consistency
    await _showInstructionDialog(
      title: 'Show Alerts',
      icon: Icons.notifications_outlined,
      content: 'Allow the app to show notifications when you receive payments.',
      onProceed: () async {
        try {
          final status = await Permission.notification.request();
          if (mounted) setState(() => _postNotificationsGranted = status.isGranted);
        } catch (e) {
          debugPrint('Post notification request error: $e');
          // Don't crash - just log and continue
        }
      },
    );
  }

  bool get _allPermissionsGranted =>
      _notificationListenerGranted &&
      _postNotificationsGranted &&
      _batteryOptimizationDisabled;
  
  // SMS is optional, so not required for "all permissions granted"

  // --- UI BUILD ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Activate Alerts'),
        centerTitle: true,
        elevation: 0,
      ),
      body: _isInitialLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 32),

                  // 1. Notification Listener (The most important one)
                  _buildPermissionItem(
                    title: 'Notification Access',
                    subtitle: 'Read UPI alerts (GPay, PhonePe, Paytm)',
                    icon: Icons.mark_chat_unread_rounded,
                    isGranted: _notificationListenerGranted,
                    onTap: _handleNotificationListenerClick,
                    isCritical: true,
                  ),

                  const SizedBox(height: 16),

                  // 2. Post Notifications
                  _buildPermissionItem(
                    title: 'Show Alerts',
                    subtitle: 'Display payment summaries',
                    icon: Icons.notifications_outlined,
                    isGranted: _postNotificationsGranted,
                    onTap: _handlePostNotificationClick,
                  ),

                  const SizedBox(height: 16),

                  // 3. Battery
                  _buildPermissionItem(
                    title: 'Background Run',
                    subtitle: 'Work when phone is locked',
                    icon: Icons.battery_charging_full_rounded,
                    isGranted: _batteryOptimizationDisabled,
                    onTap: _handleBatteryOptimizationClick,
                  ),

                  const SizedBox(height: 32),
                  _buildVolumeWarning(),
                  const SizedBox(height: 32),

                  // Bottom Button
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _allPermissionsGranted
                          ? () => Navigator.pop(context, true)
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        disabledBackgroundColor: Colors.grey.shade300,
                      ),
                      child: Text(
                        _allPermissionsGranted ? 'Get Started' : 'Enable Permissions',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.security, color: Colors.white, size: 36),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Setup Required',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'To announce payments securely, we need the following permissions.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionItem({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isGranted,
    required VoidCallback onTap,
    bool isCritical = false,
    bool isOptional = false,
  }) {
    final color = isGranted ? AppColors.success : (isCritical ? AppColors.primary : Colors.grey.shade700);
    final bgColor = isGranted ? AppColors.success.withValues(alpha: 0.1) : (isOptional ? Colors.blue.shade50 : Colors.white);
    final borderColor = isGranted ? AppColors.success.withValues(alpha: 0.3) : (isOptional ? Colors.blue.shade200 : Colors.grey.shade300);

    return Material(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor, width: 1.5),
      ),
      child: InkWell(
        onTap: isGranted ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isGranted ? Colors.white : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        decoration: isGranted ? TextDecoration.none : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isGranted)
                const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 32)
              else
                Switch(
                  value: isGranted,
                  onChanged: isGranted ? null : (_) => onTap(),
                  activeTrackColor: AppColors.primary.withValues(alpha: 0.5),
                  activeThumbColor: AppColors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVolumeWarning() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
      ),
      child: const Row(
        children: [
          Icon(Icons.volume_up_rounded, color: Colors.orange),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Make sure your media volume is ON to hear the announcements.',
              style: TextStyle(fontSize: 13, color: Colors.black87, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
