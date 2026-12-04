import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anilord/core/constants/storage_keys.dart';
import 'package:anilord/core/utils/preferences.dart';

/// How the catalogues and the library lay their titles out.
enum AnimeCardLayout { list, grid }

/// The app-wide text scale offered in the settings.
enum AppTextScale {
  small(0.9),
  normal(1),
  large(1.15);

  const AppTextScale(this.factor);

  final double factor;

  static AppTextScale fromName(String? name) => values.firstWhere(
    (AppTextScale scale) => scale.name == name,
    orElse: () => AppTextScale.normal,
  );
}

@immutable
class AppSettings {
  const AppSettings({
    this.cardLayout = AnimeCardLayout.list,
    this.textScale = AppTextScale.normal,
  });

  final AnimeCardLayout cardLayout;
  final AppTextScale textScale;

  AppSettings copyWith({
    AnimeCardLayout? cardLayout,
    AppTextScale? textScale,
  }) {
    return AppSettings(
      cardLayout: cardLayout ?? this.cardLayout,
      textScale: textScale ?? this.textScale,
    );
  }
}

final appSettingsProvider = NotifierProvider<AppSettingsController, AppSettings>(
  AppSettingsController.new,
);

/// Owns the layout and type-size choices and persists them across launches.
class AppSettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final SharedPreferences preferences = ref.read(sharedPreferencesProvider);
    return AppSettings(
      cardLayout: preferences.getString(StorageKeys.cardLayout) ==
              AnimeCardLayout.grid.name
          ? AnimeCardLayout.grid
          : AnimeCardLayout.list,
      textScale: AppTextScale.fromName(
        preferences.getString(StorageKeys.textScale),
      ),
    );
  }

  Future<void> setCardLayout(AnimeCardLayout layout) async {
    if (layout == state.cardLayout) return;
    state = state.copyWith(cardLayout: layout);
    await ref
        .read(sharedPreferencesProvider)
        .setString(StorageKeys.cardLayout, layout.name);
  }

  Future<void> setTextScale(AppTextScale scale) async {
    if (scale == state.textScale) return;
    state = state.copyWith(textScale: scale);
    await ref
        .read(sharedPreferencesProvider)
        .setString(StorageKeys.textScale, scale.name);
  }
}
