import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:anilord/core/constants/storage_keys.dart';
import 'package:anilord/core/utils/preferences.dart';

/// The appearances Anilord supports: follow the system, light, dark, or true
/// black for AMOLED screens.
enum AppThemeMode { system, light, dark, black }

extension AppThemeModeX on AppThemeMode {
  /// The Material switch used to choose between the light and dark palettes.
  ThemeMode get themeMode => switch (this) {
    AppThemeMode.system => ThemeMode.system,
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark || AppThemeMode.black => ThemeMode.dark,
  };

  /// Whether the true black palette should be used instead of charcoal.
  bool get isBlack => this == AppThemeMode.black;

  static AppThemeMode fromName(String? name) => AppThemeMode.values
      .firstWhere((mode) => mode.name == name, orElse: () => AppThemeMode.system);
}

final themeControllerProvider = NotifierProvider<ThemeController, AppThemeMode>(
  ThemeController.new,
);

/// Owns the active appearance and persists it across launches.
class ThemeController extends Notifier<AppThemeMode> {
  @override
  AppThemeMode build() {
    final String? stored = ref
        .read(sharedPreferencesProvider)
        .getString(StorageKeys.themeMode);
    return AppThemeModeX.fromName(stored);
  }

  Future<void> select(AppThemeMode mode) async {
    if (mode == state) return;
    state = mode;
    await ref
        .read(sharedPreferencesProvider)
        .setString(StorageKeys.themeMode, mode.name);
  }
}
