import 'package:material_ui/material_ui.dart';

/// The approved text styles. Color comes from the theme or `NamaaColors`.
///
/// Never set Quran text in this font: it lacks the mushaf marks.
abstract final class NamaaText {
  static const String family = 'Thmanyah Sans';

  static const TextStyle display = TextStyle(
    fontFamily: family,
    fontSize: 44,
    height: 58 / 44,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );
  static const TextStyle title1 = TextStyle(
    fontFamily: family,
    fontSize: 30,
    height: 42 / 30,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );
  static const TextStyle title2 = TextStyle(
    fontFamily: family,
    fontSize: 22,
    height: 34 / 22,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );
  static const TextStyle title3 = TextStyle(
    fontFamily: family,
    fontSize: 18,
    height: 30 / 18,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );
  static const TextStyle body = TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 28 / 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );
  static const TextStyle label = TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );
  static const TextStyle small = TextStyle(
    fontFamily: family,
    fontSize: 14,
    height: 22 / 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Buttons of the desktop design, and small buttons of the mobile one.
  static const TextStyle labelSmall = TextStyle(
    fontFamily: family,
    fontSize: 14,
    height: 22 / 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );
  static const TextStyle caption = TextStyle(
    fontFamily: family,
    fontSize: 12,
    height: 18 / 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Descriptions, values and help text of the desktop design.
  static const TextStyle note = TextStyle(
    fontFamily: family,
    fontSize: 12,
    height: 18 / 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );
  static const TextStyle number = TextStyle(
    fontFamily: family,
    fontSize: 48,
    height: 60 / 48,
    fontWeight: FontWeight.w300,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Fixed digit cell in counters, in em: the digits differ in width.
  static const double digitCellLight = 0.65;

  /// The same cell for weights 400 and 500.
  static const double digitCell = 0.70;
}
