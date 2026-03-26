import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/injection.dart';
import '../../../../features/payment_listener/data/services/tts_service.dart';
import '../../../../core/services/vibration_service.dart';
import '../../../../core/widgets/banner_ad_widget.dart';
import '../../../../core/services/ad_manager.dart';
import '../../domain/entities/app_settings.dart';
import '../bloc/settings_bloc.dart';
import '../bloc/settings_event.dart';
import '../bloc/settings_state.dart';
import '../../../transactions/domain/repositories/transaction_repository.dart';
import '../../../transactions/domain/entities/transaction.dart';
import '../../../../config/theme/colors.dart';
import '../../../../config/theme/text_styles.dart';
import '../../../../core/widgets/battery_optimization_guide.dart';
import 'ad_preferences_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<SettingsBloc>()..add(LoadSettings()),
      child: const SettingsView(),
    );
  }
}

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  // --- Helpers ---

  String _getLanguageDisplayName(String languageCode) {
    final baseCode = languageCode.split('-x-').first;
    return TtsService.supportedLanguages[baseCode]?.name ?? 
           TtsService.supportedLanguages[languageCode]?.name ??
           baseCode;
  }

  // --- Pickers ---

  void _showLanguagePicker(BuildContext context, SettingsState state) {
    final settingsBloc = context.read<SettingsBloc>();
    final currentLanguage = state.settings.language;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (modalContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, controller) {
            return Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('Select Language', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                ),
                Expanded(
                  child: ListView(
                    controller: controller,
                    children: TtsService.supportedLanguages.entries.map((entry) {
                      return ListTile(
                        title: Text(entry.value.name),
                        subtitle: Text(entry.key),
                        trailing: currentLanguage == entry.key
                            ? const Icon(Icons.check, color: Colors.green)
                            : null,
                        onTap: () {
                          settingsBloc.add(UpdateSettingsEvent(
                            state.settings.copyWith(language: entry.key),
                          ));
                          sl<TtsService>().setLanguage(entry.key);
                          Navigator.pop(modalContext);
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showVoicePicker(BuildContext context) async {
    final ttsService = sl<TtsService>();
    final voices = await ttsService.getVoices();
    
    if (!context.mounted) return;
    
    final currentLanguage = context.read<SettingsBloc>().state.settings.language;
    
    // Filter voices
    final availableVoices = voices.where((v) {
      if (v is Map) {
        return v['locale'].toString().contains(currentLanguage);
      }
      return false;
    }).toList();

    if (availableVoices.isEmpty) {
       if (context.mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No specific voices found for this language')),
          );
       }
       return;
    }

    if (context.mounted) {
      showModalBottomSheet(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (context) {
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.6,
            builder: (_, controller) => ListView(
              controller: controller,
              children: availableVoices.map<Widget>((voice) {
                final name = voice['name'].toString();
                final isSelected = context.read<SettingsBloc>().state.settings.voiceName == name;
                
                return ListTile(
                  title: Text(name),
                  trailing: isSelected ? const Icon(Icons.check, color: Colors.green) : null,
                  onTap: () {
                    context.read<SettingsBloc>().add(UpdateSettingsEvent(
                      context.read<SettingsBloc>().state.settings.copyWith(voiceName: name),
                    ));
                    sl<TtsService>().setVoice({"name": name, "locale": currentLanguage});
                    Navigator.pop(context);
                  },
                );
              }).toList(),
            ),
          );
        },
      );
    }
  }

  Future<void> _selectTime(BuildContext context, bool isStartTime, SettingsState state) async {
    final initialTimeStr = isStartTime ? state.settings.quietHoursStart : state.settings.quietHoursEnd;
    final parts = initialTimeStr.split(':');
    final initialTime = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (picked != null && context.mounted) {
      final formattedTime = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      context.read<SettingsBloc>().add(UpdateSettingsEvent(
        state.settings.copyWith(
          quietHoursStart: isStartTime ? formattedTime : null,
          quietHoursEnd: !isStartTime ? formattedTime : null,
        ),
      ));
    }
  }

  void _showVibrationPatternPicker(BuildContext context, SettingsState state) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return ListView(
          shrinkWrap: true,
          children: ['default', 'short', 'long', 'heartbeat', 'double'].map((pattern) {
            return ListTile(
              title: Text(pattern[0].toUpperCase() + pattern.substring(1)),
              trailing: state.settings.vibrationPattern == pattern
                  ? const Icon(Icons.check, color: Colors.green)
                  : null,
              onTap: () {
                context.read<SettingsBloc>().add(UpdateSettingsEvent(
                  state.settings.copyWith(vibrationPattern: pattern),
                ));
                VibrationService.vibrate(pattern: pattern);
                Navigator.pop(context);
              },
            );
          }).toList(),
        );
      },
    );
  }

  // --- Main Build ---

  @override
  Widget build(BuildContext context) {
    // Show interstitial ad when entering settings
    WidgetsBinding.instance.addPostFrameCallback((_) {
      sl<AdManager>().showInterstitialAd(AdContext.settingsNavigation);
    });
    
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: false,
        title: Text(
          'Settings',
          style: AppTextStyles.heading2.copyWith(fontSize: 22),
        ),
      ),
      body: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (context, state) {
          if (state.status == SettingsStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: 80),
            children: [
              // Top banner ad
              const BannerAdWidget(
                placement: AdPlacement.settingsTop,
                margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: BatteryOptimizationGuide(),
              ),
              _buildVoiceSection(context, state),
              const Divider(),
              _buildNotificationSection(context, state),
              const Divider(),
              _buildAdPreferencesSection(context, state),
              const Divider(),
              _buildMerchantSection(context),
              const Divider(),
              _buildSupportSection(context),
              const Divider(),
              _buildQuietHoursSection(context, state),
              const Divider(),
              _buildAppInfoSection(context),
              // Bottom banner ad
              const BannerAdWidget(
                placement: AdPlacement.settingsBottom,
                margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              const SizedBox(height: 16),
            ],
          );
        },
      ),
      bottomNavigationBar: _buildBottomNavBar(context),
    );
  }

  // --- Sections ---

  Widget _buildVoiceSection(BuildContext context, SettingsState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.all(16.0),
          child: Text('Voice Announcements', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        SwitchListTile(
          title: const Text('Voice Notifications'),
          subtitle: const Text('Announce payments with voice'),
          value: state.settings.isVoiceEnabled,
          onChanged: (value) {
            context.read<SettingsBloc>().add(UpdateSettingsEvent(
              state.settings.copyWith(isVoiceEnabled: value),
            ));
          },
        ),
        if (state.settings.isVoiceEnabled) ...[
          ListTile(
            title: const Text('Language'),
            subtitle: Text(_getLanguageDisplayName(state.settings.language)),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => _showLanguagePicker(context, state),
          ),
          ListTile(
            title: const Text('Voice'),
            subtitle: Text(state.settings.voiceName ?? 'Default'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => _showVoicePicker(context),
          ),
          ListTile(
            title: const Text('Volume'),
            subtitle: Slider(
              value: state.settings.volume,
              min: 0.0,
              max: 1.0,
              divisions: 10,
              label: '${(state.settings.volume * 100).round()}%',
              onChanged: (value) {
                context.read<SettingsBloc>().add(UpdateSettingsEvent(
                  state.settings.copyWith(volume: value),
                ));
                sl<TtsService>().setVolume(value);
              },
            ),
          ),
          ListTile(
            title: const Text('Speech Rate'),
            subtitle: Slider(
              value: state.settings.speechRate,
              min: 0.0,
              max: 1.0,
              divisions: 10,
              label: state.settings.speechRate < 0.4 ? 'Slow' : state.settings.speechRate > 0.7 ? 'Fast' : 'Normal',
              onChanged: (value) {
                context.read<SettingsBloc>().add(UpdateSettingsEvent(
                  state.settings.copyWith(speechRate: value),
                ));
                sl<TtsService>().setSpeechRate(value);
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildNotificationSection(BuildContext context, SettingsState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.all(16.0),
          child: Text('Notifications', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        SwitchListTile(
          title: const Text('Vibrate'),
          subtitle: const Text('Vibrate on payment received'),
          value: state.settings.vibrationEnabled,
          onChanged: (value) {
            context.read<SettingsBloc>().add(UpdateSettingsEvent(
              state.settings.copyWith(vibrationEnabled: value),
            ));
          },
        ),
        if (state.settings.vibrationEnabled)
          ListTile(
            title: const Text('Vibration Pattern'),
            subtitle: Text(state.settings.vibrationPattern[0].toUpperCase() + 
                state.settings.vibrationPattern.substring(1)),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => _showVibrationPatternPicker(context, state),
          ),
      ],
    );
  }

  Widget _buildQuietHoursSection(BuildContext context, SettingsState state) {
    return Column(
      children: [
        SwitchListTile(
          title: const Text('Quiet Hours'),
          subtitle: const Text('Mute announcements during specific times'),
          value: state.settings.isQuietHoursEnabled,
          onChanged: (value) {
            context.read<SettingsBloc>().add(UpdateSettingsEvent(
              state.settings.copyWith(isQuietHoursEnabled: value),
            ));
          },
        ),
        if (state.settings.isQuietHoursEnabled) ...[
          ListTile(
            title: const Text('Start Time'),
            subtitle: Text(state.settings.quietHoursStart),
            trailing: const Icon(Icons.access_time),
            onTap: () => _selectTime(context, true, state),
          ),
          ListTile(
            title: const Text('End Time'),
            subtitle: Text(state.settings.quietHoursEnd),
            trailing: const Icon(Icons.access_time),
            onTap: () => _selectTime(context, false, state),
          ),
        ],
      ],
    );
  }

  Widget _buildAdPreferencesSection(BuildContext context, SettingsState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.all(16.0),
          child: Text('Ad Preferences', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        ListTile(
          leading: const Icon(Icons.ads_click),
          title: const Text('Ad Settings'),
          subtitle: Text('Frequency: ${_getAdFrequencyDisplayName(state.settings.adFrequencyPreference)}'),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          onTap: () {
            // Show interstitial ad when accessing ad preferences
            sl<AdManager>().showInterstitialAd(AdContext.featureAccess);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const AdPreferencesScreen(),
              ),
            );
          },
        ),
      ],
    );
  }

  String _getAdFrequencyDisplayName(AdFrequencyPreference preference) {
    switch (preference) {
      case AdFrequencyPreference.minimal:
        return 'Minimal';
      case AdFrequencyPreference.normal:
        return 'Normal';
      case AdFrequencyPreference.maximum:
        return 'Maximum';
    }
  }

  Widget _buildMerchantSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.all(16.0),
          child: Text('Merchant Mode', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => Navigator.pushNamed(context, '/merchant-console'),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.success.withValues(alpha: 0.2)),
                  gradient: LinearGradient(
                    colors: [AppColors.success.withValues(alpha: 0.05), Colors.white],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.storefront_rounded, color: AppColors.success, size: 24),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Merchant Console', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                          SizedBox(height: 2),
                          Text('Soundbox replacement for shop counters', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSupportSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.all(16.0),
          child: Text('Support', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        ListTile(
          leading: const Icon(Icons.help_outline_rounded, color: AppColors.primary),
          title: const Text('Help & FAQ'),
          subtitle: const Text('How to use, troubleshooting, and more'),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          onTap: () => Navigator.pushNamed(context, '/help'),
        ),
        ListTile(
          leading: const Icon(Icons.feedback_outlined, color: Colors.amber),
          title: const Text('Send Feedback'),
          subtitle: const Text('Suggest features or report issues'),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          onTap: () {
            // TODO: Implement feedback mechanism
          },
        ),
      ],
    );
  }

  Widget _buildAppInfoSection(BuildContext context) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(16.0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text('App & System', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ),
        _buildActionTile(
          context,
          icon: Icons.volume_up,
          label: 'Test Voice Announcement',
          color: Colors.blue,
          onTap: () => _testVoiceAnnouncement(context),
        ),
        _buildActionTile(
          context,
          icon: Icons.campaign_rounded,
          label: 'Test Mega Volume (150%)',
          color: Colors.redAccent,
          onTap: () => _testMegaVolume(context),
        ),
        _buildActionTile(
          context,
          icon: Icons.notifications_active,
          label: 'Test Notification Detection',
          color: Colors.orange,
          onTap: () => _simulatePayment(context),
        ),
        ListTile(
          leading: const Icon(Icons.info_outline_rounded, color: Colors.blueGrey),
          title: const Text('About UPI Alert'),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          onTap: () => Navigator.pushNamed(context, '/about'),
        ),
      ],
    );
  }

  Widget _buildActionTile(BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: 0.2)),
              gradient: LinearGradient(
                colors: [color.withValues(alpha: 0.05), Colors.white],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ),
                Icon(Icons.play_circle_outline, color: color.withValues(alpha: 0.5), size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavBar(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: 2,
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textDisabled,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        onTap: (index) {
          // Show interstitial ad for screen transitions
          sl<AdManager>().showInterstitialAd(AdContext.screenTransition);
          
          switch (index) {
            case 0:
              Navigator.pushReplacementNamed(context, '/');
              break;
            case 1:
              Navigator.pushReplacementNamed(context, '/transactions');
              break;
            case 2:
              // Already on settings
              break;
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_rounded),
            label: 'Activity',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_suggest_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  // --- Logic Methods ---
  
  void _testVoiceAnnouncement(BuildContext context) async {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('🎤 Testing alert voice...'), duration: Duration(seconds: 1)));
    }
    
    try {
      await sl<TtsService>().testVoice();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Failed: $e'), backgroundColor: Colors.red));
      }
    }
  }

  void _simulatePayment(BuildContext context) async {
    final transactionRepo = sl<TransactionRepository>();
    final transaction = Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      appName: 'GPay',
      amount: 500.0,
      timestamp: DateTime.now(),
      status: TransactionStatus.success,
      senderName: 'Test User',
      upiId: 'test@okaxis',
    );
    
    final result = await transactionRepo.saveTransaction(transaction);
    result.fold(
      (failure) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: ${failure.message}')));
      },
      (_) async {
        await sl<TtsService>().announcePayment(amount: 500.0, appName: 'GPay', senderName: 'Test User');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment simulated!'), backgroundColor: AppColors.success));
        }
      },
    );
  }

  void _testMegaVolume(BuildContext context) async {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('📢 Testing Mega Volume at 150% boost...'),
          backgroundColor: Colors.redAccent,
          duration: Duration(seconds: 2),
        ),
      );
    }
    
    try {
      await sl<TtsService>().testVoice();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Failed: $e'), backgroundColor: Colors.red));
      }
    }
  }
  
}