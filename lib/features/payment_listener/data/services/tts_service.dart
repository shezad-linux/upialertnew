import 'dart:async';
import 'dart:collection';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../../domain/models/language_config.dart';
import '../../../../core/services/volume_control_service.dart';

enum TtsState { playing, stopped, paused, continued }

class TtsService {
  static final TtsService _instance = TtsService._internal();
  factory TtsService() => _instance;
  TtsService._internal();

  final FlutterTts _flutterTts = FlutterTts();
  final VolumeControlService _volumeControl = VolumeControlService();
  TtsState _ttsState = TtsState.stopped;
  
  // Queue to handle simultaneous announcements
  final Queue<String> _announcementQueue = Queue<String>();
  bool _isInitialized = false;

  static const Map<String, LanguageConfig> supportedLanguages = {
    'en-IN': LanguageConfig(code: 'en-IN', name: 'English (India)', receivedText: 'Received', fromText: 'from'),
    'hi-IN': LanguageConfig(code: 'hi-IN', name: 'Hindi', receivedText: 'प्राप्त हुए', fromText: 'से'),
    'ta-IN': LanguageConfig(code: 'ta-IN', name: 'Tamil', receivedText: 'பெறப்பட்டது', fromText: 'இருந்து'),
    'te-IN': LanguageConfig(code: 'te-IN', name: 'Telugu', receivedText: 'అందుకున్నారు', fromText: 'నుండి'),
    'mr-IN': LanguageConfig(code: 'mr-IN', name: 'Marathi', receivedText: 'प्राप्त झाले', fromText: 'कडून'),
    'bn-IN': LanguageConfig(code: 'bn-IN', name: 'Bengali', receivedText: 'পাওয়া গেছে', fromText: 'থেকে'),
    'gu-IN': LanguageConfig(code: 'gu-IN', name: 'Gujarati', receivedText: 'મળ્યા', fromText: 'થી'),
    'kn-IN': LanguageConfig(code: 'kn-IN', name: 'Kannada', receivedText: 'ಸ್ವೀಕರಿಸಲಾಗಿದೆ', fromText: 'ಇಂದ'),
    'ml-IN': LanguageConfig(code: 'ml-IN', name: 'Malayalam', receivedText: 'ലഭിച്ചു', fromText: 'ൽ നിന്ന്'),
    'pa-IN': LanguageConfig(code: 'pa-IN', name: 'Punjabi', receivedText: 'ਮਿਲੇ', fromText: 'ਤੋਂ'),
  };

  String _currentLanguage = 'en-IN';
  double _volume = 1.0;
  double _pitch = 1.0;
  double _speechRate = 0.5;

  bool get isPlaying => _ttsState == TtsState.playing;
  String get currentLanguage => _currentLanguage;

  Future<void> init() async {
    if (_isInitialized) return;

    try {
      // Initialize volume control service
      await _volumeControl.initialize();
      
      // Platform specific setup
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _flutterTts.setSharedInstance(true);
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
      }
      
      await _flutterTts.awaitSpeakCompletion(true); // Critical for queueing
      await setLanguage(_currentLanguage);
      await _flutterTts.setVolume(1.0); // Set TTS volume to maximum
      await _flutterTts.setPitch(_pitch);
      await _flutterTts.setSpeechRate(_speechRate);

      _flutterTts.setStartHandler(() {
        debugPrint('🔊 [TTS] Started');
        _ttsState = TtsState.playing;
      });

      _flutterTts.setCompletionHandler(() {
        debugPrint('✅ [TTS] Completed');
        _ttsState = TtsState.stopped;
        
        // Restore original volume after announcement
        _volumeControl.restoreOriginalVolume();
        
        _processQueue(); // Check for next item
      });

      _flutterTts.setCancelHandler(() {
        debugPrint('🛑 [TTS] Cancelled');
        _ttsState = TtsState.stopped;
        
        // Restore original volume if cancelled
        _volumeControl.restoreOriginalVolume();
        
        _announcementQueue.clear(); // Clear queue on forced stop
      });

      _flutterTts.setErrorHandler((msg) {
        debugPrint('❌ [TTS] Error: $msg');
        _ttsState = TtsState.stopped;
        
        // Restore original volume on error
        _volumeControl.restoreOriginalVolume();
        
        _processQueue(); // Try next item even if current failed
      });

      _isInitialized = true;
    } catch (e) {
      debugPrint('❌ [TTS] Init failed: $e');
    }
  }

  Future<void> setLanguage(String languageCode) async {
    if (supportedLanguages.containsKey(languageCode)) {
      _currentLanguage = languageCode;
      await _flutterTts.setLanguage(languageCode);
    }
  }

  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0);
    await _flutterTts.setVolume(_volume);
  }

  Future<void> setSpeechRate(double rate) async {
    _speechRate = rate.clamp(0.0, 1.0);
    await _flutterTts.setSpeechRate(_speechRate);
  }

  Future<void> setPitch(double pitch) async {
    _pitch = pitch.clamp(0.5, 2.0);
    await _flutterTts.setPitch(_pitch);
  }

  Future<List<dynamic>> getVoices() async {
    return await _flutterTts.getVoices;
  }

  /// Fix: Use Map with dynamic key-value types to avoid type casting errors on Android
  Future<void> setVoice(Map<dynamic, dynamic> voice) async {
    try {
      await _flutterTts.setVoice(Map<String, String>.from(voice));
    } catch (e) {
      debugPrint('⚠️ [TTS] Failed to set voice: $e');
    }
  }

  Future<void> announcePayment({
    required double amount,
    required String appName,
    String? senderName,
  }) async {
    try {
      final config = supportedLanguages[_currentLanguage] ?? supportedLanguages['en-IN']!;
      final amountText = _convertAmountToWords(amount, _currentLanguage);
      
      String announcement;
      
      if (_currentLanguage == 'hi-IN') {
        // [App Name] se [Amount] rupaye prapt hue
        announcement = '$appName ${config.fromText} $amountText रुपये ${config.receivedText}';
        if (senderName != null && senderName.isNotEmpty && senderName != "Unknown") {
          announcement = '$senderName dwara $appName ${config.fromText} $amountText रुपये ${config.receivedText}';
        }
      } else if (_currentLanguage == 'en-IN') {
        announcement = '${config.receivedText} $amountText rupees ${config.fromText} $appName';
        if (senderName != null && senderName.isNotEmpty && senderName != "Unknown") {
          announcement += ' by $senderName';
        }
      } else {
        // Default generic template: [Received] [Amount] rupees [from] [App Name]
        announcement = '${config.receivedText} $amountText ${config.fromText} $appName';
      }
      
      // Add to queue instead of speaking immediately
      _addToQueue(announcement);
      
    } catch (e) {
      debugPrint('❌ [TTS] Error preparing announcement: $e');
    }
  }

  /// Test announcement to verify volume and voice
  Future<void> testVoice() async {
    // Using current language for localized test message
    String testText;
    
    if (_currentLanguage == 'hi-IN') {
      testText = 'अलर्ट पे वॉइस अनाउंसमेंट टेस्ट कर रहे हैं। वॉल्यूम फुल है।';
    } else {
      testText = 'Testing Alert Pay voice announcement. Volume is set to maximum.';
    }
    
    _addToQueue(testText);
  }

  void _addToQueue(String text) {
    _announcementQueue.add(text);
    if (_ttsState == TtsState.stopped) {
      _processQueue();
    }
  }

  Future<void> _processQueue() async {
    if (_announcementQueue.isEmpty) return;
    
    // Safety check: if already playing, don't interrupt.
    // The completion handler will trigger the next item.
    if (_ttsState == TtsState.playing) return;

    final text = _announcementQueue.removeFirst();
    await speak(text);
  }

  Future<void> speak(String text) async {
    if (!_isInitialized) await init();

    debugPrint('🗣️ [TTS] Speaking: "$text"');
    
    // CRITICAL: Boost system volume to maximum BEFORE speaking
    debugPrint('🔊 [TTS] Boosting volume before announcement...');
    await _volumeControl.boostVolumeForAnnouncement();
    
    // Wait for volume changes to fully propagate to audio hardware
    await Future.delayed(const Duration(milliseconds: 300));
    debugPrint('🔊 [TTS] Volume boost applied, starting speech...');
    
    // Force TTS internal volume to maximum
    await _flutterTts.setVolume(1.0);
    
    final result = await _flutterTts.speak(text);
    if (result == 1) _ttsState = TtsState.playing;
  }

  Future<void> stop() async {
    _announcementQueue.clear(); // Clear pending announcements
    await _flutterTts.stop();
    _ttsState = TtsState.stopped;
    
    // Restore original volume when stopping
    await _volumeControl.restoreOriginalVolume();
  }

  String _convertAmountToWords(double amount, String language) {
    if (language == 'en-IN') {
      return _amountToEnglishWords(amount);
    }
    // For regional languages, passing the number usually works better 
    // as TTS engines have native number parsers
    if (amount == amount.toInt()) {
      return amount.toInt().toString();
    }
    return amount.toStringAsFixed(2);
  }

  String _amountToEnglishWords(double amount) {
    if (amount == 0) return 'zero';
    
    final rupees = amount.toInt();
    final paise = ((amount - rupees) * 100).round();
    
    String result = '';
    
    if (rupees > 0) {
      result = _numberToWords(rupees);
    }
    
    if (paise > 0) {
      if (result.isNotEmpty) result += ' and ';
      result += '${_numberToWords(paise)} paise';
    }
    
    return result;
  }

  String _numberToWords(int number) {
    if (number == 0) return ''; // Changed to empty string for recursion safety
    
    const ones = [
      '', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine',
      'ten', 'eleven', 'twelve', 'thirteen', 'fourteen', 'fifteen', 'sixteen',
      'seventeen', 'eighteen', 'nineteen'
    ];
    
    const tens = [
      '', '', 'twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy', 'eighty', 'ninety'
    ];

    if (number < 20) return ones[number];

    if (number < 100) {
      return '${tens[number ~/ 10]} ${ones[number % 10]}'.trim();
    }

    if (number < 1000) {
      return '${ones[number ~/ 100]} hundred ${_numberToWords(number % 100)}'.trim();
    }

    if (number < 100000) {
      return '${_numberToWords(number ~/ 1000)} thousand ${_numberToWords(number % 1000)}'.trim();
    }

    if (number < 10000000) {
      return '${_numberToWords(number ~/ 100000)} lakh ${_numberToWords(number % 100000)}'.trim();
    }

    return '${_numberToWords(number ~/ 10000000)} crore ${_numberToWords(number % 10000000)}'.trim();
  }

  Future<void> dispose() async {
    await _flutterTts.stop();
  }
}