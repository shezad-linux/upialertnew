import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'config/routes/app_router.dart';
import 'config/theme/app_theme.dart';
import 'core/services/injection.dart' as di;
import 'core/services/app_initializer.dart';
import 'core/services/notification_listener/notification_listener_service.dart';
import 'features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'features/settings/presentation/bloc/settings_bloc.dart';
import 'features/settings/presentation/bloc/settings_event.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  debugPrint('🚀 UPI Alert starting...');
  
  await AppInitializer.initialize();
  
  runApp(const UpiAlertApp());
}

class UpiAlertApp extends StatelessWidget {
  const UpiAlertApp({super.key});

  Future<String> _getInitialRoute() async {
    try {
      // Check if this is first launch
      final prefs = await SharedPreferences.getInstance();
      final hasCompletedOnboarding = prefs.getBool('onboarding_completed') ?? false;
      
      if (!hasCompletedOnboarding) {
        return AppRouter.onboarding;
      }
      
      // Check notification listener permission (safe, doesn't trigger popups)
      // This is the only permission we check at startup
      try {
        final hasPermission = await NotificationListenerService.hasNotificationPermission();
        if (!hasPermission) {
          return AppRouter.onboarding;
        }
      } catch (e) {
        debugPrint('Error checking notification permission: $e');
        // If check fails, go to onboarding to be safe
        return AppRouter.onboarding;
      }
      
      return AppRouter.dashboard;
    } catch (e) {
      debugPrint('Error getting initial route: $e');
      return AppRouter.onboarding;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _getInitialRoute(),
      builder: (context, snapshot) {
        // Show loading screen while checking route
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const MaterialApp(
            home: Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            ),
          );
        }
        
        // Get initial route with fallback
        final initialRoute = snapshot.data ?? AppRouter.onboarding;
        
        return MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => di.sl<DashboardBloc>()),
            BlocProvider(create: (_) => di.sl<SettingsBloc>()..add(LoadSettings())),
          ],
          child: MaterialApp(
            title: 'UPI Alert',
            theme: AppTheme.lightTheme,
            themeMode: ThemeMode.light, // Always use light theme
            onGenerateRoute: AppRouter.generateRoute,
            initialRoute: initialRoute,
            debugShowCheckedModeBanner: false,
          ),
        );
      },
    );
  }
}

