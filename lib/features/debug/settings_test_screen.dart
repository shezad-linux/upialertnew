import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/services/logger_service.dart';
import '../../features/settings/domain/entities/app_settings.dart';
import '../../features/settings/data/models/settings_model.dart';

/// Screen to test settings integration
class SettingsTestScreen extends StatefulWidget {
  const SettingsTestScreen({super.key});

  @override
  State<SettingsTestScreen> createState() => _SettingsTestScreenState();
}

class _SettingsTestScreenState extends State<SettingsTestScreen> {
  Box<dynamic>? _settingsBox;
  AppSettings? _currentSettings;
  String _testResult = '';

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      _settingsBox = await Hive.openBox('settings');
      final settingsData = _settingsBox!.get('app_settings');
      
      if (settingsData != null) {
        if (settingsData is Map) {
          // Old JSON format
          final settingsMap = Map<String, dynamic>.from(settingsData);
          _currentSettings = AppSettings(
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
          // New typed format
          _currentSettings = settingsData as AppSettings;
        }
      } else {
        _currentSettings = AppSettings.defaults();
      }
      
      setState(() {});
      LoggerService.success('Settings loaded successfully', tag: 'SettingsTest');
    } catch (e) {
      LoggerService.error('Failed to load settings', tag: 'SettingsTest', error: e);
      setState(() {
        _testResult = 'Error loading settings: $e';
      });
    }
  }

  Future<void> _testSaveSettings() async {
    try {
      final testSettings = SettingsModel(
        isDarkMode: false,
        isVoiceEnabled: true,
        volume: 0.8,
        speechRate: 0.6,
        language: 'hi-IN',
        vibrationEnabled: true,
        voiceName: null,
        isQuietHoursEnabled: true,
        quietHoursStart: '23:00',
        quietHoursEnd: '08:00',
        vibrationPattern: 'default',
        adFrequencyPreference: AdFrequencyPreference.normal,
        adPersonalizationEnabled: true,
        adFeedbackEnabled: true,
        isMerchantModeEnabled: false,
        keepScreenOn: false,
        selectedChime: 'classic',
        showPaymentOverlay: true,
      );
      
      await _settingsBox!.put('app_settings', testSettings);
      
      setState(() {
        _testResult = '✅ Test settings saved successfully';
        _currentSettings = testSettings;
      });
      
      LoggerService.success('Test settings saved', tag: 'SettingsTest');
    } catch (e) {
      setState(() {
        _testResult = '❌ Failed to save settings: $e';
      });
      LoggerService.error('Failed to save test settings', tag: 'SettingsTest', error: e);
    }
  }

  Future<void> _testQuietHours() async {
    if (_currentSettings == null) {
      setState(() {
        _testResult = '⚠️ No settings loaded';
      });
      return;
    }
    
    final isInQuietHours = _currentSettings!.isInQuietHours;
    final now = DateTime.now();
    
    setState(() {
      _testResult = '''
✅ Quiet Hours Test:
- Enabled: ${_currentSettings!.isQuietHoursEnabled}
- Start: ${_currentSettings!.quietHoursStart}
- End: ${_currentSettings!.quietHoursEnd}
- Current Time: ${now.hour}:${now.minute.toString().padLeft(2, '0')}
- In Quiet Hours: $isInQuietHours
''';
    });
    
    LoggerService.info('Quiet hours test: $isInQuietHours', tag: 'SettingsTest');
  }

  Future<void> _resetToDefaults() async {
    try {
      final defaults = SettingsModel.defaults();
      await _settingsBox!.put('app_settings', defaults);
      
      setState(() {
        _testResult = '✅ Settings reset to defaults';
        _currentSettings = defaults;
      });
      
      LoggerService.success('Settings reset to defaults', tag: 'SettingsTest');
    } catch (e) {
      setState(() {
        _testResult = '❌ Failed to reset settings: $e';
      });
      LoggerService.error('Failed to reset settings', tag: 'SettingsTest', error: e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings Test'),
      ),
      body: _currentSettings == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Current Settings',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  _buildSettingRow('Voice Enabled', _currentSettings!.isVoiceEnabled),
                  _buildSettingRow('Volume', _currentSettings!.volume),
                  _buildSettingRow('Speech Rate', _currentSettings!.speechRate),
                  _buildSettingRow('Language', _currentSettings!.language),
                  _buildSettingRow('Vibration', _currentSettings!.vibrationEnabled),
                  _buildSettingRow('Quiet Hours', _currentSettings!.isQuietHoursEnabled),
                  _buildSettingRow('Quiet Start', _currentSettings!.quietHoursStart),
                  _buildSettingRow('Quiet End', _currentSettings!.quietHoursEnd),
                  _buildSettingRow('In Quiet Hours', _currentSettings!.isInQuietHours),
                  const SizedBox(height: 24),
                  const Text(
                    'Test Actions',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _testSaveSettings,
                    child: const Text('Save Test Settings'),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _testQuietHours,
                    child: const Text('Test Quiet Hours'),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _resetToDefaults,
                    child: const Text('Reset to Defaults'),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _loadSettings,
                    child: const Text('Reload Settings'),
                  ),
                  const SizedBox(height: 24),
                  if (_testResult.isNotEmpty) ...[
                    const Text(
                      'Test Result',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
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
                ],
              ),
            ),
    );
  }

  Widget _buildSettingRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(value.toString()),
        ],
      ),
    );
  }
}
