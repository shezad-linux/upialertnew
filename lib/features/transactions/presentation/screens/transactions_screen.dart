import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../../../../core/services/injection.dart';
import '../../../../core/widgets/banner_ad_widget.dart';
import '../../../../config/theme/colors.dart';
import '../../../../config/theme/text_styles.dart';
import '../../../../core/services/ad_manager.dart';
import '../bloc/transactions_bloc.dart';
import '../bloc/transactions_event.dart';
import '../bloc/transactions_state.dart';
import '../widgets/transaction_card.dart';
import '../widgets/filter_bottom_sheet.dart';

class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<TransactionsBloc>()..add(const LoadTransactions()),
      child: const TransactionsView(),
    );
  }
}

class TransactionsView extends StatefulWidget {
  const TransactionsView({super.key});

  @override
  State<TransactionsView> createState() => _TransactionsViewState();
}

class _TransactionsViewState extends State<TransactionsView> {
  final TextEditingController _searchController = TextEditingController();
  final ValueNotifier<bool> _showClearIcon = ValueNotifier(false);
  final ValueNotifier<bool> _isSearching = ValueNotifier(false);
  Timer? _debounce;
  final AdManager _adManager = sl<AdManager>();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      _showClearIcon.value = _searchController.text.isNotEmpty;
    });
    
    // Show interstitial ad when entering transactions screen
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _adManager.showInterstitialAd(AdContext.transactionView);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _showClearIcon.dispose();
    _isSearching.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    // Show local loading state immediately
    _isSearching.value = true;
    
    // Show interstitial ad for search action
    if (query.isNotEmpty) {
      _adManager.showInterstitialAd(AdContext.searchAction);
    }
    
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) {
        context.read<TransactionsBloc>().add(SearchTransactions(query));
        // Hide local loader once request is sent
        _isSearching.value = false;
      }
    });
  }

  /// Handles Pull-to-Refresh by waiting for BLoC status to change
  Future<void> _handleRefresh() async {
    final bloc = context.read<TransactionsBloc>();
    final completer = Completer<void>();
    
    // Listen for the loading state to finish
    late final StreamSubscription subscription;
    subscription = bloc.stream.listen((state) {
      if (state.status != TransactionsStatus.loading && !completer.isCompleted) {
        completer.complete();
        subscription.cancel();
      }
    });
    
    bloc.add(const LoadTransactions());
    
    // Timeout safety in case something goes wrong
    await completer.future.timeout(const Duration(seconds: 10), onTimeout: () {
      subscription.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    // GestureDetector handles dismissing keyboard on tap outside
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: _buildAppBar(context),
        body: Column(
          children: [
            // Top banner ad
            const BannerAdWidget(
              placement: AdPlacement.transactionListTop,
              margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            _buildSearchField(),
            Expanded(child: _buildBody()),
            // Bottom banner ad
            const BannerAdWidget(
              placement: AdPlacement.transactionListBottom,
              margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
          ],
        ),
        bottomNavigationBar: _buildBottomNavBar(context),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      centerTitle: false,
      title: Text(
        'Transactions',
        style: AppTextStyles.heading2.copyWith(fontSize: 22),
      ),
      actions: [
        BlocBuilder<TransactionsBloc, TransactionsState>(
          builder: (context, state) {
            // FIX: Use !state.filters.isEmpty to avoid "getter not defined" error
            final hasFilters = !state.filters.isEmpty;

            return Container(
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: hasFilters ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: Icon(
                  Icons.filter_list_rounded,
                  color: hasFilters ? AppColors.primary : AppColors.textPrimary,
                ),
                onPressed: () => _showFilterSheet(context, state),
              ),
            );
          },
        ),
      ],
    );
  }

  void _showFilterSheet(BuildContext context, TransactionsState state) {
    // Show interstitial ad for filter action
    _adManager.showInterstitialAd(AdContext.filterAction);
    
    final bloc = context.read<TransactionsBloc>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) => BlocProvider.value(
        value: bloc,
        child: FilterBottomSheet(
          currentFilters: state.filters,
          onApply: (filters) => bloc.add(ApplyFilters(filters)),
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: ValueListenableBuilder<bool>(
        valueListenable: _showClearIcon,
        builder: (context, showClear, _) {
          return TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search transactions...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: AppColors.primary, width: 2),
              ),
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              suffixIcon: _buildSearchSuffix(showClear),
            ),
            onChanged: _onSearchChanged,
          );
        },
      ),
    );
  }

  Widget _buildSearchSuffix(bool showClear) {
    return ValueListenableBuilder<bool>(
      valueListenable: _isSearching,
      builder: (context, isSearching, _) {
        if (isSearching) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }
        return showClear
            ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _searchController.clear();
                  context.read<TransactionsBloc>().add(const SearchTransactions(''));
                },
              )
            : const SizedBox.shrink();
      },
    );
  }

  Widget _buildBody() {
    return BlocBuilder<TransactionsBloc, TransactionsState>(
      builder: (context, state) {
        if (state.status == TransactionsStatus.loading) {
          return const Center(child: CircularProgressIndicator());
        } 
        
        if (state.status == TransactionsStatus.error) {
          return _buildErrorState(state.errorMessage);
        } 
        
        if (state.transactions.isEmpty) {
          return _buildEmptyState(state);
        }

        return RefreshIndicator(
          onRefresh: _handleRefresh,
          child: AnimationLimiter(
            child: ListView.separated(
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: state.transactions.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                return AnimationConfiguration.staggeredList(
                  position: index,
                  duration: const Duration(milliseconds: 375),
                  child: SlideAnimation(
                    verticalOffset: 50.0,
                    child: FadeInAnimation(
                      child: TransactionCard(transaction: state.transactions[index]),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildErrorState(String? message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.red),
          const SizedBox(height: 8),
          Text(message ?? 'Error loading transactions'),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => context.read<TransactionsBloc>().add(const LoadTransactions()),
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          )
        ],
      ),
    );
  }

  Widget _buildEmptyState(TransactionsState state) {
    // FIX: Use !isEmpty here as well
    final isFiltered = !state.filters.isEmpty || _searchController.text.isNotEmpty;
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 40), // Add top spacing
          Icon(
            isFiltered ? Icons.filter_list_off : Icons.inbox_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            isFiltered ? 'No Matching Transactions' : 'No Transactions Yet',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isFiltered
                ? 'Try adjusting your filters or search'
                : 'Your payment transactions will appear here',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          if (isFiltered) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                _searchController.clear();
                context.read<TransactionsBloc>().add(ClearFilters());
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Reset All'),
            ),
          ],

          const SizedBox(height: 40), // Add bottom spacing
        ],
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
        currentIndex: 1,
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textDisabled,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        onTap: (index) {
          // Show interstitial ad for screen transitions
          _adManager.showInterstitialAd(AdContext.screenTransition);
          
          switch (index) {
            case 0:
              Navigator.pushReplacementNamed(context, '/');
              break;
            case 1:
              // Already on transactions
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
    );
  }
}