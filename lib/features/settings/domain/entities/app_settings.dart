import 'package:equatable/equatable.dart';

/// Enum for ad frequency preferences
enum AdFrequencyPreference {
  minimal,  // Fewer ads, better UX
  normal,   // Balanced approach
  maximum   // More ads, higher revenue
}

class AppSettings extends Equatable {
  final bool isDarkMode;
  final bool isVoiceEnabled;
  final double volume;
  final double speechRate;
  final String language;
  final bool vibrationEnabled;
  final String? voiceName;
  final bool isQuietHoursEnabled;
  final String quietHoursStart;
  final String quietHoursEnd;
  final String vibrationPattern;
  
  // Ad-related settings
  final AdFrequencyPreference adFrequencyPreference;
  final bool adPersonalizationEnabled;
  final bool adFeedbackEnabled;
  
  // Merchant Mode settings
  final bool isMerchantModeEnabled;
  final bool keepScreenOn;
  final String selectedChime;
  final bool showPaymentOverlay;

  const AppSettings({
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
  });

  factory AppSettings.defaults() {
    return const AppSettings(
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

  AppSettings copyWith({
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
    return AppSettings(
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

  bool get isInQuietHours {
    if (!isQuietHoursEnabled) return false;
    
    final now = DateTime.now();
    final startParts = quietHoursStart.split(':');
    final endParts = quietHoursEnd.split(':');
    
    final start = DateTime(now.year, now.month, now.day, int.parse(startParts[0]), int.parse(startParts[1]));
    var end = DateTime(now.year, now.month, now.day, int.parse(endParts[0]), int.parse(endParts[1]));
    
    // If end time is before start time, it means it ends the next day (e.g. 22:00 to 07:00)
    // However, for simple "is current time in range" check:
    // If start > end (overnight):
    //   Current time is in range if:
    //     (now >= start) OR (now < end)
    // If start < end (same day):
    //   Current time is in range if:
    //     (now >= start) AND (now < end)
    
    if (start.hour > end.hour || (start.hour == end.hour && start.minute > end.minute)) {
       return now.hour > start.hour || (now.hour == start.hour && now.minute >= start.minute) ||
              now.hour < end.hour || (now.hour == end.hour && now.minute < end.minute);
    } else {
       return (now.hour > start.hour || (now.hour == start.hour && now.minute >= start.minute)) &&
              (now.hour < end.hour || (now.hour == end.hour && now.minute < end.minute));
    }
  }

  @override
  List<Object?> get props => [
        isDarkMode,
        isVoiceEnabled,
        volume,
        speechRate,
        language,
        vibrationEnabled,
        voiceName,
        isQuietHoursEnabled,
        quietHoursStart,
        quietHoursEnd,
        vibrationPattern,
        adFrequencyPreference,
        adPersonalizationEnabled,
        adFeedbackEnabled,
        isMerchantModeEnabled,
        keepScreenOn,
        selectedChime,
        showPaymentOverlay,
      ];
}
