import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../config/theme/colors.dart';
import '../../../../config/theme/text_styles.dart';
import '../../../../core/services/chime_service.dart';
import '../../../../core/services/injection.dart';
import '../../domain/entities/app_settings.dart';
import '../bloc/settings_bloc.dart';
import '../bloc/settings_event.dart';
import '../bloc/settings_state.dart';

/// Merchant Console - Settings specific to Merchant/Soundbox Mode
class MerchantConsoleScreen extends StatelessWidget {
  const MerchantConsoleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<SettingsBloc>()..add(LoadSettings()),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Merchant Console'),
          backgroundColor: AppColors.background,
          elevation: 0,
        ),
        body: BlocBuilder<SettingsBloc, SettingsState>(
          builder: (context, state) {
            if (state.status == SettingsStatus.loading) {
              return const Center(child: CircularProgressIndicator());
            }
            
            final settings = state.settings;
            
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Intro card
                  _buildIntroCard(),
                  const SizedBox(height: 32),
                  
                  // Enable Merchant Mode
                  _buildSectionTitle('Merchant Mode'),
                  _buildToggleTile(
                    context: context,
                    title: 'Enable Merchant Mode',
                    subtitle: 'Optimize app for shop counter use',
                    value: settings.isMerchantModeEnabled,
                    onChanged: (value) => _updateSettings(
                      context,
                      settings.copyWith(isMerchantModeEnabled: value),
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Display Settings
                  _buildSectionTitle('Display'),
                  _buildToggleTile(
                    context: context,
                    title: 'Keep Screen On',
                    subtitle: 'Prevent screen from turning off',
                    value: settings.keepScreenOn,
                    onChanged: (value) => _updateSettings(
                      context,
                      settings.copyWith(keepScreenOn: value),
                    ),
                  ),
                  _buildToggleTile(
                    context: context,
                    title: 'Show Payment Overlay',
                    subtitle: 'Full-screen confirmation on payment',
                    value: settings.showPaymentOverlay,
                    onChanged: (value) => _updateSettings(
                      context,
                      settings.copyWith(showPaymentOverlay: value),
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Chime Selection
                  _buildSectionTitle('Sound'),
                  _buildChimeSelector(context, settings),
                  
                  const SizedBox(height: 16),
                  
                  // Test Chime button
                  _buildTestChimeButton(context, settings.selectedChime),
                  
                  const SizedBox(height: 32),
                  
                  // Launch Merchant Mode button
                  _buildLaunchButton(context),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildIntroCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.success.withValues(alpha: 0.1),
            AppColors.success.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.success.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.storefront_rounded,
              color: AppColors.success,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Replace Your Soundbox',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Large display, audio chimes, and voice announcements for your shop.',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: AppTextStyles.heading3.copyWith(fontSize: 16),
      ),
    );
  }

  Widget _buildToggleTile({
    required BuildContext context,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppColors.success.withValues(alpha: 0.5),
            thumbColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return AppColors.success;
              }
              return Colors.grey[400];
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildChimeSelector(BuildContext context, AppSettings settings) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Alert Chime',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildChimeOption(
                context: context,
                chimeId: 'classic',
                label: 'Classic',
                icon: Icons.music_note,
                isSelected: settings.selectedChime == 'classic',
                onTap: () => _updateSettings(
                  context,
                  settings.copyWith(selectedChime: 'classic'),
                ),
              ),
              const SizedBox(width: 12),
              _buildChimeOption(
                context: context,
                chimeId: 'modern',
                label: 'Modern',
                icon: Icons.campaign,
                isSelected: settings.selectedChime == 'modern',
                onTap: () => _updateSettings(
                  context,
                  settings.copyWith(selectedChime: 'modern'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChimeOption({
    required BuildContext context,
    required String chimeId,
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.success.withValues(alpha: 0.1)
                : Colors.grey.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? AppColors.success
                  : Colors.grey.withValues(alpha: 0.2),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 28,
                color: isSelected ? AppColors.success : Colors.grey,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? AppColors.success : Colors.grey[700],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTestChimeButton(BuildContext context, String selectedChime) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () async {
          final chimeService = ChimeService();
          await chimeService.initialize();
          await chimeService.playChime(selectedChime);
          
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Playing "$selectedChime" chime'),
                duration: const Duration(seconds: 1),
              ),
            );
          }
        },
        icon: const Icon(Icons.play_arrow_rounded),
        label: const Text('Test Chime Sound'),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          side: const BorderSide(color: AppColors.primary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildLaunchButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          Navigator.pushNamed(context, '/merchant');
        },
        icon: const Icon(Icons.storefront_rounded, color: Colors.white),
        label: const Text(
          'Launch Merchant Mode',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.success,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  void _updateSettings(BuildContext context, AppSettings settings) {
    context.read<SettingsBloc>().add(UpdateSettingsEvent(settings));
  }
}
