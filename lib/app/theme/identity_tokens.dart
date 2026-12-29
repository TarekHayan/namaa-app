import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_motion.dart';

/// Colors of the Namaa mark and the launch screen behind it.
enum IdentityColors {
  light(
    background: Color(0xFFFFFFFF),
    markUpper: Color(0xFF6E6E6E),
    markLower: Color(0xFF0A0A0A),
  ),
  dark(
    background: Color(0xFF000000),
    markUpper: Color(0xFF7D7D7D),
    markLower: Color(0xFFFFFFFF),
  );

  const IdentityColors({
    required this.background,
    required this.markUpper,
    required this.markLower,
  });

  final Color background;
  final Color markUpper;
  final Color markLower;

  /// The upper leaves when the whole mark has one color.
  static const double upperOpacity = 0.55;

  static IdentityColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// The colors of the pot that the mark stands in, on the pages that lead into
/// the app.
enum PotColors {
  light(face: Color(0xFFE8E8E8), side: Color(0xFFDADADA), shade: 0.10),
  dark(face: Color(0xFF363636), side: Color(0xFF282828), shade: 0.35),

  /// One step darker on glass, so it still reads.
  onGlassLight(face: Color(0xFFDADADA), side: Color(0xFFC6C6C6), shade: 0.10),
  onGlassDark(face: Color(0xFF5E5E5E), side: Color(0xFF4C4C4C), shade: 0.35);

  const PotColors({
    required this.face,
    required this.side,
    required this.shade,
  });

  final Color face;
  final Color side;

  /// The black under the rim.
  final double shade;

  static PotColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  PotColors get onGlass => this == dark ? onGlassDark : onGlassLight;
}

/// Motion of the growing mark.
abstract final class IdentityMotion {
  /// One full round of the loader.
  static const Duration cycle = Duration(milliseconds: 2400);
  static const Curve grow = NamaaMotion.easeEnter;

  /// Into a round, the moment that shows the whole mark.
  static const Duration whole = Duration(milliseconds: 1560);

  /// Inside a screen a shorter wait shows no loader at all.
  static const Duration worthShowing = Duration(milliseconds: 400);

  /// Empty time before the launch mark grows, so the opening window does not
  /// hide the start of the animation.
  static const Duration launchLead = Duration(milliseconds: 300);

  /// How long the complete mark rests before the app opens.
  static const Duration launchRest = Duration(milliseconds: 400);
  static const Duration launchFade = Duration(milliseconds: 240);
}

/// Sizes of the mark in the loader.
abstract final class IdentitySizes {
  static const double launch = 128;
  static const double button = 24;
}
