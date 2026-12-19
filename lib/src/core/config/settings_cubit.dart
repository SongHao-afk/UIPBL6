import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'settings_store.dart';

class SettingsState {
  const SettingsState({
    this.theme = ThemeMode.dark,
    this.error,
    this.saving = false,
  });
  final ThemeMode theme;
  final String? error;
  final bool saving;
}

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this.store)
    : super(
        SettingsState(
          theme: ThemeMode.values.firstWhere(
            (e) => e.name == store.theme,
            orElse: () => ThemeMode.dark,
          ),
        ),
      );
  final SettingsStore store;
  Future<void> setTheme(ThemeMode mode) async {
    if (state.saving) return;
    emit(SettingsState(theme: state.theme, saving: true));
    try {
      await store.saveTheme(mode.name);
      if (!isClosed) emit(SettingsState(theme: mode));
    } catch (_) {
      if (!isClosed) {
        emit(
          SettingsState(
            theme: state.theme,
            error: 'Không lưu được giao diện đã chọn.',
          ),
        );
      }
    }
  }
}
