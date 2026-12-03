import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:anilord/core/widgets/app_shell.dart';
import 'package:anilord/core/widgets/shell_navigator_container.dart';
import 'package:anilord/features/explore/presentation/explore_screen.dart';
import 'package:anilord/features/latest/presentation/latest_screen.dart';
import 'package:anilord/features/library/presentation/library_screen.dart';
import 'package:anilord/features/settings/presentation/settings_screen.dart';

abstract final class AppRoutes {
  static const String latest = '/latest';
  static const String explore = '/explore';
  static const String library = '/library';
  static const String settings = '/settings';
}

/// The app's single router: one stateful shell whose four branches keep their
/// own navigator, state and scroll position.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.latest,
    redirect: (BuildContext context, GoRouterState state) =>
        state.uri.path == '/' ? AppRoutes.latest : null,
    routes: [
      StatefulShellRoute(
        builder:
            (BuildContext context, GoRouterState state, StatefulNavigationShell navigationShell) =>
                AppShell(navigationShell: navigationShell),
        navigatorContainerBuilder:
            (
              BuildContext context,
              StatefulNavigationShell navigationShell,
              List<Widget> children,
            ) => ShellNavigatorContainer(
              navigationShell: navigationShell,
              children: children,
            ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.latest,
                builder: (BuildContext context, GoRouterState state) =>
                    const LatestScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.explore,
                builder: (BuildContext context, GoRouterState state) =>
                    const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.library,
                builder: (BuildContext context, GoRouterState state) =>
                    const LibraryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (BuildContext context, GoRouterState state) =>
                    const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
