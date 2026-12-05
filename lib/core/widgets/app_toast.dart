import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:anilord/core/theme/app_tokens.dart';

/// One floating message style for the whole app.
///
/// The bottom margin clears the floating navigation bar on the four tabs, so a
/// toast is never tucked underneath it, and it is smaller on pushed screens
/// where the bar is absent.
abstract final class AppToast {
  static const Set<String> _tabs = <String>{
    '/latest',
    '/explore',
    '/library',
    '/settings',
  };

  static bool _showsNavBar(BuildContext context) {
    try {
      final String path = GoRouter.of(
        context,
      ).routerDelegate.currentConfiguration.uri.path;
      return _tabs.contains(path);
    } on Object {
      return false;
    }
  }

  static double bottomMarginFor(BuildContext context) {
    final double safe = MediaQuery.viewPaddingOf(context).bottom;
    if (_showsNavBar(context)) {
      return AppNavBar.height + AppSpacing.sm * 2 + safe + 8;
    }
    return safe + AppSpacing.md;
  }

  static void show(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    if (messenger == null) return;
    showWith(
      messenger,
      message,
      bottom: bottomMarginFor(context),
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  /// Same message, already resolved messenger and bottom margin: safe to call
  /// after the sheet was closed and its context is gone.
  static void showWith(
    ScaffoldMessengerState messenger,
    String message, {
    required double bottom,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            bottom,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadii.mediumShape,
          ),
          action: actionLabel == null || onAction == null
              ? null
              : SnackBarAction(label: actionLabel, onPressed: onAction),
        ),
      );
  }
}

/// A bottom sheet on the root navigator: above the shell and the nav bar, and
/// always clear of the keyboard.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isScrollControlled = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: isScrollControlled,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadii.extraLarge),
      ),
    ),
    builder: (BuildContext context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: builder(context),
    ),
  );
}
