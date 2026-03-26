import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

/// Service to control system volume for payment announcements
class VolumeControlService {
  static final VolumeControlService _instance = VolumeControlService._internal();
  factory VolumeControlService() => _instance;
  VolumeControlService._internal();

  static const MethodChannel _channel = MethodChannel('com.alertpay.alertpay/volume');
  
  double? _originalVolume;
  bool _isVolumeBoostActive = false;

  /// Initialize the volume control service
  Future<void> initialize() async {
    try {
      // Set up method channel for native volume control
      _channel.setMethodCallHandler(_handleMethodCall);
      debugPrint('✅ VolumeControlService initialized');
    } catch (e) {
      debugPrint('❌ Failed to initialize VolumeControlService: $e');
    }
  }

  /// Handle method calls from native side
  Future<dynamic> _handleMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'volumeChanged':
        final volume = call.arguments as double;
        debugPrint('🔊 System volume changed: $volume');
        
        // If boost is active and user tried to lower volume, re-assert max
        if (_isVolumeBoostActive && volume < 1.0) {
          debugPrint('⚠️ Volume lowered during boost! Re-asserting max volume...');
          await setVolume(1.0);
        }
        break;
      default:
        debugPrint('⚠️ Unknown method call: ${call.method}');
    }
  }

  /// Get current system volume (0.0 to 1.0)
  Future<double> getCurrentVolume() async {
    try {
      final volume = await _channel.invokeMethod<double>('getCurrentVolume');
      return volume ?? 0.5;
    } catch (e) {
      debugPrint('❌ Failed to get current volume: $e');
      return 0.5;
    }
  }

  /// Set system volume (0.0 to 1.0)
  Future<void> setVolume(double volume) async {
    try {
      final clampedVolume = volume.clamp(0.0, 1.0);
      await _channel.invokeMethod('setVolume', {'volume': clampedVolume});
      debugPrint('🔊 System volume set to: $clampedVolume');
    } catch (e) {
      debugPrint('❌ Failed to set volume: $e');
    }
  }

  /// Set software loudness boost (0.0 to 1.0)
  Future<void> setLoudnessBoost(bool enabled) async {
    try {
      await _channel.invokeMethod('setLoudnessBoost', {'enabled': enabled});
      debugPrint('🔊 Loudness boost ${enabled ? 'enabled' : 'disabled'}');
    } catch (e) {
      debugPrint('❌ Failed to set loudness boost: $e');
    }
  }

  /// Temporarily boost volume to maximum for payment announcements
  Future<void> boostVolumeForAnnouncement() async {
    if (_isVolumeBoostActive) {
      debugPrint('⚠️ Volume boost already active');
      return;
    }

    try {
      // Save current volume
      _originalVolume = await getCurrentVolume();
      debugPrint('💾 Saved original volume: $_originalVolume');

      // Set ALL audio streams to maximum (MUSIC, ALARM, NOTIFICATION, RING, SYSTEM)
      await _channel.invokeMethod('setMaxVolume');
      debugPrint('🔊 All audio streams set to MAXIMUM');
      
      // Apply software loudness boost (effectively 150%+)
      await setLoudnessBoost(true);
      
      _isVolumeBoostActive = true;
      debugPrint('🔊 Volume boosted to maximum (with 150% gain) for announcement');
    } catch (e) {
      debugPrint('❌ Failed to boost volume: $e');
    }
  }

  /// Restore original volume after announcement
  Future<void> restoreOriginalVolume() async {
    if (!_isVolumeBoostActive || _originalVolume == null) {
      return;
    }

    try {
      // Disable loudness boost first
      await setLoudnessBoost(false);
      
      // Restore physical volume
      await setVolume(_originalVolume!);
      
      _isVolumeBoostActive = false;
      debugPrint('🔄 Volume restored to original: $_originalVolume');
      _originalVolume = null;
    } catch (e) {
      debugPrint('❌ Failed to restore volume: $e');
    }
  }

  /// Check if volume boost is currently active
  bool get isVolumeBoostActive => _isVolumeBoostActive;

  /// Get the original volume before boost
  double? get originalVolume => _originalVolume;

  /// Force reset volume boost state (in case of errors)
  void resetVolumeBoostState() {
    _isVolumeBoostActive = false;
    _originalVolume = null;
    debugPrint('🔄 Volume boost state reset');
  }
}