import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/settings_model.dart';

abstract class SettingsLocalDataSource {
  Future<SettingsModel> getSettings();
  Future<void> cacheSettings(SettingsModel settings);
}

class SettingsLocalDataSourceImpl implements SettingsLocalDataSource {
  final Box box;
  static const String _settingsKey = 'app_settings';

  SettingsLocalDataSourceImpl({required this.box});

  @override
  Future<SettingsModel> getSettings() async {
    try {
      final settingsData = box.get(_settingsKey);
      if (settingsData != null) {
        if (settingsData is Map) {
          return SettingsModel.fromJson(Map<String, dynamic>.from(settingsData));
        } else {
          return settingsData as SettingsModel;
        }
      } else {
        // Return defaults if not found
        return SettingsModel.defaults();
      }
    } catch (e) {
      throw CacheException();
    }
  }

  @override
  Future<void> cacheSettings(SettingsModel settings) async {
    try {
      await box.put(_settingsKey, settings);
    } catch (e) {
      throw CacheException();
    }
  }
}
