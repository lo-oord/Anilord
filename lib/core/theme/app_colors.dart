import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:material_ui/material_ui.dart';

/// Anilord's brand palette.
///
/// [brandRed] is sampled straight from the logo. The tonal variants keep that
/// same red true — never washed out, pink or orange — on light and dark
/// surfaces respectively.
abstract final class AppColors {
  /// The brand red, extracted from the Anilord logo.
  static const Color brandRed = Color(0xFFF50417);

  /// Brand red for light surfaces, deepened just enough to stay legible on
  /// white (5:1 contrast) while reading as the logo red.
  static const Color redOnLight = Color(0xFFDE0112);

  /// Brand red for dark and AMOLED surfaces, lifted so it stays vivid against
  /// charcoal and black.
  static const Color redOnDark = Color(0xFFFF4A55);

  /// Warm neutral that balances the red without competing with it.
  static const Color neutralOnLight = Color(0xFF6E5A59);
  static const Color neutralOnDark = Color(0xFFD8BDB9);

  /// Deep charcoal, not pure black, for the dark appearance.
  static const Color charcoalSurface = Color(0xFF161213);
  static const Color charcoalScaffold = Color(0xFF121011);

  static final FlexSchemeColor lightScheme = FlexSchemeColor.from(
    primary: redOnLight,
    secondary: neutralOnLight,
    brightness: Brightness.light,
  );

  static final FlexSchemeColor darkScheme = FlexSchemeColor.from(
    primary: redOnDark,
    secondary: neutralOnDark,
    brightness: Brightness.dark,
  );
}
