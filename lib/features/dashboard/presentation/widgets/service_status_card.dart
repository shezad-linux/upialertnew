import 'package:flutter/material.dart';
import '../../../../config/theme/colors.dart';
import '../../../../config/theme/text_styles.dart';

class ServiceStatusCard extends StatefulWidget {
  final bool isEnabled;
  final bool isLoading;
  final ValueChanged<bool> onToggle;

  const ServiceStatusCard({
    super.key,
    required this.isEnabled,
    this.isLoading = false,
    required this.onToggle,
  });

  @override
  State<ServiceStatusCard> createState() => _ServiceStatusCardState();
}

class _ServiceStatusCardState extends State<ServiceStatusCard> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
    _pulseAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = AppColors.success;
    
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: (widget.isEnabled ? activeColor : Colors.grey).withValues(alpha: 0.12),
            blurRadius: 30,
            offset: const Offset(0, 10),
            spreadRadius: -5,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: (widget.isEnabled ? activeColor : Colors.grey).withValues(alpha: 0.1),
          width: 1.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // Subtle Background Gradient
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: widget.isEnabled
                        ? [activeColor.withValues(alpha: 0.05), AppColors.surface]
                        : [Colors.grey.withValues(alpha: 0.03), AppColors.surface],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
            
            // Decorative shapes
            Positioned(
              right: -20,
              top: -20,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (widget.isEnabled ? activeColor : Colors.grey).withValues(alpha: 0.03),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  _buildStatusIndicator(activeColor),
                  const SizedBox(width: 20),
                  Expanded(child: _buildTextInfo()),
                  const SizedBox(width: 12),
                  _buildToggleControl(activeColor),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusIndicator(Color activeColor) {
    return Stack(
      alignment: Alignment.center,
      children: [
        if (widget.isEnabled)
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Container(
                width: 56 * _pulseAnimation.value,
                height: 56 * _pulseAnimation.value,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: activeColor.withValues(alpha: 1.0 - _pulseAnimation.value),
                    width: 2,
                  ),
                ),
              );
            },
          ),
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: widget.isEnabled
                ? activeColor.withValues(alpha: 0.15)
                : Colors.grey.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            widget.isEnabled
                ? Icons.shield_rounded
                : Icons.shield_outlined,
            color: widget.isEnabled ? activeColor : Colors.grey[400],
            size: 26,
          ),
        ),
      ],
    );
  }

  Widget _buildTextInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.isEnabled ? 'Monitoring Active' : 'Monitoring Paused',
          style: AppTextStyles.heading3.copyWith(
            fontSize: 18,
            color: widget.isEnabled ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.isEnabled
              ? 'App is listening for payments'
              : 'Payment alerts are currently disabled',
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondary.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }

  Widget _buildToggleControl(Color activeColor) {
    if (widget.isLoading) {
      return const SizedBox(
        width: 32,
        height: 32,
        child: CircularProgressIndicator(strokeWidth: 3),
      );
    }

    return Transform.scale(
      scale: 1.2,
      child: Switch.adaptive(
        value: widget.isEnabled,
        onChanged: widget.onToggle,
        activeThumbColor: Colors.white,
        activeTrackColor: activeColor,
        inactiveThumbColor: Colors.white,
        inactiveTrackColor: Colors.grey[300],
      ),
    );
  }
}
