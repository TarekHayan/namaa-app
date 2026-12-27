import 'package:material_ui/material_ui.dart';

/// Shadows exist in light mode only.
abstract final class NamaaShadows {
  static const List<BoxShadow> _card = [
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.04),
      offset: Offset(0, 1),
      blurRadius: 2,
    ),
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.05),
      offset: Offset(0, 12),
      blurRadius: 32,
    ),
  ];
  static const List<BoxShadow> _window = [
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.12),
      offset: Offset(0, 24),
      blurRadius: 64,
    ),
  ];

  static List<BoxShadow> card(BuildContext context) =>
      _isLight(context) ? _card : const [];

  static List<BoxShadow> window(BuildContext context) =>
      _isLight(context) ? _window : const [];

  static bool _isLight(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light;
}
