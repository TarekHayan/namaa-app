import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_text.dart';

/// Values that were approved for Welcome and the account pages only. The rest of
/// the app does not use them.
abstract final class WelcomeText {
  static final TextStyle title = of(28, 40);
  static final TextStyle displayNarrow = of(36, 50);
  static final TextStyle sceneNarrow = of(24, 36);
  static final TextStyle pieceWide = of(15, 24);
  static final TextStyle piece = of(13, 20);
  static final TextStyle lead = of(18, 30, FontWeight.w400);

  static final TextStyle friend = of(12, 18, FontWeight.w400);
  static final TextStyle count = of(12, 20);
  static final TextStyle key = of(13, 18);

  /// The start button of the computer.
  static final TextStyle start = of(20, 32);
  static final TextStyle startNarrow = of(18, 28);

  static TextStyle of(
    double size,
    double line, [
    FontWeight weight = FontWeight.w500,
  ]) => TextStyle(
    fontFamily: NamaaText.family,
    fontSize: size,
    height: line / size,
    fontWeight: weight,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );
}

abstract final class WelcomeCurves {
  /// A piece going to its place.
  static const Curve lands = Cubic(0.2, 1.1, 0.3, 1);

  /// A mark flying to the other device.
  static const Curve flies = Cubic(0.4, 0, 0.2, 1);
  static const Curve falls = Cubic(0.55, 0, 0.9, 0.5);
}

/// The light that the mouse leaves on a piece.
abstract final class WelcomeLight {
  static const Color light = Color(0xFFFFFFFF);
  static const Color dark = Color(0x1AFFFFFF);
  static const Color lightChosen = Color(0x33FFFFFF);
  static const Color darkChosen = Color(0xE6FFFFFF);
}

abstract final class WelcomeShadows {
  /// Under the arrow that shows how, on the computer.
  static const Shadow arrow = Shadow(
    color: Color(0x47000000),
    offset: Offset(0, 3),
    blurRadius: 6,
  );

  static const List<BoxShadow> loose = [
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.05),
      offset: Offset(0, 1),
      blurRadius: 2,
    ),
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.10),
      offset: Offset(0, 12),
      blurRadius: 32,
    ),
  ];
  static const List<BoxShadow> dragged = [
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.06),
      offset: Offset(0, 2),
      blurRadius: 4,
    ),
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.16),
      offset: Offset(0, 24),
      blurRadius: 48,
    ),
  ];
}
