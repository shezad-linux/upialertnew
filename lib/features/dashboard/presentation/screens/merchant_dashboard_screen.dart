import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../../config/theme/colors.dart';
import '../../../../core/services/injection.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_event.dart';
import '../../../transactions/domain/entities/transaction.dart';
import '../../../transactions/domain/repositories/transaction_repository.dart';

/// Merchant Dashboard - A kiosk-style view optimized for shop counters
/// Features: Large text, high contrast, always-on screen
class MerchantDashboardScreen extends StatefulWidget {
  const MerchantDashboardScreen({super.key});

  @override
  State<MerchantDashboardScreen> createState() => _MerchantDashboardScreenState();
}

class _MerchantDashboardScreenState extends State<MerchantDashboardScreen> {
  List<Transaction> _recentTransactions = [];
  double _todayTotal = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _enableKioskMode();
    _loadData();
  }

  @override
  void dispose() {
    _disableKioskMode();
    super.dispose();
  }

  void _enableKioskMode() {
    // Keep screen on
    WakelockPlus.enable();
    // Hide system UI for immersive experience
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _disableKioskMode() {
    WakelockPlus.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    try {
      final repo = sl<TransactionRepository>();
      final result = await repo.getTransactions();
      
      result.fold(
        (failure) => debugPrint('Failed to load transactions: ${failure.message}'),
        (transactions) {
          final today = DateTime.now();
          final todayTxns = transactions.where((t) => 
            t.timestamp.year == today.year &&
            t.timestamp.month == today.month &&
            t.timestamp.day == today.day &&
            t.status == TransactionStatus.success
          ).toList();
          
          setState(() {
            _recentTransactions = transactions.take(5).toList();
            _todayTotal = todayTxns.fold(0.0, (sum, t) => sum + t.amount);
            _isLoading = false;
          });
        },
      );
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<SettingsBloc>()..add(LoadSettings()),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
              : Column(
                  children: [
                    _buildHeader(),
                    _buildStatusIndicator(),
                    const Spacer(),
                    _buildLatestPayment(),
                    const Spacer(),
                    _buildTodayTotal(),
                    const SizedBox(height: 24),
                    _buildRecentList(),
                    const SizedBox(height: 16),
                    _buildExitButton(),
                    const SizedBox(height: 16),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'MERCHANT MODE',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: 2,
            ),
          ),
          Text(
            _formatTime(DateTime.now()),
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusIndicator() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PulsingDot(color: AppColors.success),
          const SizedBox(width: 8),
          const Text(
            'SYSTEM ACTIVE',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLatestPayment() {
    if (_recentTransactions.isEmpty) {
      return const Text(
        'Waiting for payments...',
        style: TextStyle(color: Colors.white54, fontSize: 18),
      );
    }

    final latest = _recentTransactions.first;
    return Column(
      children: [
        const Text(
          'LAST PAYMENT',
          style: TextStyle(
            color: Colors.white54,
            fontSize: 14,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '₹${_formatAmount(latest.amount)}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 72,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          latest.senderName ?? latest.appName,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 20,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _formatTimeAgo(latest.timestamp),
          style: const TextStyle(
            color: Colors.white38,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildTodayTotal() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'TODAY\'S TOTAL',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              letterSpacing: 1,
            ),
          ),
          Text(
            '₹${_formatAmount(_todayTotal)}',
            style: const TextStyle(
              color: AppColors.success,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentList() {
    return Container(
      height: 80,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _recentTransactions.length.clamp(0, 5),
        itemBuilder: (context, index) {
          final txn = _recentTransactions[index];
          return Container(
            width: 100,
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '₹${txn.amount.toInt()}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatTimeShort(txn.timestamp),
                  style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildExitButton() {
    return TextButton.icon(
      onPressed: () => Navigator.of(context).pop(),
      icon: const Icon(Icons.close, color: Colors.white54, size: 18),
      label: const Text(
        'EXIT MERCHANT MODE',
        style: TextStyle(
          color: Colors.white54,
          fontSize: 12,
          letterSpacing: 1,
        ),
      ),
    );
  }

  // --- Helpers ---
  String _formatAmount(double amount) {
    if (amount >= 100000) {
      return '${(amount / 100000).toStringAsFixed(1)}L';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(1)}K';
    }
    return amount.toStringAsFixed(0);
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  String _formatTimeShort(DateTime time) {
    return '${time.hour}:${time.minute.toString().padLeft(2, '0')}';
  }

  String _formatTimeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    return '${diff.inHours} hr ago';
  }
}

/// Pulsing dot indicator for active status
class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )..repeat(reverse: true);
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
        return Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color.withValues(alpha: (0.5 + (_controller.value * 0.5)).clamp(0.0, 1.0)),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: (0.3 * _controller.value).clamp(0.0, 1.0)),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ],
          ),
        );
      },
    );
  }
}
