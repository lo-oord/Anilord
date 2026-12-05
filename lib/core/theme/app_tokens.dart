import 'package:material_ui/material_ui.dart';

/// Spacing scale. Every gap, inset and padding in the app comes from here.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
}

/// Corner radii, from small surfaces up to fully rounded pills.
abstract final class AppRadii {
  static const double small = 8;
  static const double medium = 12;
  static const double large = 16;
  static const double extraLarge = 24;
  static const double pill = 999;

  static const BorderRadius smallShape = BorderRadius.all(
    Radius.circular(small),
  );
  static const BorderRadius mediumShape = BorderRadius.all(
    Radius.circular(medium),
  );
  static const BorderRadius largeShape = BorderRadius.all(Radius.circular(large));
  static const BorderRadius extraLargeShape = BorderRadius.all(
    Radius.circular(extraLarge),
  );
  static const BorderRadius pillShape = BorderRadius.all(Radius.circular(pill));
}

/// Motion durations. Default curve for every animation is [AppCurves.standard].
abstract final class AppDurations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
}

abstract final class AppCurves {
  static const Curve standard = Curves.easeOutCubic;
}

/// Material's fade-through motion, used when the shell switches tabs.
abstract final class AppMotion {
  /// The outgoing branch has faded out by this point of the transition.
  static const double outgoingEnd = 0.3;

  /// The incoming branch starts fading in at the same point.
  static const double incomingStart = 0.3;

  /// Scale the incoming branch settles from.
  static const double incomingScaleFrom = 0.92;
}

/// Metrics of the large title app bar used by every tab.
abstract final class AppAppBar {
  static const double height = 76;
}

/// Metrics and translucency of the floating navigation bar.
abstract final class AppNavBar {
  static const double height = 64;
  static const double iconSize = 22;
  static const double labelSize = 12;
  static const double blur = 24;
  static const double borderWidth = 0.8;
  static const double inactiveIconAlpha = 0.72;
  static const double surfaceAlphaLight = 0.8;
  static const double surfaceAlphaDark = 0.62;
  static const double borderAlpha = 0.32;
  static const double highlightAlphaLight = 0.1;
  static const double highlightAlphaDark = 0.18;
}

/// Soft elevation presets: visible but gentle in light mode, almost gone on
/// dark and AMOLED surfaces.
abstract final class AppShadows {
  static List<BoxShadow> floating(Brightness brightness) => switch (brightness) {
    Brightness.light => const [
      BoxShadow(
        color: Color(0x14000000),
        blurRadius: AppSpacing.xl,
        offset: Offset(0, AppSpacing.xs),
      ),
      BoxShadow(
        color: Color(0x0A000000),
        blurRadius: AppSpacing.xxs,
        offset: Offset(0, 1),
      ),
    ],
    Brightness.dark => const [],
  };

  static List<BoxShadow> raised(Brightness brightness) => switch (brightness) {
    Brightness.light => const [
      BoxShadow(
        color: Color(0x0F000000),
        blurRadius: AppSpacing.md,
        offset: Offset(0, AppSpacing.xxs),
      ),
    ],
    Brightness.dark => const [],
  };
}
