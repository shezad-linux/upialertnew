import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../../core/services/logger_service.dart';

/// Screen to test TTS functionality
class TtsTestScreen extends StatefulWidget {
  const TtsTestScreen({super.key});

  @override
  State<TtsTestScreen> createState() => _TtsTestScreenState();
}

class _TtsTestScreenState extends State<TtsTestScreen> {
  final FlutterTts _flutterTts = FlutterTts();
  String _testResult = '';
  bool _isInitialized = false;
  double _volume = 1.0;
  double _speechRate = 0.5;
  String _language = 'en-IN';
  
  final List<String> _languages = [
    'en-IN',
    'hi-IN',
    'ta-IN',
    'te-IN',
  ];

  @override
  void initState() {
    super.initState();
    _initializeTts();
  }

  Future<void> _initializeTts() async {
    try {
      await _flutterTts.setSharedInstance(true);
      await _flutterTts.setLanguage(_language);
      await _flutterTts.setVolume(_volume);
      await _flutterTts.setSpeechRate(_speechRate);
      await _flutterTts.setPitch(1.0);
      await _flutterTts.awaitSpeakCompletion(true);
      
      // Set up handlers
      _flutterTts.setStartHandler(() {
        LoggerService.info('TTS started', tag: 'TTS Test');
        setState(() {
          _testResult = '🗣️ Speaking...';
        });
      });
      
      _flutterTts.setCompletionHandler(() {
        LoggerService.success('TTS completed', tag: 'TTS Test');
        setState(() {
          _testResult = '✅ Speech completed successfully!';
        });
      });
      
      _flutterTts.setErrorHandler((msg) {
        LoggerService.error('TTS error: $msg', tag: 'TTS Test');
        setState(() {
          _testResult = '❌ TTS Error: $msg';
        });
      });
      
      setState(() {
        _isInitialized = true;
        _testResult = '✅ TTS initialized successfully';
      });
      
      LoggerService.success('TTS initialized for testing', tag: 'TTS Test');
    } catch (e) {
      LoggerService.error('TTS initialization failed', tag: 'TTS Test', error: e);
      setState(() {
        _testResult = '❌ Initialization failed: $e';
      });
    }
  }

  Future<void> _testSimpleSpeak() async {
    try {
      setState(() {
        _testResult = '🔄 Testing simple speech...';
      });
      
      await _flutterTts.stop();
      await Future.delayed(const Duration(milliseconds: 100));
      
      final result = await _flutterTts.speak('Hello, this is a test');
      
      LoggerService.info('Speak result: $result', tag: 'TTS Test');
      
      if (result == 1) {
        setState(() {
          _testResult = '✅ Simple speech test successful!';
        });
      } else {
        setState(() {
          _testResult = '⚠️ Speak returned: $result';
        });
      }
    } catch (e) {
      LoggerService.error('Simple speak test failed', tag: 'TTS Test', error: e);
      setState(() {
        _testResult = '❌ Test failed: $e';
      });
    }
  }

  Future<void> _testPaymentAnnouncement() async {
    try {
      setState(() {
        _testResult = '🔄 Testing payment announcement...';
      });
      
      await _flutterTts.stop();
      await Future.delayed(const Duration(milliseconds: 100));
      
      final text = 'Received rupees five hundred from PhonePe by Rahul Kumar';
      final result = await _flutterTts.speak(text);
      
      LoggerService.info('Payment announcement result: $result', tag: 'TTS Test');
      
      if (result == 1) {
        setState(() {
          _testResult = '✅ Payment announcement successful!';
        });
      } else {
        setState(() {
          _testResult = '⚠️ Announcement returned: $result';
        });
      }
    } catch (e) {
      LoggerService.error('Payment announcement test failed', tag: 'TTS Test', error: e);
      setState(() {
        _testResult = '❌ Test failed: $e';
      });
    }
  }

  Future<void> _checkTtsEngines() async {
    try {
      final engines = await _flutterTts.getEngines;
      final voices = await _flutterTts.getVoices;
      final languages = await _flutterTts.getLanguages;
      
      setState(() {
        _testResult = '''
📱 TTS Engines: ${engines?.length ?? 0}
🗣️ Voices: ${voices?.length ?? 0}
🌍 Languages: ${languages?.length ?? 0}

Engines: ${engines?.join(', ') ?? 'None'}
''';
      });
      
      LoggerService.info('TTS engines: $engines', tag: 'TTS Test');
      LoggerService.info('TTS voices: ${voices?.length}', tag: 'TTS Test');
    } catch (e) {
      setState(() {
        _testResult = '❌ Failed to get TTS info: $e';
      });
    }
  }

  Future<void> _updateSettings() async {
    try {
      await _flutterTts.setLanguage(_language);
      await _flutterTts.setVolume(_volume);
      await _flutterTts.setSpeechRate(_speechRate);
      
      setState(() {
        _testResult = '✅ Settings updated';
      });
      
      LoggerService.success('TTS settings updated', tag: 'TTS Test');
    } catch (e) {
      setState(() {
        _testResult = '❌ Failed to update settings: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TTS Test'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!_isInitialized)
              const Center(child: CircularProgressIndicator())
            else ...[
              const Text(
                'TTS Settings',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              
              // Language selector
              DropdownButtonFormField<String>(
                initialValue: _language,
                decoration: const InputDecoration(
                  labelText: 'Language',
                  border: OutlineInputBorder(),
                ),
                items: _languages.map((lang) {
                  return DropdownMenuItem(value: lang, child: Text(lang));
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _language = value;
                    });
                    _updateSettings();
                  }
                },
              ),
              const SizedBox(height: 16),
              
              // Volume slider
              Text('Volume: ${(_volume * 100).toInt()}%'),
              Slider(
                value: _volume,
                min: 0.0,
                max: 1.0,
                divisions: 10,
                label: '${(_volume * 100).toInt()}%',
                onChanged: (value) {
                  setState(() {
                    _volume = value;
                  });
                  _updateSettings();
                },
              ),
              const SizedBox(height: 16),
              
              // Speech rate slider
              Text('Speech Rate: ${(_speechRate * 100).toInt()}%'),
              Slider(
                value: _speechRate,
                min: 0.0,
                max: 1.0,
                divisions: 10,
                label: '${(_speechRate * 100).toInt()}%',
                onChanged: (value) {
                  setState(() {
                    _speechRate = value;
                  });
                  _updateSettings();
                },
              ),
              const SizedBox(height: 24),
              
              const Text(
                'Test Actions',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              
              ElevatedButton.icon(
                onPressed: _testSimpleSpeak,
                icon: const Icon(Icons.volume_up),
                label: const Text('Test Simple Speech'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
              const SizedBox(height: 8),
              
              ElevatedButton.icon(
                onPressed: _testPaymentAnnouncement,
                icon: const Icon(Icons.payment),
                label: const Text('Test Payment Announcement'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
              const SizedBox(height: 8),
              
              ElevatedButton.icon(
                onPressed: _checkTtsEngines,
                icon: const Icon(Icons.info),
                label: const Text('Check TTS Engines'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
              const SizedBox(height: 8),
              
              ElevatedButton.icon(
                onPressed: _initializeTts,
                icon: const Icon(Icons.refresh),
                label: const Text('Reinitialize TTS'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
              const SizedBox(height: 24),
              
              if (_testResult.isNotEmpty) ...[
                const Text(
                  'Test Result',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _testResult,
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                ),
              ],
              
              const SizedBox(height: 24),
              
              const Text(
                'Troubleshooting Tips',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _buildTip('1. Check device volume is not at 0'),
              _buildTip('2. Disable Do Not Disturb mode'),
              _buildTip('3. Check if TTS engine is installed'),
              _buildTip('4. Try different language'),
              _buildTip('5. Restart app if TTS fails'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTip(String tip) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle_outline, size: 16, color: Colors.green),
          const SizedBox(width: 8),
          Expanded(child: Text(tip)),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }
}
