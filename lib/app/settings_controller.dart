import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lineable/domain/models.dart';
import 'package:material_ui/material_ui.dart';

/// App-wide preferences (per-Space settings live in each `_meta.md`).
@immutable
class AppSettings {
  const new({
    this.themeMode = ThemeMode.dark,
    this.reduceTransparency = false,
    this.brushedTexture = true,
    this.defaultLayout = GraphLayout.force,
  });

  factory fromJson(Map<String, Object?> json) {
    T pick<T extends Enum>(List<T> values, Object? name, T fallback) =>
        values.where((v) => v.name == name).firstOrNull ?? fallback;
    return AppSettings(
      themeMode: pick(ThemeMode.values, json['themeMode'], ThemeMode.dark),
      reduceTransparency: json['reduceTransparency'] == true,
      brushedTexture: json['brushedTexture'] != false,
      defaultLayout: pick(
        GraphLayout.values,
        json['defaultLayout'],
        GraphLayout.force,
      ),
    );
  }

  final ThemeMode themeMode;
  final bool reduceTransparency;
  final bool brushedTexture;

  /// Layout given to new Spaces.
  final GraphLayout defaultLayout;

  Map<String, Object?> toJson() => {
    'themeMode': themeMode.name,
    'reduceTransparency': reduceTransparency,
    'brushedTexture': brushedTexture,
    'defaultLayout': defaultLayout.name,
  };

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? reduceTransparency,
    bool? brushedTexture,
    GraphLayout? defaultLayout,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      reduceTransparency: reduceTransparency ?? this.reduceTransparency,
      brushedTexture: brushedTexture ?? this.brushedTexture,
      defaultLayout: defaultLayout ?? this.defaultLayout,
    );
  }
}

/// Persists [AppSettings] as JSON. Without a file it only keeps them in
/// memory (tests, first frame before the file is known).
class SettingsStore {
  new({this.file, AppSettings? initial})
    : _current = initial ?? const AppSettings();

  /// Reads [file] synchronously at startup; a missing or broken file yields
  /// the defaults.
  factory load(File file) {
    var settings = const AppSettings();
    try {
      if (file.existsSync()) {
        final json = jsonDecode(file.readAsStringSync());
        if (json is Map<String, Object?>) {
          settings = AppSettings.fromJson(json);
        }
      }
    } on FormatException {
      // Corrupt file: fall back to defaults; it is rewritten on next change.
    } on FileSystemException {
      // Unreadable: same as above.
    }
    return SettingsStore(file: file, initial: settings);
  }

  final File? file;
  AppSettings _current;

  AppSettings get current => _current;

  Future<void> save(AppSettings settings) async {
    _current = settings;
    final target = file;
    if (target == null) return;
    await target.parent.create(recursive: true);
    final temp = File('${target.path}.tmp');
    await temp.writeAsString(jsonEncode(settings.toJson()), flush: true);
    await temp.rename(target.path);
  }
}

final settingsStoreProvider = Provider<SettingsStore>((ref) => SettingsStore());

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(settingsStoreProvider).current;

  void _update(AppSettings next) {
    state = next;
    ref.read(settingsStoreProvider).save(next).ignore();
  }

  void setThemeMode(ThemeMode mode) => _update(state.copyWith(themeMode: mode));

  void setReduceTransparency(bool value) =>
      _update(state.copyWith(reduceTransparency: value));

  void setBrushedTexture(bool value) =>
      _update(state.copyWith(brushedTexture: value));

  void setDefaultLayout(GraphLayout layout) =>
      _update(state.copyWith(defaultLayout: layout));
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);
