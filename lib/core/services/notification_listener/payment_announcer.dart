import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../features/settings/domain/entities/app_settings.dart';
import '../chime_service.dart';
import 'service_config.dart';

/// Handles voice announcements for payments
class PaymentAnnouncer {
  final FlutterTts _flutterTts = FlutterTts();
  final ChimeService _chimeService = ChimeService();
  final Box<dynamic>? settingsBox;
  static const platform = MethodChannel('com.alertpay.alertpay/audio');
  
  PaymentAnnouncer(this.settingsBox) {
    // CRASH FIX: Validate settingsBox is not null during construction
    if (settingsBox == null) {
      ServiceConfig.logError('CRITICAL: PaymentAnnouncer created with null settingsBox');
    }
  }
  
  /// Initialize TTS
  Future<void> initialize() async {
    try {
      ServiceConfig.log('🎤 Initializing TTS...');
      
      // Request audio focus first
      try {
        final audioFocusGranted = await platform.invokeMethod('requestAudioFocus');
        ServiceConfig.log('🔊 Audio focus granted: $audioFocusGranted');
      } catch (e) {
        ServiceConfig.log('⚠️ Audio focus request failed: $e');
      }
      
      // Set shared instance for background
      await _flutterTts.setSharedInstance(true);
      ServiceConfig.log('✓ Shared instance set');
      
      // Set language
      await _flutterTts.setLanguage("en-IN");
      ServiceConfig.log('✓ Language set to en-IN');
      
      // Set audio properties with maximum volume
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);
      ServiceConfig.log('✓ Audio properties set (volume: 1.0, rate: 0.5, pitch: 1.0)');
      
      // iOS specific settings (for future iOS support)
      try {
        await _flutterTts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          [
            IosTextToSpeechAudioCategoryOptions.allowBluetooth,
            IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
            IosTextToSpeechAudioCategoryOptions.mixWithOthers,
            IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
          ],
          IosTextToSpeechAudioMode.defaultMode,
        );
        ServiceConfig.log('✓ iOS audio category set');
      } catch (e) {
        // iOS settings will fail on Android, that's ok
      }
      
      // Android specific settings
      await _flutterTts.awaitSpeakCompletion(true);
      ServiceConfig.log('✓ Await speak completion enabled');
      
      // Set up handlers for debugging
      _flutterTts.setStartHandler(() {
        ServiceConfig.log('🗣️ TTS Started speaking');
      });
      
      _flutterTts.setCompletionHandler(() {
        ServiceConfig.log('✅ TTS Completed speaking');
        // Abandon audio focus after completion
        _abandonAudioFocus();
      });
      
      _flutterTts.setErrorHandler((msg) {
        ServiceConfig.log('❌ TTS Error: $msg');
        _abandonAudioFocus();
      });
      
      _flutterTts.setCancelHandler(() {
        ServiceConfig.log('⚠️ TTS Cancelled');
        _abandonAudioFocus();
      });
      
      // Initialize chime service for Merchant Mode
      await _chimeService.initialize();
      
      ServiceConfig.log('✅ TTS initialized successfully with all handlers');
    } catch (e) {
      ServiceConfig.logError('TTS initialization failed', error: e);
    }
  }
  
  /// Request audio focus before speaking
  Future<bool> _requestAudioFocus() async {
    try {
      final result = await platform.invokeMethod('requestAudioFocus');
      return result == true;
    } catch (e) {
      ServiceConfig.log('⚠️ Failed to request audio focus: $e');
      return false;
    }
  }
  
  /// Abandon audio focus after speaking
  Future<void> _abandonAudioFocus() async {
    try {
      await platform.invokeMethod('abandonAudioFocus');
    } catch (e) {
      ServiceConfig.log('⚠️ Failed to abandon audio focus: $e');
    }
  }
  
  // Volume control for extended volume feature
  static const _volumeChannel = MethodChannel('com.alertpay.alertpay/volume');
  double? _originalVolume;
  
  /// Save current volume and set to maximum for announcement
  Future<void> _boostVolumeToMax() async {
    try {
      // Get current volume first
      final currentVolume = await _volumeChannel.invokeMethod<double>('getCurrentVolume');
      _originalVolume = currentVolume ?? 0.5;
      ServiceConfig.log('💾 Saved original volume: $_originalVolume');
      
      // Set to maximum physical volume
      await _volumeChannel.invokeMethod('setMaxVolume');
      
      // Apply software loudness boost (effectively 150%+)
      try {
        await _volumeChannel.invokeMethod('setLoudnessBoost', {'enabled': true});
        ServiceConfig.log('🔊 Volume boosted to MAXIMUM (with 150% gain) for announcement');
      } catch (e) {
        ServiceConfig.log('⚠️ Failed to apply loudness boost: $e');
      }
    } catch (e) {
      ServiceConfig.log('⚠️ Failed to boost volume: $e');
      // Continue anyway - TTS will still work at current volume
    }
  }
  
  /// Restore original volume after announcement
  Future<void> _restoreOriginalVolume() async {
    try {
      // Disable loudness boost first
      await _volumeChannel.invokeMethod('setLoudnessBoost', {'enabled': false});
    } catch (e) {
      ServiceConfig.log('⚠️ Failed to disable loudness boost: $e');
    }

    if (_originalVolume == null) return;
    
    try {
      await _volumeChannel.invokeMethod('setVolume', {'volume': _originalVolume});
      ServiceConfig.log('🔄 Volume restored to original: $_originalVolume');
      _originalVolume = null;
    } catch (e) {
      ServiceConfig.log('⚠️ Failed to restore volume: $e');
    }
  }
  
  /// Announce a payment
  Future<void> announcePayment({
    required double amount,
    required String appName,
    String? senderName,
  }) async {
    try {
      ServiceConfig.log('🔊 === PAYMENT ANNOUNCEMENT STARTED ===');
      ServiceConfig.log('💰 Amount: ₹$amount, App: $appName, Sender: ${senderName ?? "Unknown"}');
      
      // CRASH FIX: Validate settingsBox before use
      if (settingsBox == null) {
        ServiceConfig.logError('CRITICAL: Cannot announce - settingsBox is null');
        return;
      }
      
      // Check if service is enabled with null safety
      final isServiceEnabled = settingsBox!.get('service_status', defaultValue: true) ?? true;
      if (!isServiceEnabled) {
        ServiceConfig.log('🔇 Service disabled - SKIPPING ANNOUNCEMENT');
        return;
      }
      
      // Get settings with error handling
      final settings = await _getSettings();
      if (settings == null) {
        ServiceConfig.logError('CRITICAL: Cannot get settings - using defaults');
        return;
      }
      
      ServiceConfig.log('⚙️ Settings loaded - Voice: ${settings.isVoiceEnabled}, Volume: ${settings.volume}, Language: ${settings.language}');
      
      // Check if voice is enabled
      if (!settings.isVoiceEnabled) {
        ServiceConfig.log('🔇 Voice disabled in settings - SKIPPING ANNOUNCEMENT');
        return;
      }
      
      // Check quiet hours
      if (settings.isInQuietHours) {
        ServiceConfig.log('🤫 Quiet hours active - SKIPPING ANNOUNCEMENT');
        return;
      }
      
      // Update TTS settings before speaking with error handling
      try {
        ServiceConfig.log('🔧 Updating TTS settings...');
        await _flutterTts.setLanguage(settings.language);
        await _flutterTts.setSpeechRate(settings.speechRate);
        await _flutterTts.setVolume(settings.volume);
        ServiceConfig.log('✓ TTS settings updated');
      } catch (e) {
        ServiceConfig.logError('Failed to update TTS settings', error: e);
        // Continue with default settings
      }
      
      // Build announcement text
      final text = _buildAnnouncementText(
        amount: amount,
        appName: appName,
        senderName: senderName,
        language: settings.language,
      );
      
      ServiceConfig.log('📝 Announcement text: "$text"');
      
      // EXTENDED VOLUME: Boost volume to maximum before announcement
      ServiceConfig.log('🔊 Boosting volume before announcement...');
      await _boostVolumeToMax();
      
      // Wait for volume changes to fully propagate to audio hardware
      await Future.delayed(const Duration(milliseconds: 300));
      ServiceConfig.log('🔊 Volume boost applied');
      
      // Force TTS volume to maximum
      await _flutterTts.setVolume(1.0);
      
      // Request audio focus before speaking
      ServiceConfig.log('🔊 Requesting audio focus for announcement...');
      final audioFocusGranted = await _requestAudioFocus();
      ServiceConfig.log('🔊 Audio focus granted: $audioFocusGranted');
      
      // Play chime sound before TTS (Merchant Mode feature)
      if (settings.isMerchantModeEnabled) {
        try {
          ServiceConfig.log('🔔 [MerchantMode] Triggering chime: ${settings.selectedChime}');
          final chimeStartTime = DateTime.now();
          
          // CRITICAL: Await the chime to finish (or the delay inside it) before TTS
          await _chimeService.playChime(settings.selectedChime);
          
          final chimeDuration = DateTime.now().difference(chimeStartTime).inMilliseconds;
          ServiceConfig.log('✅ [MerchantMode] Chime playback flow finished in ${chimeDuration}ms');
          
          // Add a small buffer after chime for audio hardware to settle
          await Future.delayed(const Duration(milliseconds: 100));
        } catch (e) {
          ServiceConfig.logError('⚠️ Chime playback failed', error: e);
          // Continue with TTS even if chime fails
        }
      } else {
        ServiceConfig.log('ℹ️ Merchant Mode disabled - skipping chime');
      }
      
      // Stop any ongoing speech
      ServiceConfig.log('⏹️ Stopping any ongoing speech...');
      await _flutterTts.stop();
      
      // Small delay to ensure stop completes
      await Future.delayed(const Duration(milliseconds: 200));
      
      // Speak with retry logic and timeout protection
      bool spoken = false;
      for (int attempt = 0; attempt < 3 && !spoken; attempt++) {
        try {
          ServiceConfig.log('🎤 Attempt ${attempt + 1}: Calling speak()...');
          
          // Re-request audio focus on each attempt
          if (attempt > 0) {
            await _requestAudioFocus();
            await Future.delayed(const Duration(milliseconds: 100));
          }
          
          // Add timeout to prevent hanging
          final result = await Future.any([
            _flutterTts.speak(text),
            Future.delayed(const Duration(seconds: 10), () => 0), // Timeout after 10 seconds
          ]);
          
          ServiceConfig.log('📊 Speak result: $result');
          
          if (result == 1) {
            spoken = true;
            ServiceConfig.log('✅ TTS ANNOUNCEMENT SUCCESSFUL!');
          } else {
            ServiceConfig.log('⚠️ TTS speak returned: $result (attempt ${attempt + 1})');
            if (attempt < 2) {
              await Future.delayed(const Duration(milliseconds: 300));
            }
          }
        } catch (e) {
          ServiceConfig.logError('TTS speak attempt ${attempt + 1} failed', error: e);
          if (attempt < 2) {
            await Future.delayed(const Duration(milliseconds: 300));
          }
        }
      }
      
      if (!spoken) {
        ServiceConfig.logError('❌ TTS ANNOUNCEMENT FAILED AFTER 3 ATTEMPTS');
      }
      
      // EXTENDED VOLUME: Restore original volume after announcement
      await _restoreOriginalVolume();
      
      ServiceConfig.log('🔊 === PAYMENT ANNOUNCEMENT ENDED ===');
      
    } catch (e) {
      ServiceConfig.logError('TTS announcement exception', error: e);
      // Ensure volume is restored even on exception
      await _restoreOriginalVolume();
    }
  }
  
  /// Build announcement text based on language
  /// Creates natural, properly structured announcements
  String _buildAnnouncementText({
    required double amount,
    required String appName,
    String? senderName,
    required String language,
  }) {
    final amountInt = amount.toInt();
    final hasSender = senderName != null && senderName.isNotEmpty && senderName != 'Unknown';
    
    // English (natural announcement with pauses)
    if (language.startsWith('en')) {
      if (hasSender) {
        // "You received 500 rupees, from Rahul Sharma, via PhonePe"
        return 'You received $amountInt rupees, from $senderName, via $appName';
      } else {
        // "You received 500 rupees, via PhonePe"
        return 'You received $amountInt rupees, via $appName';
      }
    }
    
    // Hindi (natural announcement)
    if (language.startsWith('hi')) {
      if (hasSender) {
        // "Aapko 500 rupaye mile, $senderName se, $appName ke zariye"
        return 'Aapko $amountInt rupaye mile, $senderName se, $appName ke zariye';
      } else {
        // "Aapko 500 rupaye mile, $appName ke zariye"
        return 'Aapko $amountInt rupaye mile, $appName ke zariye';
      }
    }
    
    // Default to English
    if (hasSender) {
      return 'You received $amountInt rupees, from $senderName, via $appName';
    } else {
      return 'You received $amountInt rupees, via $appName';
    }
  }
  
  /// Get settings from Hive
  Future<AppSettings?> _getSettings() async {
    try {
      // CRASH FIX: Validate settingsBox before use
      if (settingsBox == null) {
        ServiceConfig.logError('CRITICAL: Cannot get settings - settingsBox is null');
        return AppSettings.defaults();
      }
      
      final settingsData = settingsBox!.get('app_settings');
      
      if (settingsData == null) {
        ServiceConfig.log('⚠️ No settings found, using defaults');
        return AppSettings.defaults();
      }
      
      // Handle both old JSON format and new typed format
      if (settingsData is Map) {
        // Old JSON format
        final settingsMap = Map<String, dynamic>.from(settingsData);
        return AppSettings(
          isDarkMode: settingsMap['isDarkMode'] ?? false,
          isVoiceEnabled: settingsMap['isVoiceEnabled'] ?? true,
          volume: (settingsMap['volume'] ?? 1.0).toDouble(),
          speechRate: (settingsMap['speechRate'] ?? 0.5).toDouble(),
          language: settingsMap['language'] ?? 'en-IN',
          vibrationEnabled: settingsMap['vibrationEnabled'] ?? true,
          voiceName: settingsMap['voiceName'],
          isQuietHoursEnabled: settingsMap['isQuietHoursEnabled'] ?? false,
          quietHoursStart: settingsMap['quietHoursStart'] ?? '22:00',
          quietHoursEnd: settingsMap['quietHoursEnd'] ?? '07:00',
          vibrationPattern: settingsMap['vibrationPattern'] ?? 'default',
          adFrequencyPreference: AdFrequencyPreference.values[settingsMap['adFrequencyPreference'] ?? 1],
          adPersonalizationEnabled: settingsMap['adPersonalizationEnabled'] ?? true,
          adFeedbackEnabled: settingsMap['adFeedbackEnabled'] ?? true,
          isMerchantModeEnabled: settingsMap['isMerchantModeEnabled'] ?? false,
          keepScreenOn: settingsMap['keepScreenOn'] ?? false,
          selectedChime: settingsMap['selectedChime'] ?? 'classic',
          showPaymentOverlay: settingsMap['showPaymentOverlay'] ?? true,
        );
      } else {
        // New typed format (SettingsModel)
        return settingsData as AppSettings;
      }
      
    } catch (e) {
      ServiceConfig.logError('Error loading settings', error: e);
      return AppSettings.defaults();
    }
  }
  
  /// Dispose TTS
  Future<void> dispose() async {
    await _flutterTts.stop();
  }
}
