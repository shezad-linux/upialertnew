import 'package:flutter/material.dart';
import '../../../config/theme/colors.dart';

/// Full-screen payment success overlay
/// Displays when a payment is received for instant visual feedback
class PaymentSuccessOverlay extends StatefulWidget {
  final double amount;
  final String? senderName;
  final String appName;
  final VoidCallback? onDismiss;

  const PaymentSuccessOverlay({
    super.key,
    required this.amount,
    this.senderName,
    required this.appName,
    this.onDismiss,
  });

  @override
  State<PaymentSuccessOverlay> createState() => _PaymentSuccessOverlayState();
}

class _PaymentSuccessOverlayState extends State<PaymentSuccessOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _controller.forward();

    // Auto-dismiss after 4 seconds
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) {
        _controller.reverse().then((_) {
          widget.onDismiss?.call();
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _fadeAnimation.value.clamp(0.0, 1.0),
          child: Container(
            color: AppColors.success.withValues(alpha: 0.95),
            child: SafeArea(
              child: Center(
                child: Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Checkmark icon
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                        child: const Icon(
                          Icons.check,
                          size: 60,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 32),
                      
                      // Payment Received label
                      const Text(
                        'PAYMENT RECEIVED',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 3,
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Amount
                      Text(
                        '₹${_formatAmount(widget.amount)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 64,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Sender info
                      if (widget.senderName != null && widget.senderName!.isNotEmpty)
                        Text(
                          'From ${widget.senderName}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 20,
                          ),
                        ),
                      
                      const SizedBox(height: 8),
                      
                      // App name
                      Text(
                        'via ${widget.appName}',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  String _formatAmount(double amount) {
    if (amount == amount.toInt()) {
      return amount.toInt().toString();
    }
    return amount.toStringAsFixed(2);
  }
}

/// Shows the payment success overlay as a full-screen overlay
void showPaymentSuccessOverlay(
  BuildContext context, {
  required double amount,
  String? senderName,
  required String appName,
}) {
  final overlay = OverlayEntry(
    builder: (context) => PaymentSuccessOverlay(
      amount: amount,
      senderName: senderName,
      appName: appName,
      onDismiss: () {
        // Entry will be removed when animation completes
      },
    ),
  );

  Overlay.of(context).insert(overlay);

  // Remove after animation completes
  Future.delayed(const Duration(milliseconds: 4600), () {
    overlay.remove();
  });
}
