import 'package:material_ui/material_ui.dart';

/// One scroll feel for the whole app: no stretch, no glow, no bounce.
///
/// Android 12's stretch effect, the older glow and iOS's bounce all come from
/// the platform physics and the overscroll indicator. Both are replaced here,
/// once, so no list can reintroduce them.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}
