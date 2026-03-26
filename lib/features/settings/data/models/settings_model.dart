import 'package:hive/hive.dart';
import '../../domain/entities/app_settings.dart';

part 'settings_model.g.dart';

@HiveType(typeId: 1)
class SettingsModel extends AppSettings {
  @HiveField(0)
  @override
  final bool isDarkMode;
  
  @HiveField(1)
  @override
  final bool isVoiceEnabled;
  
  @HiveField(2)
  @override
  final double volume;
  
  @HiveField(3)
  @override
  final double speechRate;
  
  @HiveField(4)
  @override
  final String language;
  
  @HiveField(5)
  @override
  final bool vibrationEnabled;
  
  @HiveField(6)
  @override
  final String? voiceName;
  
  @HiveField(7)
  @override
  final bool isQuietHoursEnabled;
  
  @HiveField(8)
  @override
  final String quietHoursStart;
  
  @HiveField(9)
  @override
  final String quietHoursEnd;
  
  @HiveField(10)
  @override
  final String vibrationPattern;

  @HiveField(11)
  @override
  final AdFrequencyPreference adFrequencyPreference;

  @HiveField(12)
  @override
  final bool adPersonalizationEnabled;

  @HiveField(13)
  @override
  final bool adFeedbackEnabled;

  @HiveField(14)
  @override
  final bool isMerchantModeEnabled;

  @HiveField(15)
  @override
  final bool keepScreenOn;

  @HiveField(16)
  @override
  final String selectedChime;

  @HiveField(17)
  @override
  final bool showPaymentOverlay;

  const SettingsModel({
    required this.isDarkMode,
    required this.isVoiceEnabled,
    required this.volume,
    required this.speechRate,
    required this.language,
    required this.vibrationEnabled,
    this.voiceName,
    required this.isQuietHoursEnabled,
    required this.quietHoursStart,
    required this.quietHoursEnd,
    required this.vibrationPattern,
    required this.adFrequencyPreference,
    required this.adPersonalizationEnabled,
    required this.adFeedbackEnabled,
    required this.isMerchantModeEnabled,
    required this.keepScreenOn,
    required this.selectedChime,
    required this.showPaymentOverlay,
  }) : super(
          isDarkMode: isDarkMode,
          isVoiceEnabled: isVoiceEnabled,
          volume: volume,
          speechRate: speechRate,
          language: language,
          vibrationEnabled: vibrationEnabled,
          voiceName: voiceName,
          isQuietHoursEnabled: isQuietHoursEnabled,
          quietHoursStart: quietHoursStart,
          quietHoursEnd: quietHoursEnd,
          vibrationPattern: vibrationPattern,
          adFrequencyPreference: adFrequencyPreference,
          adPersonalizationEnabled: adPersonalizationEnabled,
          adFeedbackEnabled: adFeedbackEnabled,
          isMerchantModeEnabled: isMerchantModeEnabled,
          keepScreenOn: keepScreenOn,
          selectedChime: selectedChime,
          showPaymentOverlay: showPaymentOverlay,
        );

  factory SettingsModel.fromEntity(AppSettings settings) {
    return SettingsModel(
      isDarkMode: settings.isDarkMode,
      isVoiceEnabled: settings.isVoiceEnabled,
      volume: settings.volume,
      speechRate: settings.speechRate,
      language: settings.language,
      vibrationEnabled: settings.vibrationEnabled,
      voiceName: settings.voiceName,
      isQuietHoursEnabled: settings.isQuietHoursEnabled,
      quietHoursStart: settings.quietHoursStart,
      quietHoursEnd: settings.quietHoursEnd,
      vibrationPattern: settings.vibrationPattern,
      adFrequencyPreference: settings.adFrequencyPreference,
      adPersonalizationEnabled: settings.adPersonalizationEnabled,
      adFeedbackEnabled: settings.adFeedbackEnabled,
      isMerchantModeEnabled: settings.isMerchantModeEnabled,
      keepScreenOn: settings.keepScreenOn,
      selectedChime: settings.selectedChime,
      showPaymentOverlay: settings.showPaymentOverlay,
    );
  }

  factory SettingsModel.defaults() {
    return const SettingsModel(
      isDarkMode: false,
      isVoiceEnabled: true,
      volume: 1.0,
      speechRate: 0.5,
      language: 'en-IN',
      vibrationEnabled: true,
      voiceName: null,
      isQuietHoursEnabled: false,
      quietHoursStart: '22:00',
      quietHoursEnd: '07:00',
      vibrationPattern: 'default',
      adFrequencyPreference: AdFrequencyPreference.normal,
      adPersonalizationEnabled: true,
      adFeedbackEnabled: true,
      isMerchantModeEnabled: false,
      keepScreenOn: false,
      selectedChime: 'classic',
      showPaymentOverlay: true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'isDarkMode': isDarkMode,
      'isVoiceEnabled': isVoiceEnabled,
      'volume': volume,
      'speechRate': speechRate,
      'language': language,
      'vibrationEnabled': vibrationEnabled,
      'voiceName': voiceName,
      'isQuietHoursEnabled': isQuietHoursEnabled,
      'quietHoursStart': quietHoursStart,
      'quietHoursEnd': quietHoursEnd,
      'vibrationPattern': vibrationPattern,
      'adFrequencyPreference': adFrequencyPreference.index,
      'adPersonalizationEnabled': adPersonalizationEnabled,
      'adFeedbackEnabled': adFeedbackEnabled,
      'isMerchantModeEnabled': isMerchantModeEnabled,
      'keepScreenOn': keepScreenOn,
      'selectedChime': selectedChime,
      'showPaymentOverlay': showPaymentOverlay,
    };
  }

  factory SettingsModel.fromJson(Map<String, dynamic> json) {
    return SettingsModel(
      isDarkMode: json['isDarkMode'] as bool? ?? false,
      isVoiceEnabled: json['isVoiceEnabled'] as bool? ?? true,
      volume: (json['volume'] as num?)?.toDouble() ?? 1.0,
      speechRate: (json['speechRate'] as num?)?.toDouble() ?? 0.5,
      language: json['language'] as String? ?? 'en-IN',
      vibrationEnabled: json['vibrationEnabled'] as bool? ?? true,
      voiceName: json['voiceName'] as String?,
      isQuietHoursEnabled: json['isQuietHoursEnabled'] as bool? ?? false,
      quietHoursStart: json['quietHoursStart'] as String? ?? '22:00',
      quietHoursEnd: json['quietHoursEnd'] as String? ?? '07:00',
      vibrationPattern: json['vibrationPattern'] as String? ?? 'default',
      adFrequencyPreference: AdFrequencyPreference.values[json['adFrequencyPreference'] as int? ?? 1],
      adPersonalizationEnabled: json['adPersonalizationEnabled'] as bool? ?? true,
      adFeedbackEnabled: json['adFeedbackEnabled'] as bool? ?? true,
      isMerchantModeEnabled: json['isMerchantModeEnabled'] as bool? ?? false,
      keepScreenOn: json['keepScreenOn'] as bool? ?? false,
      selectedChime: json['selectedChime'] as String? ?? 'classic',
      showPaymentOverlay: json['showPaymentOverlay'] as bool? ?? true,
    );
  }

  @override
  SettingsModel copyWith({
    bool? isDarkMode,
    bool? isVoiceEnabled,
    double? volume,
    double? speechRate,
    String? language,
    bool? vibrationEnabled,
    String? voiceName,
    bool? isQuietHoursEnabled,
    String? quietHoursStart,
    String? quietHoursEnd,
    String? vibrationPattern,
    AdFrequencyPreference? adFrequencyPreference,
    bool? adPersonalizationEnabled,
    bool? adFeedbackEnabled,
    bool? isMerchantModeEnabled,
    bool? keepScreenOn,
    String? selectedChime,
    bool? showPaymentOverlay,
  }) {
    return SettingsModel(
      isDarkMode: isDarkMode ?? this.isDarkMode,
      isVoiceEnabled: isVoiceEnabled ?? this.isVoiceEnabled,
      volume: volume ?? this.volume,
      speechRate: speechRate ?? this.speechRate,
      language: language ?? this.language,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      voiceName: voiceName ?? this.voiceName,
      isQuietHoursEnabled: isQuietHoursEnabled ?? this.isQuietHoursEnabled,
      quietHoursStart: quietHoursStart ?? this.quietHoursStart,
      quietHoursEnd: quietHoursEnd ?? this.quietHoursEnd,
      vibrationPattern: vibrationPattern ?? this.vibrationPattern,
      adFrequencyPreference: adFrequencyPreference ?? this.adFrequencyPreference,
      adPersonalizationEnabled: adPersonalizationEnabled ?? this.adPersonalizationEnabled,
      adFeedbackEnabled: adFeedbackEnabled ?? this.adFeedbackEnabled,
      isMerchantModeEnabled: isMerchantModeEnabled ?? this.isMerchantModeEnabled,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
      selectedChime: selectedChime ?? this.selectedChime,
      showPaymentOverlay: showPaymentOverlay ?? this.showPaymentOverlay,
    );
  }
}
