import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// App appearance preferences. Persistence arrives with the vault (phase 1).
@immutable
class AppSettings {
  const new({
    this.themeMode = ThemeMode.dark,
    this.reduceTransparency = false,
    this.brushedTexture = true,
  });

  final ThemeMode themeMode;
  final bool reduceTransparency;
  final bool brushedTexture;

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? reduceTransparency,
    bool? brushedTexture,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      reduceTransparency: reduceTransparency ?? this.reduceTransparency,
      brushedTexture: brushedTexture ?? this.brushedTexture,
    );
  }
}

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => const AppSettings();

  void setThemeMode(ThemeMode mode) => state = state.copyWith(themeMode: mode);

  void setReduceTransparency(bool value) =>
      state = state.copyWith(reduceTransparency: value);

  void setBrushedTexture(bool value) =>
      state = state.copyWith(brushedTexture: value);
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);
