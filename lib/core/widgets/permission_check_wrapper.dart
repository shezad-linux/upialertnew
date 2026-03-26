import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/notification_listener/notification_listener_service.dart';

class PermissionCheckWrapper extends StatefulWidget {
  final Widget child;
  
  const PermissionCheckWrapper({
    super.key,
    required this.child,
  });

  @override
  State<PermissionCheckWrapper> createState() => _PermissionCheckWrapperState();
}

class _PermissionCheckWrapperState extends State<PermissionCheckWrapper> {
  bool _isChecking = true;
  bool _hasRequiredPermissions = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    // Check if notification listener permission is granted
    final notificationListenerGranted = await NotificationListenerService.hasNotificationPermission();
    
    setState(() {
      _hasRequiredPermissions = notificationListenerGranted;
      _isChecking = false;
    });
  }

  void _onPermissionsGranted() {
    setState(() {
      _hasRequiredPermissions = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (!_hasRequiredPermissions) {
      return _PermissionRequestScreen(
        onPermissionsGranted: _onPermissionsGranted,
      );
    }

    return widget.child;
  }
}

class _PermissionRequestScreen extends StatefulWidget {
  final VoidCallback onPermissionsGranted;

  const _PermissionRequestScreen({
    required this.onPermissionsGranted,
  });

  @override
  State<_PermissionRequestScreen> createState() => _PermissionRequestScreenState();
}

class _PermissionRequestScreenState extends State<_PermissionRequestScreen> {
  bool _notificationListenerGranted = false;
  bool _postNotificationsGranted = false;
  bool _batteryOptimizationDisabled = false;
  bool _smsPermissionGranted = false;
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    setState(() => _isChecking = true);

    _notificationListenerGranted = await NotificationListenerService.hasNotificationPermission();
    
    final notificationStatus = await Permission.notification.status;
    _postNotificationsGranted = notificationStatus.isGranted;
    
    final ignoreBatteryStatus = await Permission.ignoreBatteryOptimizations.status;
    _batteryOptimizationDisabled = ignoreBatteryStatus.isGranted;
    
    final smsStatus = await Permission.sms.status;
    _smsPermissionGranted = smsStatus.isGranted;

    setState(() => _isChecking = false);

    // Only allow to continue if ALL REQUIRED permissions are granted
    if (_notificationListenerGranted && _batteryOptimizationDisabled) {
      widget.onPermissionsGranted();
    }
  }

  Future<void> _requestNotificationListener() async {
    await NotificationListenerService.requestNotificationPermission();
    await Future.delayed(const Duration(seconds: 1));
    await _checkPermissions();
  }

  Future<void> _requestPostNotifications() async {
    final status = await Permission.notification.request();
    setState(() {
      _postNotificationsGranted = status.isGranted;
    });
  }

  Future<void> _requestBatteryOptimization() async {
    final status = await Permission.ignoreBatteryOptimizations.request();
    setState(() {
      _batteryOptimizationDisabled = status.isGranted;
    });
  }
  
  Future<void> _requestSmsPermission() async {
    final status = await Permission.sms.request();
    setState(() {
      _smsPermissionGranted = status.isGranted;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Icon(
                Icons.security,
                size: 64,
                color: theme.primaryColor,
              ),
              const SizedBox(height: 24),
              Text(
                'Welcome to AlertPay!',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'To detect and announce UPI payments, AlertPay needs a few permissions.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 32),
              Expanded(
                child: _isChecking
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        children: [
                          _buildPermissionCard(
                            title: 'Notification Access',
                            subtitle: 'Required to read UPI payment notifications',
                            icon: Icons.notifications_active,
                            isGranted: _notificationListenerGranted,
                            isRequired: true,
                            onRequest: _requestNotificationListener,
                          ),
                          const SizedBox(height: 16),
                          _buildPermissionCard(
                            title: 'Post Notifications',
                            subtitle: 'Show alerts and service status',
                            icon: Icons.notification_add,
                            isGranted: _postNotificationsGranted,
                            isRequired: false,
                            onRequest: _requestPostNotifications,
                          ),
                          const SizedBox(height: 16),
                          _buildPermissionCard(
                            title: 'Battery Optimization',
                            subtitle: 'Keep service running in background (CRITICAL)',
                            icon: Icons.battery_charging_full,
                            isGranted: _batteryOptimizationDisabled,
                            isRequired: true,
                            onRequest: _requestBatteryOptimization,
                          ),
                          const SizedBox(height: 16),
                          _buildPermissionCard(
                            title: 'SMS Access',
                            subtitle: 'Fallback for missed notifications (97% detection)',
                            icon: Icons.sms,
                            isGranted: _smsPermissionGranted,
                            isRequired: false,
                            onRequest: _requestSmsPermission,
                          ),
                        ],
                      ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  children: [
                    if (!_notificationListenerGranted || !_batteryOptimizationDisabled)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red, width: 2),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning, color: Colors.red),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'All required permissions must be granted to use AlertPay',
                                style: TextStyle(
                                  color: Colors.red[900],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: (_notificationListenerGranted && _batteryOptimizationDisabled)
                            ? widget.onPermissionsGranted
                            : null,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: (_notificationListenerGranted && _batteryOptimizationDisabled)
                              ? Colors.green
                              : Colors.grey,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey,
                          disabledForegroundColor: Colors.white70,
                        ),
                        child: Text(
                          (_notificationListenerGranted && _batteryOptimizationDisabled)
                              ? 'Continue to App ✓'
                              : 'Grant Required Permissions First',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isGranted,
    required bool isRequired,
    required VoidCallback onRequest,
  }) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isGranted ? Colors.green.withValues(alpha: 0.1) : Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isGranted ? Colors.green : Colors.orange,
                size: 32,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (isRequired)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'REQUIRED',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (isGranted)
                    Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Granted',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    )
                  else
                    ElevatedButton(
                      onPressed: onRequest,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isRequired ? Colors.red : Colors.orange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                      child: Text(isRequired ? 'Grant Permission' : 'Grant (Optional)'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
