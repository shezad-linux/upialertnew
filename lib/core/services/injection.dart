import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../features/dashboard/data/datasources/stats_local_datasource.dart';
import '../../features/dashboard/data/repositories/dashboard_repository_impl.dart';
import '../../features/dashboard/domain/repositories/dashboard_repository.dart';
import '../../features/dashboard/domain/usecases/get_stats.dart';
import '../../features/dashboard/domain/usecases/toggle_service.dart';
import '../../features/dashboard/presentation/bloc/dashboard_bloc.dart';
import '../../features/settings/data/datasources/settings_local_datasource.dart';
import '../../features/settings/data/repositories/settings_repository_impl.dart';
import '../../features/settings/domain/repositories/settings_repository.dart';
import '../../features/settings/domain/usecases/get_settings.dart';
import '../../features/settings/domain/usecases/update_settings.dart';
import '../../features/settings/presentation/bloc/settings_bloc.dart';
import '../../features/transactions/data/datasources/transaction_local_datasource.dart';
import '../../features/transactions/data/repositories/transaction_repository_impl.dart';
import '../../features/transactions/domain/repositories/transaction_repository.dart';
import '../../features/transactions/domain/usecases/get_transactions.dart';
import '../../features/transactions/presentation/bloc/transactions_bloc.dart';
import '../../features/payment_listener/data/services/tts_service.dart';
import 'export_service.dart';
import 'ad_manager.dart';
import 'user_preference_manager.dart';
import 'rewarded_ad_manager.dart';
import 'app_lifecycle_manager.dart';
import 'performance_manager.dart';
import 'privacy_manager.dart';
import 'ab_testing_service.dart';
import 'data_isolation_service.dart';
import 'volume_control_service.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // Features - Dashboard
  // Bloc
  sl.registerFactory(
    () => DashboardBloc(
      getStats: sl(),
      toggleService: sl(),
    ),
  );

  // Use cases
  sl.registerLazySingleton(() => GetStats(sl()));
  sl.registerLazySingleton(() => ToggleService(sl()));

  // Repository
  sl.registerLazySingleton<DashboardRepository>(
    () => DashboardRepositoryImpl(
      localDataSource: sl(),
      transactionRepository: sl(),
    ),
  );

  // Data sources
  sl.registerLazySingleton<StatsLocalDataSource>(
    () => StatsLocalDataSourceImpl(
      settingsBox: sl(instanceName: 'settingsBox'),
      transactionsBox: sl(instanceName: 'transactionsBox'),
    ),
  );

  // Features - Transactions
  // Bloc
  sl.registerFactory(() => TransactionsBloc(
    getTransactions: sl(),
    exportService: sl(),
  ));

  // Use cases
  sl.registerLazySingleton(() => GetTransactions(sl()));

  // Repository
  sl.registerLazySingleton<TransactionRepository>(
    () => TransactionRepositoryImpl(localDataSource: sl()),
  );

  // Data sources
  sl.registerLazySingleton<TransactionLocalDataSource>(
    () => TransactionLocalDataSourceImpl(box: sl(instanceName: 'transactionsBox')),
  );

  // Features - Settings
  // Bloc
  sl.registerFactory(() => SettingsBloc(getSettings: sl(), updateSettings: sl()));

  // Use cases
  sl.registerLazySingleton(() => GetSettings(sl()));
  sl.registerLazySingleton(() => UpdateSettings(sl()));

  // Repository
  sl.registerLazySingleton<SettingsRepository>(
    () => SettingsRepositoryImpl(localDataSource: sl()),
  );

  // Data sources
  sl.registerLazySingleton<SettingsLocalDataSource>(
    () => SettingsLocalDataSourceImpl(box: sl(instanceName: 'settingsBox')),
  );

  // Core
  // Core - Hive Boxes
  final settingsBox = await Hive.openBox('settings');
  sl.registerLazySingleton(() => settingsBox, instanceName: 'settingsBox');
  
  final transactionsBox = await Hive.openBox('transactions');
  sl.registerLazySingleton(() => transactionsBox, instanceName: 'transactionsBox');

  // Core - Services
  sl.registerLazySingleton(() => ExportService());
  sl.registerLazySingleton(() => AdManager());
  sl.registerLazySingleton(() => UserPreferenceManager());
  sl.registerLazySingleton(() => RewardedAdManager());
  sl.registerLazySingleton(() => AppLifecycleManager());
  sl.registerLazySingleton(() => PerformanceManager());
  sl.registerLazySingleton(() => PrivacyManager());
  sl.registerLazySingleton(() => ABTestingService());
  sl.registerLazySingleton(() => DataIsolationService());
  sl.registerLazySingleton(() => VolumeControlService());

  // External
  // TTS Service (Singleton)
  sl.registerLazySingleton(() => TtsService());
}
