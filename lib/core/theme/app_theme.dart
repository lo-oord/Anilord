import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:material_ui/material_ui.dart';

import 'package:anilord/core/theme/app_colors.dart';
import 'package:anilord/core/theme/app_tokens.dart';
import 'package:anilord/core/theme/app_typography.dart';

/// Material 3 themes for the three Anilord appearances: light, dark and black.
abstract final class AppTheme {
  static final ThemeData light = _finish(_lightBase());
  static final ThemeData dark = _finish(_darkBase(true));
  static final ThemeData black = _finish(_darkBase(false));

  static const FlexSubThemesData _subThemes = FlexSubThemesData(
    interactionEffects: true,
    blendOnColors: false,
    blendOnLevel: 10,
    defaultRadius: AppRadii.medium,
  );

  static ThemeData _lightBase() => FlexThemeData.light(
    scheme: FlexScheme.custom,
    colors: AppColors.lightScheme,
    surfaceMode: FlexSurfaceMode.highSurfaceLowScaffold,
    blendLevel: 6,
    appBarStyle: FlexAppBarStyle.surface,
    transparentStatusBar: true,
    useMaterial3: true,
    visualDensity: VisualDensity.standard,
    fontFamily: AppTypography.fontFamily,
    subThemesData: _subThemes,
  );

  /// [charcoal] keeps a deep charcoal canvas; the black appearance uses the
  /// same palette on a true black canvas for AMOLED screens.
  static ThemeData _darkBase(bool charcoal) => FlexThemeData.dark(
    scheme: FlexScheme.custom,
    colors: AppColors.darkScheme,
    surface: charcoal ? AppColors.charcoalSurface : null,
    scaffoldBackground: charcoal
        ? AppColors.charcoalScaffold
        : Colors.black,
    surfaceMode: FlexSurfaceMode.level,
    blendLevel: charcoal ? 5 : 0,
    appBarStyle: FlexAppBarStyle.surface,
    transparentStatusBar: true,
    useMaterial3: true,
    visualDensity: VisualDensity.standard,
    fontFamily: AppTypography.fontFamily,
    subThemesData: _subThemes,
    darkIsTrueBlack: !charcoal,
  );

  static ThemeData _finish(ThemeData base) {
    final ColorScheme scheme = base.colorScheme;
    final TextTheme textTheme = AppTypography.apply(base.textTheme, scheme);
    final bool isDark = base.brightness == Brightness.dark;

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: textTheme.apply(
        bodyColor: scheme.onPrimary,
        displayColor: scheme.onPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: base.scaffoldBackgroundColor,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: AppSpacing.xl,
        toolbarHeight: AppAppBar.height,
        titleTextStyle: textTheme.headlineMedium,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: isDark ? 0.32 : 0.48),
        space: 1,
        thickness: 1,
      ),
      shadowColor: isDark
          ? Colors.transparent
          : Colors.black.withValues(alpha: 0.24),
      highlightColor: scheme.primary.withValues(alpha: 0.04),
      splashColor: scheme.primary.withValues(alpha: 0.08),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? scheme.onPrimary
              : null,
        ),
        trackColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : null,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : scheme.outlineVariant,
        ),
      ),
    );
  }
}
