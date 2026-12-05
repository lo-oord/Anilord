import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/theme/app_tokens.dart';

/// The floating pill navigation bar: a blurred, translucent surface hovering
/// above the content, carrying the four tabs of the app.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  /// Vertical space the bar occupies, including its margins and the device safe
  /// area, so screen content can stay clear of it.
  static double reservedHeight(BuildContext context) =>
      AppNavBar.height +
      AppSpacing.sm * 2 +
      MediaQuery.viewPaddingOf(context).bottom;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final int selectedIndex = navigationShell.currentIndex;
    final Color activeColor = scheme.primary;
    final Color inactiveColor = scheme.onSurfaceVariant.withValues(
      alpha: AppNavBar.inactiveIconAlpha,
    );

    const List<_NavDestination> destinations = [
      _NavDestination(
        labelKey: _NavLabel.latest,
        icon: PhosphorIconsRegular.sparkle,
        activeIcon: PhosphorIconsFill.sparkle,
      ),
      _NavDestination(
        labelKey: _NavLabel.explore,
        icon: PhosphorIconsRegular.compass,
        activeIcon: PhosphorIconsFill.compass,
      ),
      _NavDestination(
        labelKey: _NavLabel.library,
        icon: PhosphorIconsRegular.books,
        activeIcon: PhosphorIconsFill.books,
      ),
      _NavDestination(
        labelKey: _NavLabel.settings,
        icon: PhosphorIconsRegular.gearSix,
        activeIcon: PhosphorIconsFill.gearSix,
      ),
    ];

    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: AppSpacing.md,
        end: AppSpacing.md,
        bottom: MediaQuery.viewPaddingOf(context).bottom + AppSpacing.sm,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadii.pillShape,
          boxShadow: AppShadows.floating(theme.brightness),
        ),
        child: ClipRRect(
          borderRadius: AppRadii.pillShape,
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: AppNavBar.blur,
              sigmaY: AppNavBar.blur,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surface.withValues(
                  alpha: isDark
                      ? AppNavBar.surfaceAlphaDark
                      : AppNavBar.surfaceAlphaLight,
                ),
                borderRadius: AppRadii.pillShape,
                border: isDark
                    ? Border.all(
                        color: scheme.outlineVariant.withValues(
                          alpha: AppNavBar.borderAlpha,
                        ),
                        width: AppNavBar.borderWidth,
                      )
                    : null,
              ),
              child: SizedBox(
                height: AppNavBar.height,
                child: GNav(
                  selectedIndex: selectedIndex,
                  onTabChange: (int index) => navigationShell.goBranch(
                    index,
                    initialLocation: index == selectedIndex,
                  ),
                  tabs: [
                    for (int index = 0; index < destinations.length; index++)
                      _tab(
                        destination: destinations[index],
                        label: _label(l10n, destinations[index].labelKey),
                        active: index == selectedIndex,
                        activeColor: activeColor,
                        inactiveColor: inactiveColor,
                        labelStyle: theme.textTheme.labelMedium?.copyWith(
                          color: activeColor,
                        ),
                      ),
                  ],
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxs,
                  ),
                  gap: AppSpacing.xs,
                  iconSize: AppNavBar.iconSize,
                  textSize: AppNavBar.labelSize,
                  // Matches the page transition, so the pill, the label and
                  // the content move as one gesture.
                  duration: AppDurations.tabSwitch,
                  curve: AppCurves.standard,
                  backgroundColor: Colors.transparent,
                  tabBackgroundColor: activeColor.withValues(
                    alpha: isDark
                        ? AppNavBar.highlightAlphaDark
                        : AppNavBar.highlightAlphaLight,
                  ),
                  tabBorderRadius: AppRadii.pill,
                  activeColor: activeColor,
                  color: inactiveColor,
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _label(AppLocalizations l10n, _NavLabel label) =>
      switch (label) {
        _NavLabel.latest => l10n.latestTab,
        _NavLabel.explore => l10n.exploreTab,
        _NavLabel.library => l10n.libraryTab,
        _NavLabel.settings => l10n.settingsTab,
      };

  GButton _tab({
    required _NavDestination destination,
    required String label,
    required bool active,
    required Color activeColor,
    required Color inactiveColor,
    required TextStyle? labelStyle,
  }) {
    return GButton(
      icon: destination.activeIcon,
      leading: _AnimatedNavIcon(
        active: active,
        icon: destination.icon,
        activeIcon: destination.activeIcon,
        activeColor: activeColor,
        inactiveColor: inactiveColor,
      ),
      text: label,
      semanticLabel: label,
      textStyle: labelStyle,
    );
  }
}

enum _NavLabel { latest, explore, library, settings }

class _NavDestination {
  const _NavDestination({
    required this.labelKey,
    required this.icon,
    required this.activeIcon,
  });

  final _NavLabel labelKey;
  final IconData icon;
  final IconData activeIcon;
}

/// Swaps the regular icon for the fill weight as a tab becomes active.
class _AnimatedNavIcon extends StatelessWidget {
  const _AnimatedNavIcon({
    required this.active,
    required this.icon,
    required this.activeIcon,
    required this.activeColor,
    required this.inactiveColor,
  });

  final bool active;
  final IconData icon;
  final IconData activeIcon;
  final Color activeColor;
  final Color inactiveColor;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppDurations.fast,
      switchInCurve: AppCurves.standard,
      switchOutCurve: AppCurves.standard,
      child: Icon(
        active ? activeIcon : icon,
        key: ValueKey<bool>(active),
        size: AppNavBar.iconSize,
        color: active ? activeColor : inactiveColor,
      ),
    );
  }
}
