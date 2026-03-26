import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/get_settings.dart';
import '../../domain/usecases/update_settings.dart';
import 'settings_event.dart';
import 'settings_state.dart';

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final GetSettings getSettings;
  final UpdateSettings updateSettings;

  SettingsBloc({
    required this.getSettings,
    required this.updateSettings,
  }) : super(SettingsState.initial()) {
    on<LoadSettings>(_onLoadSettings);
    on<UpdateSettingsEvent>(_onUpdateSettings);
  }

  Future<void> _onLoadSettings(LoadSettings event, Emitter<SettingsState> emit) async {
    emit(state.copyWith(status: SettingsStatus.loading));
    final result = await getSettings();
    result.fold(
      (failure) => emit(state.copyWith(status: SettingsStatus.error, errorMessage: failure.message)),
      (settings) => emit(state.copyWith(status: SettingsStatus.loaded, settings: settings)),
    );
  }

  Future<void> _onUpdateSettings(UpdateSettingsEvent event, Emitter<SettingsState> emit) async {
    // Optimistic update
    emit(state.copyWith(settings: event.settings));
    final result = await updateSettings(event.settings);
    result.fold(
      (failure) {
        // Revert on failure (would need previous state or reload)
        // For now just show error
        emit(state.copyWith(status: SettingsStatus.error, errorMessage: failure.message));
      },
      (_) {
        // Success, nothing to do as we optimistically updated
      },
    );
  }
}
