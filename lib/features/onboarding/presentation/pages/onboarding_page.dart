import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
// Keep your existing project imports
import '../../../../config/routes/app_router.dart';
import '../../../../config/theme/colors.dart';
import '../../../../core/services/notification_listener/notification_listener_service.dart';
import '../../../../core/services/injection.dart';
import '../../../payment_listener/data/services/tts_service.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> with WidgetsBindingObserver {
  // State variables
  int _currentStep = -1; // -1: Welcome, 0: Notif, 1: Battery, 2: Voice Test, 3: Finish
  bool _notificationPermissionGranted = false;
  bool _batteryOptimizationDisabled = false;
  bool _voiceTested = false;
  bool _isLoading = false;
  
  // Flag to know if we are waiting for user to return from settings
  bool _waitingForSettingsReturn = false;

  @override
  void initState() {
    super.initState();
    // Register observer to detect when app comes to foreground
    WidgetsBinding.instance.addObserver(this);
    // DON'T check permissions in initState - causes popups on OEM ROMs
    // Only check notification listener (safe, doesn't trigger popups)
    _checkNotificationListenerOnly();
  }
  
  /// Only check notification listener permission (safe, doesn't trigger popups)
  Future<void> _checkNotificationListenerOnly() async {
    try {
      final notifGranted = await NotificationListenerService.hasNotificationPermission();
      if (mounted) {
        setState(() => _notificationPermissionGranted = notifGranted);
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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // When user returns to the app (e.g., from Settings)
    if (state == AppLifecycleState.resumed && _waitingForSettingsReturn) {
      _checkPermissionsAndAdvance();
      _waitingForSettingsReturn = false;
    }
  }



  Future<void> _checkPermissionsAndAdvance() async {
    setState(() => _isLoading = true);
    
    final notifGranted = await NotificationListenerService.hasNotificationPermission();
    
    if (!mounted) return;

    setState(() {
      _notificationPermissionGranted = notifGranted;
      _isLoading = false;
      
      // Auto-advance if we are on the notification step and permission is granted
      if (notifGranted && _currentStep == 0) {
        _currentStep = 1;
      }
    });
  }

  Future<void> _requestNotificationPermission() async {
    setState(() {
      _isLoading = true;
      _waitingForSettingsReturn = true;
    });
    
    await NotificationListenerService.requestNotificationPermission();
    
    // We rely on didChangeAppLifecycleState to check result, 
    // but we add a fallback check after a delay just in case.
    if (mounted) {
      await Future.delayed(const Duration(seconds: 1));
      if (_waitingForSettingsReturn) {
        _checkPermissionsAndAdvance();
      }
    }
  }

  Future<void> _requestBatteryOptimization() async {
    setState(() => _isLoading = true);
    
    try {
      await Permission.ignoreBatteryOptimizations.request();
      
      if (!mounted) return;
      
      // Battery optimization request often returns denied on first try/check 
      // due to OS restrictions, so we usually proceed regardless.
      setState(() {
        _batteryOptimizationDisabled = true;
        _isLoading = false;
        _currentStep = 2; // Voice test step
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _batteryOptimizationDisabled = true; // Proceed anyway
        _isLoading = false;
        _currentStep = 2; // Voice test step
      });
    }
  }

  Future<void> _testVoice() async {
    setState(() => _isLoading = true);
    
    try {
      // Add haptic feedback for a premium feel
      HapticFeedback.mediumImpact();
      
      final ttsService = sl<TtsService>();
      await ttsService.testVoice();
      
      if (!mounted) return;
      
      // Wait for TTS to finish speaking
      await Future.delayed(const Duration(seconds: 3));
      
      setState(() {
        _voiceTested = true;
        _isLoading = false;
        _currentStep = 3; // Completion step
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _currentStep = 3; // Allow to proceed even if test fails
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Voice test issue: $e')),
      );
    }
  }

  Future<void> _finishOnboarding() async {
    setState(() => _isLoading = true);
    
    try {
      await NotificationListenerService.startService();
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboarding_completed', true);
      
      if (!mounted) return;
      
      Navigator.of(context).pushReplacementNamed(AppRouter.dashboard);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error starting service: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).primaryColor,
              AppColors.primaryDark,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Progress Bars
              if (_currentStep >= 0)
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Row(
                    children: List.generate(4, (index) {
                      return Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: EdgeInsets.only(right: index < 3 ? 8 : 0),
                          height: 4,
                          decoration: BoxDecoration(
                            color: index <= _currentStep
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              
              // Main Content Area
              Expanded(
                child: _buildLayoutSafeContent(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Wrapper to prevent SingleChildScrollView + Spacer crash
  Widget _buildLayoutSafeContent() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 48), // -48 for padding
            child: IntrinsicHeight(
              child: _buildCurrentStep(),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case -1:
        return _buildWelcomeScreen();
      case 0:
        return _buildNotificationPermissionStep();
      case 1:
        return _buildBatteryOptimizationStep();
      case 2:
        return _buildVoiceTestStep();
      case 3:
        return _buildCompletionStep();
      default:
        return _buildWelcomeScreen();
    }
  }

  // --- STEP 1: WELCOME ---
  Widget _buildWelcomeScreen() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildHeroIllustration('assets/images/illustrations/payments.png'),
        const SizedBox(height: 40),
        _buildTitle('Welcome to AlertPay'),
        const SizedBox(height: 16),
        _buildSubtitle('Never miss a payment notification again'),
        const SizedBox(height: 60),
        _buildFeatureItem(Icons.notifications_active, 'Real-time Alerts', 'Get instant voice announcements'),
        const SizedBox(height: 20),
        _buildFeatureItem(Icons.history, 'Track Payments', 'Automatic history of transactions'),
        const SizedBox(height: 20),
        _buildFeatureItem(Icons.security, 'Secure & Private', 'Data stays on your device'),
        const Spacer(),
        _buildActionButton('Get Started', () => setState(() => _currentStep = 0)),
        const SizedBox(height: 16),
        _buildFooterText('Takes less than 2 minutes to set up'),
      ],
    );
  }

  // --- STEP 2: NOTIFICATIONS ---
  Widget _buildNotificationPermissionStep() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildHeroIllustration('assets/images/illustrations/notifications.png'),
        const SizedBox(height: 32),
        _buildTitle('Enable Notifications'),
        const SizedBox(height: 16),
        _buildSubtitle('AlertPay needs access to notifications to detect UPI payments from PhonePe, Google Pay, etc.'),
        const SizedBox(height: 48),
        _buildFeatureItem(Icons.security, 'Secure & Private', 'We only read payment notifications'),
        const SizedBox(height: 16),
        _buildFeatureItem(Icons.volume_up, 'Voice Announcements', 'Hear payment confirmations instantly'),
        const Spacer(),
        _buildActionButton('Grant Permission', _requestNotificationPermission),
        const SizedBox(height: 16),
        if (_notificationPermissionGranted)
          _buildFooterText('✓ Permission granted!'),
      ],
    );
  }

  // --- STEP 3: BATTERY ---
  Widget _buildBatteryOptimizationStep() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildHeroIllustration('assets/images/illustrations/security.png'),
        const SizedBox(height: 32),
        _buildTitle('Disable Battery Saver'),
        const SizedBox(height: 16),
        _buildSubtitle('To work when your phone is locked, we need to be excluded from battery optimizations.'),
        const SizedBox(height: 48),
        _buildFeatureItem(Icons.lock_clock, 'Works When Locked', 'Detect payments when screen is off'),
        const SizedBox(height: 16),
        _buildFeatureItem(Icons.power_settings_new, 'Background Mode', 'Runs reliably in background'),
        const Spacer(),
        _buildActionButton('Disable Optimization', _requestBatteryOptimization),
        const SizedBox(height: 16),
        TextButton(
          onPressed: () => setState(() => _currentStep = 2), // Skip to Voice Test
          child: Text(
            'Skip for now',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 16),
          ),
        ),
      ],
    );
  }

  // --- STEP 4: VOICE TEST ---
  Widget _buildVoiceTestStep() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildHeroIllustration('assets/images/illustrations/notifications.png'),
        const SizedBox(height: 32),
        _buildTitle('Test Your Voice'),
        const SizedBox(height: 16),
        _buildSubtitle(
            'Let\'s make sure you can hear payment announcements clearly. Tap below to play a test announcement.'),
        const SizedBox(height: 48),
        _buildFeatureItem(Icons.speaker_phone, 'Loud & Clear', 
            'Volume is boosted for announcements'),
        const SizedBox(height: 16),
        _buildFeatureItem(Icons.language, 'Regional Languages', 
            'Supports Hindi, English, and more'),
        const Spacer(),
        if (_voiceTested)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.greenAccent.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle, color: Colors.greenAccent, size: 20),
                  const SizedBox(width: 8),
                  Text('Voice test successful!',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.9))),
                ],
              ),
            ),
          ),
        _buildActionButton(
          _voiceTested ? 'Continue' : 'Play Test Sound',
          _voiceTested ? () => setState(() => _currentStep = 3) : _testVoice,
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: () => setState(() => _currentStep = 3), // Skip to Completion
          child: Text(
            'Skip voice test',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 14),
          ),
        ),
      ],
    );
  }

  // --- STEP 5: COMPLETION ---
  Widget _buildCompletionStep() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildHeroIllustration('assets/images/illustrations/logo.png'),
        const SizedBox(height: 32),
        _buildTitle('You\'re All Set!'),
        const SizedBox(height: 16),
        _buildSubtitle('AlertPay is now ready to monitor your UPI payments and announce them instantly.'),
        const SizedBox(height: 48),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              _buildSummaryItem(Icons.check_circle, 'Notification Access', 
                  _notificationPermissionGranted ? 'Granted' : 'Not granted', _notificationPermissionGranted),
              const SizedBox(height: 12),
              _buildSummaryItem(Icons.battery_full, 'Battery Optimization', 
                  _batteryOptimizationDisabled ? 'Disabled' : 'Enabled', _batteryOptimizationDisabled),
              const SizedBox(height: 12),
              _buildSummaryItem(Icons.notifications_active, 'Background Service', 'Ready to start', true),
            ],
          ),
        ),
        const Spacer(),
        _buildActionButton('Start Using AlertPay', _finishOnboarding),
      ],
    );
  }

  // --- REUSABLE WIDGETS ---

  Widget _buildHeroIllustration(String assetPath) {
    return Container(
      width: 240,
      height: 240,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Image.asset(
          assetPath,
          fit: BoxFit.contain,
        ),
      ),
    );
  }

  Widget _buildTitle(String text) {
    return Text(
      text,
      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildSubtitle(String text) {
    return Text(
      text,
      style: TextStyle(fontSize: 16, color: Colors.white.withValues(alpha: 0.9), height: 1.5),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildFooterText(String text) {
    return Text(
      text,
      style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 14),
    );
  }

  Widget _buildActionButton(String text, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Theme.of(context).primaryColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: _isLoading
            ? SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  // Ensure loader is visible on white button
                  valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
                ),
              )
            : Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildFeatureItem(IconData icon, String title, String description) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 4),
              Text(description, style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.8))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryItem(IconData icon, String title, String status, bool isSuccess) {
    return Row(
      children: [
        Icon(icon, color: isSuccess ? Colors.greenAccent : Colors.orangeAccent, size: 24),
        const SizedBox(width: 12),
        Expanded(child: Text(title, style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.w500))),
        Text(status, style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.8))),
      ],
    );
  }
}