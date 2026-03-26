import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../../../../config/theme/colors.dart';
import '../../../../config/theme/text_styles.dart';
import '../../../../core/widgets/banner_ad_widget.dart';
import '../../../../core/services/ad_manager.dart';
import '../../../../core/services/injection.dart';
import '../bloc/dashboard_bloc.dart';
import '../bloc/dashboard_event.dart';
import '../bloc/dashboard_state.dart';
import '../widgets/period_selector.dart';
import '../widgets/recent_transactions.dart';
import '../widgets/service_status_card.dart';
import '../widgets/stats_card.dart';
import '../widgets/income_chart_widget.dart';
import '../widgets/app_distribution_chart.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    // Load data only once when screen is first created
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<DashboardBloc>()
          ..add(const LoadDashboardStats(period: DashboardPeriod.today))
          ..add(CheckServiceStatus());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return const DashboardView();
  }
}

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: false,
        title: Text(
          'UPI Alert',
          style: AppTextStyles.heading2.copyWith(fontSize: 22),
        ),
        actions: [
          // Merchant Mode button
          Container(
            margin: const EdgeInsets.only(right: 4),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: IconButton(
              icon: const Icon(Icons.storefront_rounded, color: AppColors.success),
              tooltip: 'Merchant Mode',
              onPressed: () {
                Navigator.pushNamed(context, '/merchant');
              },
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.05),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.notifications_none_rounded, color: AppColors.textPrimary),
              onPressed: () {},
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocBuilder<DashboardBloc, DashboardState>(
          builder: (context, state) {
            // Handle error state if stats are null
            if (state.status == DashboardStatus.error && state.stats == null) {
              return _buildErrorState(context, state);
            }
            
            // Handle empty state if stats are null and not loading
            if (state.status != DashboardStatus.loading && state.stats == null) {
              return _buildEmptyState(context);
            }

            return Stack(
              children: [
                RefreshIndicator(
                  onRefresh: () async {
                    final bloc = context.read<DashboardBloc>();
                    bloc.add(LoadDashboardStats(period: state.selectedPeriod));
                    await bloc.stream.firstWhere((s) => s.status != DashboardStatus.loading);
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top banner ad
                        const BannerAdWidget(
                          placement: AdPlacement.dashboardTop,
                          margin: EdgeInsets.only(bottom: 24),
                        ),
                        
                        ServiceStatusCard(
                          isEnabled: state.isServiceEnabled,
                          onToggle: (value) {
                            context.read<DashboardBloc>().add(ToggleServiceEvent(value));
                          },
                        ),
                        
                        const SizedBox(height: 32),
                        
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Overview',
                              style: AppTextStyles.heading3.copyWith(fontSize: 22),
                            ),
                            Text(
                              'Your payment performance',
                              style: AppTextStyles.bodySmall,
                            ),
                            const SizedBox(height: 16),
                            PeriodSelector(
                              selectedPeriod: state.selectedPeriod,
                              onPeriodChanged: (period) {
                                context.read<DashboardBloc>().add(LoadDashboardStats(period: period));
                              },
                            ),
                          ],
                        ),
                        
                        if (state.stats != null) ...[
                          const SizedBox(height: 24),
                          _buildStatsGrid(context, state),
                          const SizedBox(height: 32),
                          _buildCharts(state),
                          const SizedBox(height: 32),
                          _buildRecentActivity(context),
                        ],
                        
                        // Banner ad at the bottom of the dashboard
                        const BannerAdWidget(
                          placement: AdPlacement.dashboardBottom,
                          margin: EdgeInsets.only(top: 24, bottom: 32),
                        ),
                      ],
                    ),
                  ),
                ),
                
                // Non-intrusive loading overlay
                if (state.status == DashboardStatus.loading)
                  Positioned.fill(
                    child: Container(
                      color: AppColors.background.withValues(alpha: 0.3),
                      child: const Center(
                        child: CircularProgressIndicator(),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: Container(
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
          currentIndex: 0,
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
                // Already on dashboard
                break;
              case 1:
                Navigator.pushReplacementNamed(context, '/transactions');
                break;
              case 2:
                Navigator.pushReplacementNamed(context, '/settings');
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
      ),
    );
  }

  Widget _buildStatsGrid(BuildContext context, DashboardState state) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 600 ? 4 : 2;
        return AnimationLimiter(
          child: GridView.count(
            crossAxisCount: crossAxisCount,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: crossAxisCount == 4 ? 1.2 : 1.0,
            children: AnimationConfiguration.toStaggeredList(
              duration: const Duration(milliseconds: 375),
              childAnimationBuilder: (widget) => FadeInAnimation(child: widget),
              children: [
                StatsCard(
                  title: 'Total Balance',
                  value: '₹${state.stats?.totalBalance.toStringAsFixed(0) ?? "0"}',
                  icon: Icons.account_balance_wallet_rounded,
                  color: AppColors.primary,
                ),
                StatsCard(
                  title: 'Period Income',
                  value: '₹${state.stats?.periodIncome.toStringAsFixed(0) ?? "0"}',
                  icon: Icons.trending_up_rounded,
                  color: AppColors.success,
                ),
                StatsCard(
                  title: 'Active Alerts',
                  value: '${state.stats?.activeAlerts ?? 0}',
                  icon: Icons.notifications_active_rounded,
                  color: AppColors.warning,
                ),
                StatsCard(
                  title: 'Service Status',
                  value: (state.stats?.isServiceActive ?? false) ? 'Active' : 'Inactive',
                  icon: Icons.verified_user_rounded,
                  color: (state.stats?.isServiceActive ?? false) ? AppColors.primary : AppColors.error,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCharts(DashboardState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (state.dailyIncome.isNotEmpty) ...[
          Text(
            'Income Trend',
            style: AppTextStyles.heading3,
          ),
          const SizedBox(height: 16),
          IncomeChartWidget(dailyIncome: state.dailyIncome),
          const SizedBox(height: 36),
        ],
        if (state.appDistribution.isNotEmpty) ...[
          Text(
            'Distribution',
            style: AppTextStyles.heading3,
          ),
          const SizedBox(height: 16),
          AppDistributionChart(appCounts: state.appDistribution),
        ],
      ],
    );
  }

  Widget _buildRecentActivity(BuildContext context) {
    return const RecentTransactions();
  }

  Widget _buildErrorState(BuildContext context, DashboardState state) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 80,
              color: Colors.red[300],
            ),
            const SizedBox(height: 24),
            const Text(
              'Something went wrong',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              state.errorMessage ?? 'Unable to load dashboard data',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                context.read<DashboardBloc>().add(
                  LoadDashboardStats(period: state.selectedPeriod),
                );
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.dashboard_outlined,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 24),
            const Text(
              'Welcome to UPI Alert',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Your payment dashboard will appear here once you start receiving transactions',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pushNamed(context, '/settings');
              },
              icon: const Icon(Icons.settings),
              label: const Text('Configure Settings'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
