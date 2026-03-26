import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/injection.dart';
import '../../../../core/services/user_preference_manager.dart';
import '../../../../core/services/rewarded_ad_manager.dart';
import '../../../../core/widgets/banner_ad_widget.dart';
import '../../../../core/services/ad_manager.dart';
import '../../domain/entities/app_settings.dart';
import '../bloc/settings_bloc.dart';
import '../bloc/settings_event.dart';
import '../bloc/settings_state.dart';

class AdPreferencesScreen extends StatefulWidget {
  const AdPreferencesScreen({super.key});

  @override
  State<AdPreferencesScreen> createState() => _AdPreferencesScreenState();
}

class _AdPreferencesScreenState extends State<AdPreferencesScreen> {
  final UserPreferenceManager _userPreferenceManager = sl<UserPreferenceManager>();
  final RewardedAdManager _rewardedAdManager = sl<RewardedAdManager>();
  
  @override
  void initState() {
    super.initState();
    // Initialize managers if not already done
    _initializeManagers();
  }

  Future<void> _initializeManagers() async {
    try {
      if (!_userPreferenceManager.getCurrentProfile().userId.isNotEmpty) {
        await _userPreferenceManager.initialize();
      }
      if (!_rewardedAdManager.isInitialized) {
        await _rewardedAdManager.initialize();
      }
    } catch (e) {
      debugPrint('Failed to initialize ad managers: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<SettingsBloc>()..add(LoadSettings()),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Ad Preferences'),
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        ),
        body: BlocBuilder<SettingsBloc, SettingsState>(
          builder: (context, state) {
            if (state.status == SettingsStatus.loading) {
              return const Center(child: CircularProgressIndicator());
            }

            return ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                // Top banner ad
                const BannerAdWidget(
                  placement: AdPlacement.adPreferencesBottom,
                  margin: EdgeInsets.only(bottom: 16),
                ),
                _buildAdFrequencySection(context, state),
                const SizedBox(height: 24),
                _buildPersonalizationSection(context, state),
                const SizedBox(height: 24),
                _buildRewardedAdsSection(context),
                const SizedBox(height: 24),
                _buildFeedbackSection(context, state),
                const SizedBox(height: 24),
                _buildInfoSection(context),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildAdFrequencySection(BuildContext context, SettingsState state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ad Frequency',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose how often you see ads. Fewer ads means better experience, more ads helps support the app.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ...AdFrequencyPreference.values.map((preference) {
              return RadioListTile<AdFrequencyPreference>(
                title: Text(_getFrequencyTitle(preference)),
                subtitle: Text(_getFrequencyDescription(preference)),
                value: preference,
                groupValue: state.settings.adFrequencyPreference,
                onChanged: (AdFrequencyPreference? value) {
                  if (value != null) {
                    context.read<SettingsBloc>().add(UpdateSettingsEvent(
                      state.settings.copyWith(adFrequencyPreference: value),
                    ));
                    _userPreferenceManager.setFrequencyPreference(value);
                  }
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalizationSection(BuildContext context, SettingsState state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ad Personalization',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Control how ads are personalized for you.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Personalized Ads'),
              subtitle: const Text('Show ads based on your interests'),
              value: state.settings.adPersonalizationEnabled,
              onChanged: (value) {
                context.read<SettingsBloc>().add(UpdateSettingsEvent(
                  state.settings.copyWith(adPersonalizationEnabled: value),
                ));
                _userPreferenceManager.setPersonalizationEnabled(value);
              },
            ),
            if (!state.settings.adPersonalizationEnabled)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  'You\'ll still see ads, but they won\'t be based on your interests.',
                  style: TextStyle(fontSize: 12, color: Colors.orange),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRewardedAdsSection(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Rewarded Ads',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Watch ads to unlock premium features and benefits.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ...RewardBenefit.availableBenefits.map((benefit) {
              return _buildRewardBenefitTile(context, benefit);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildRewardBenefitTile(BuildContext context, RewardBenefit benefit) {
    final isActive = _rewardedAdManager.isBenefitActive(benefit.type);
    final timeRemaining = _rewardedAdManager.getBenefitTimeRemaining(benefit.type);

    return ListTile(
      leading: Icon(
        _getIconData(benefit.iconName),
        color: isActive ? Colors.green : Colors.grey,
      ),
      title: Text(benefit.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(benefit.description),
          if (isActive)
            Text(
              'Active - ${_formatDuration(timeRemaining)} remaining',
              style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
            ),
        ],
      ),
      trailing: ElevatedButton(
        onPressed: isActive ? null : () => _watchRewardedAd(context, benefit.type),
        child: Text(isActive ? 'Active' : 'Watch Ad'),
      ),
    );
  }

  Widget _buildFeedbackSection(BuildContext context, SettingsState state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Feedback',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('Enable Ad Feedback'),
              subtitle: const Text('Help us improve ads by providing feedback'),
              value: state.settings.adFeedbackEnabled,
              onChanged: (value) {
                context.read<SettingsBloc>().add(UpdateSettingsEvent(
                  state.settings.copyWith(adFeedbackEnabled: value),
                ));
              },
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: () => _showFeedbackDialog(context),
              icon: const Icon(Icons.feedback),
              label: const Text('Send Feedback'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoSection(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'About Ads',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ads help keep AlertPay free and support ongoing development. '
              'We carefully balance ad frequency to maintain a great user experience '
              'while ensuring the app remains sustainable.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _showPrivacyInfo(context),
                    child: const Text('Privacy Info'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _showAdChoices(context),
                    child: const Text('Ad Choices'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _getFrequencyTitle(AdFrequencyPreference preference) {
    switch (preference) {
      case AdFrequencyPreference.minimal:
        return 'Minimal Ads';
      case AdFrequencyPreference.normal:
        return 'Normal Ads';
      case AdFrequencyPreference.maximum:
        return 'More Ads';
    }
  }

  String _getFrequencyDescription(AdFrequencyPreference preference) {
    switch (preference) {
      case AdFrequencyPreference.minimal:
        return 'Fewer ads, better experience';
      case AdFrequencyPreference.normal:
        return 'Balanced approach (recommended)';
      case AdFrequencyPreference.maximum:
        return 'More ads, helps support the app';
    }
  }

  IconData _getIconData(String iconName) {
    switch (iconName) {
      case 'block':
        return Icons.block;
      case 'picture_as_pdf':
        return Icons.picture_as_pdf;
      case 'table_chart':
        return Icons.table_chart;
      case 'analytics':
        return Icons.analytics;
      case 'notifications_active':
        return Icons.notifications_active;
      default:
        return Icons.star;
    }
  }

  String _formatDuration(Duration duration) {
    if (duration.inDays > 0) {
      return '${duration.inDays}d ${duration.inHours % 24}h';
    } else if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    } else {
      return '${duration.inMinutes}m';
    }
  }

  Future<void> _watchRewardedAd(BuildContext context, RewardBenefitType benefitType) async {
    try {
      final success = await _rewardedAdManager.showRewardedAdForBenefit(benefitType);
      
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Reward earned! ${RewardBenefit.getBenefitByType(benefitType)?.title}'),
            backgroundColor: Colors.green,
          ),
        );
        setState(() {}); // Refresh UI to show updated status
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to show rewarded ad. Please try again later.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showFeedbackDialog(BuildContext context) {
    final TextEditingController feedbackController = TextEditingController();
    int rating = 3;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Ad Feedback'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('How would you rate your ad experience?'),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  return IconButton(
                    onPressed: () => setState(() => rating = index + 1),
                    icon: Icon(
                      index < rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: feedbackController,
                decoration: const InputDecoration(
                  labelText: 'Additional feedback (optional)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                _userPreferenceManager.submitAdFeedback(
                  adId: 'general_feedback',
                  feedback: feedbackController.text,
                  rating: rating,
                );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Thank you for your feedback!')),
                );
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPrivacyInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacy Information'),
        content: const SingleChildScrollView(
          child: Text(
            'AlertPay respects your privacy:\n\n'
            '• We only collect necessary data for ad functionality\n'
            '• Your payment data is never shared with ad networks\n'
            '• You can opt out of personalized ads anytime\n'
            '• All data is stored securely on your device\n'
            '• We comply with GDPR and other privacy regulations\n\n'
            'For more details, see our Privacy Policy.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAdChoices(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ad Choices'),
        content: const SingleChildScrollView(
          child: Text(
            'You have control over your ad experience:\n\n'
            '• Adjust ad frequency in preferences\n'
            '• Disable personalized ads\n'
            '• Watch rewarded ads for benefits\n'
            '• Provide feedback to improve ads\n'
            '• Report inappropriate ads\n\n'
            'Ads help keep AlertPay free while supporting development.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}