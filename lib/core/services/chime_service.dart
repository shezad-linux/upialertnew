import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Service to play chime sounds before payment announcements
class ChimeService {
  static final ChimeService _instance = ChimeService._internal();
  factory ChimeService() => _instance;
  ChimeService._internal();

  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isInitialized = false;

  /// Available chime sounds
  static const Map<String, String> availableChimes = {
    'classic': 'assets/sounds/chime_classic.mp3',
    'modern': 'assets/sounds/chime_modern.mp3',
  };

  /// Initialize the chime service
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      // Configure audio player for background playback
      await _audioPlayer.setReleaseMode(ReleaseMode.stop);
      
      // Use lowLatency for faster response and better background reliability for short sounds
      await _audioPlayer.setPlayerMode(PlayerMode.lowLatency);
      
      // Android specific: Set audio context for background support
      if (defaultTargetPlatform == TargetPlatform.android) {
        await _audioPlayer.setAudioContext(AudioContext(
          android: AudioContextAndroid(
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.notificationEvent, // Use notification event for system-like alerts
            audioFocus: AndroidAudioFocus.gainTransientMayDuck,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: {
              AVAudioSessionOptions.duckOthers,
              AVAudioSessionOptions.defaultToSpeaker,
            },
          ),
        ));
      }
      
      _isInitialized = true;
      debugPrint('✅ ChimeService initialized (Low Latency Mode)');
    } catch (e) {
      debugPrint('❌ ChimeService initialization failed: $e');
    }
  }

  /// Play the selected chime sound
  Future<void> playChime(String chimeId) async {
    try {
      // Always ensure initialization before attempt
      if (!_isInitialized) {
        await initialize();
      }
      
      final chimePath = availableChimes[chimeId] ?? availableChimes['classic']!;
      
      // Force stop any hanging audio
      try {
        await _audioPlayer.stop();
      } catch (_) {}
      
      debugPrint('🔔 [Chime] Playing: $chimeId ($chimePath)');
      
      // Play the chime from assets
      // IMPORTANT: AssetSource handles the assets/ prefix automatically in newer audioplayers
      // but we strip it just to be safe and consistent with AssetSource expectations
      final assetPath = chimePath.replaceFirst('assets/', '');
      await _audioPlayer.play(AssetSource(assetPath));
      
      // Wait for completion (typical chime is ~1 second)
      // Low latency mode doesn't always trigger completion events reliably in background isolates
      await Future.delayed(const Duration(milliseconds: 1000));
      
      debugPrint('✅ [Chime] Playback instruction sent');
    } catch (e) {
      debugPrint('❌ [Chime] Playback failed: $e');
    }
  }

  /// Dispose of audio resources
  Future<void> dispose() async {
    await _audioPlayer.dispose();
    _isInitialized = false;
  }
}
