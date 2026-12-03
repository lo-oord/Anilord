import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:anilord/core/widgets/floating_nav_bar.dart';

/// The navigation shell: the active tab fills the screen while the floating
/// navigation bar hovers above it.
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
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
