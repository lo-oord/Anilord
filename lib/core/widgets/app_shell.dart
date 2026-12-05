import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:anilord/core/widgets/floating_nav_bar.dart';
import 'package:anilord/core/widgets/permission_sheet.dart';

/// The navigation shell: the active tab fills the screen while the floating
/// navigation bar hovers above it.
class AppShell extends StatefulWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  @override
  void initState() {
    super.initState();
    // The walk waits for the tabs to settle, so it opens above the app rather
    // than over the splash.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        Future<void>.delayed(
          const Duration(milliseconds: 900),
          () => mounted ? PermissionSheet.showIfNeeded(context) : null,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final StatefulNavigationShell navigationShell = widget.navigationShell;
    return Scaffold(
      extendBody: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          navigationShell,
          Align(
            alignment: AlignmentDirectional.bottomCenter,
            child: FloatingNavBar(navigationShell: navigationShell),
          ),
        ],
      ),
    );
  }
}
