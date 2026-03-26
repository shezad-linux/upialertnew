import 'package:flutter/material.dart';
import '../../../../config/theme/colors.dart';
import '../../../../config/theme/text_styles.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text('Help & Support', style: AppTextStyles.heading2),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildHeroSection(),
          const SizedBox(height: 32),
          _buildSectionTitle('Getting Started'),
          _buildHelpTile(
            context,
            icon: Icons.notifications_active_rounded,
            title: 'Enable Notifications',
            description: 'Ensure your UPI apps (GPay, PhonePe, Paytm) have "Lock screen notifications" and "Show content" enabled.',
          ),
          _buildHelpTile(
            context,
            icon: Icons.record_voice_over_rounded,
            title: 'Voice Setup',
            description: 'Go to Settings to choose your preferred language and voice for payment announcements.',
          ),
          const SizedBox(height: 24),
          _buildSectionTitle('Troubleshooting'),
          _buildHelpTile(
            context,
            icon: Icons.battery_saver_rounded,
            title: 'Service Stopping?',
            description: 'Android may kill background services to save battery. Disable battery optimization for UPI Alert in your phone settings.',
          ),
          _buildHelpTile(
            context,
            icon: Icons.volume_off_rounded,
            title: 'No Sound?',
            description: 'Check if your Media Volume is up. Some phones require "Do Not Disturb" to be off for the app to speak.',
          ),
          const SizedBox(height: 24),
          _buildSectionTitle('Privacy'),
          _buildHelpTile(
            context,
            icon: Icons.security_rounded,
            title: 'Is my data safe?',
            description: 'Yes. All payment data is processed and stored locally on your device. We never upload your transaction history to any server.',
          ),
          const SizedBox(height: 40),
          _buildContactButton(),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildHeroSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Column(
        children: [
          Icon(Icons.help_outline_rounded, color: Colors.white, size: 48),
          SizedBox(height: 16),
          Text(
            'How can we help you?',
            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Find answers to common questions and learn how to get the most out of UPI Alert.',
            style: TextStyle(color: Colors.white70, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, left: 4),
      child: Text(
        title,
        style: AppTextStyles.heading3.copyWith(color: AppColors.primary),
      ),
    );
  }

  Widget _buildHelpTile(BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: AppTextStyles.bodySmall.copyWith(height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactButton() {
    return Center(
      child: Column(
        children: [
          Text(
            'Still have questions?',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () {
              // TODO: Implement contact email
            },
            icon: const Icon(Icons.email_rounded),
            label: const Text('Contact Support'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              textStyle: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
