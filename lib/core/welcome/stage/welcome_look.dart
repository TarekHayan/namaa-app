import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_text.dart';

/// Values that were approved for Welcome only. The rest of the app does not use
/// them.
abstract final class WelcomeText {
  static final TextStyle title = _style(28, 40);
  static final TextStyle displayNarrow = _style(36, 50);
  static final TextStyle sceneNarrow = _style(24, 36);
  static final TextStyle pieceWide = _style(15, 24);
  static final TextStyle piece = _style(13, 20);
  static final TextStyle lead = _style(18, 30, FontWeight.w400);

  static final TextStyle friend = _style(12, 18, FontWeight.w400);
  static final TextStyle count = _style(12, 20);
  static final TextStyle key = _style(13, 18);

  static TextStyle _style(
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

abstract final class WelcomeShadows {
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
