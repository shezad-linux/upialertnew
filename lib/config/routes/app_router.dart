import 'package:flutter/material.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/merchant_dashboard_screen.dart';
import '../../features/transactions/presentation/screens/transactions_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/settings/presentation/screens/permissions_screen.dart';
import '../../features/settings/presentation/screens/merchant_console_screen.dart';
import '../../features/settings/presentation/screens/help_screen.dart';
import '../../features/settings/presentation/screens/about_screen.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/debug/settings_test_screen.dart';
import '../../features/debug/ad_debug_screen.dart';

class AppRouter {
  static const String onboarding = '/onboarding';
  static const String dashboard = '/';
  static const String transactions = '/transactions';
  static const String settings = '/settings';
  static const String permissions = '/permissions';
  static const String debug = '/debug';
  static const String adDebug = '/ad-debug';
  static const String merchantDashboard = '/merchant';
  static const String merchantConsole = '/merchant-console';
  static const String help = '/help';
  static const String about = '/about';

  static Route<dynamic> generateRoute(RouteSettings routeSettings) {
    switch (routeSettings.name) {
      case onboarding:
        return MaterialPageRoute(builder: (_) => const OnboardingPage());
      case dashboard:
        return MaterialPageRoute(builder: (_) => const DashboardScreen());
      case merchantDashboard:
        return MaterialPageRoute(builder: (_) => const MerchantDashboardScreen());
      case merchantConsole:
        return MaterialPageRoute(builder: (_) => const MerchantConsoleScreen());
      case transactions:
        return MaterialPageRoute(builder: (_) => const TransactionsScreen());
      case settings:
        return MaterialPageRoute(builder: (_) => const SettingsScreen());
      case permissions:
        return MaterialPageRoute(builder: (_) => const PermissionsScreen());
      case help:
        return MaterialPageRoute(builder: (_) => const HelpScreen());
      case about:
        return MaterialPageRoute(builder: (_) => const AboutScreen());
      case debug:
        return MaterialPageRoute(builder: (_) => const SettingsTestScreen());
      case adDebug:
        return MaterialPageRoute(builder: (_) => const AdDebugScreen());
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(child: Text('No route defined for ${routeSettings.name}')),
          ),
        );
    }
  }
}
