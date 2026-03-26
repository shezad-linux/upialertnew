// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class SettingsModelAdapter extends TypeAdapter<SettingsModel> {
  @override
  final int typeId = 1;

  @override
  SettingsModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SettingsModel(
      isDarkMode: fields[0] as bool,
      isVoiceEnabled: fields[1] as bool,
      volume: fields[2] as double,
      speechRate: fields[3] as double,
      language: fields[4] as String,
      vibrationEnabled: fields[5] as bool,
      voiceName: fields[6] as String?,
      isQuietHoursEnabled: fields[7] as bool,
      quietHoursStart: fields[8] as String,
      quietHoursEnd: fields[9] as String,
      vibrationPattern: fields[10] as String,
      adFrequencyPreference: fields[11] as AdFrequencyPreference,
      adPersonalizationEnabled: fields[12] as bool,
      adFeedbackEnabled: fields[13] as bool,
      isMerchantModeEnabled: fields[14] as bool,
      keepScreenOn: fields[15] as bool,
      selectedChime: fields[16] as String,
      showPaymentOverlay: fields[17] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, SettingsModel obj) {
    writer
      ..writeByte(18)
      ..writeByte(0)
      ..write(obj.isDarkMode)
      ..writeByte(1)
      ..write(obj.isVoiceEnabled)
      ..writeByte(2)
      ..write(obj.volume)
      ..writeByte(3)
      ..write(obj.speechRate)
      ..writeByte(4)
      ..write(obj.language)
      ..writeByte(5)
      ..write(obj.vibrationEnabled)
      ..writeByte(6)
      ..write(obj.voiceName)
      ..writeByte(7)
      ..write(obj.isQuietHoursEnabled)
      ..writeByte(8)
      ..write(obj.quietHoursStart)
      ..writeByte(9)
      ..write(obj.quietHoursEnd)
      ..writeByte(10)
      ..write(obj.vibrationPattern)
      ..writeByte(11)
      ..write(obj.adFrequencyPreference)
      ..writeByte(12)
      ..write(obj.adPersonalizationEnabled)
      ..writeByte(13)
      ..write(obj.adFeedbackEnabled)
      ..writeByte(14)
      ..write(obj.isMerchantModeEnabled)
      ..writeByte(15)
      ..write(obj.keepScreenOn)
      ..writeByte(16)
      ..write(obj.selectedChime)
      ..writeByte(17)
      ..write(obj.showPaymentOverlay);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SettingsModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
