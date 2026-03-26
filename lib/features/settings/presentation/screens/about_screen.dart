import 'package:flutter/material.dart';
import '../../../../config/theme/colors.dart';
import '../../../../config/theme/text_styles.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text('About', style: AppTextStyles.heading2),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 48),
            _buildLogo(),
            const SizedBox(height: 24),
            const Text(
              'UPI Alert',
              style: AppTextStyles.heading1,
            ),
            Text(
              'Version 1.0.4+5',
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 48),
            _buildInfoCard(context),
            const SizedBox(height: 32),
            _buildLinksSection(context),
            const SizedBox(height: 48),
            Text(
              'Made with ❤️ for Indian Merchants',
              style: AppTextStyles.caption.copyWith(color: AppColors.textDisabled),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: const Icon(
        Icons.notifications_active_rounded,
        color: Colors.white,
        size: 64,
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Text(
            'UPI Alert is your personal digital soundbox. It monitors incoming UPI notifications and announces them instantly, so you never miss a payment while busy with customers.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(height: 1.6, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildLinksSection(BuildContext context) {
    return Column(
      children: [
        _buildLinkTile(
          icon: Icons.privacy_tip_rounded,
          title: 'Privacy Policy',
          onTap: () {
            // TODO: Navigate to Privacy Policy URL/Page
          },
        ),
        _buildLinkTile(
          icon: Icons.description_rounded,
          title: 'Terms of Service',
          onTap: () {
            // TODO: Navigate to Terms URL/Page
          },
        ),
        _buildLinkTile(
          icon: Icons.code_rounded,
          title: 'Open Source Licenses',
          onTap: () {
            showLicensePage(context: context);
          },
        ),
      ],
    );
  }

  Widget _buildLinkTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 4),
      leading: Icon(icon, color: AppColors.primary, size: 24),
      title: Text(title, style: AppTextStyles.bodyLarge),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textDisabled),
      onTap: onTap,
    );
  }
}
