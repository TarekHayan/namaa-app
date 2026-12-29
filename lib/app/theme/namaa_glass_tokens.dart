import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';

enum NamaaGlassKind {
  /// Sheets, menus, dialogs, toasts and the add panel.
  panel,

  /// The dock, and the round buttons and title of the top bar.
  bar,
}

/// The approved glass (`DESIGN.md`).
enum NamaaGlassTokens {
  light(
    panel: LinearGradient(
      transform: _slope,
      colors: [Color(0xD1FFFFFF), Color(0xB3FAFAFA), Color(0xB8FAFAFA)],
      stops: [0, 0.4, 1],
    ),
    bar: Color(0x6BFFFFFF),
    edge: Color(0x1A000000),
    shadow: BoxShadow(
      color: Color(0x24000000),
      offset: Offset(0, 12),
      blurRadius: 32,
    ),
    rim: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFFFFF), Color(0xA6FFFFFF), Color(0xF2FFFFFF)],
    ),
    lens: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0x8CFFFFFF), Color(0x33FFFFFF)],
    ),
    lensEdge: Color(0x1F000000),
    lensShadow: BoxShadow(
      color: Color(0x14000000),
      offset: Offset(0, 4),
      blurRadius: 12,
    ),
    panelLift: (0.459, 137),
    barLift: (0.823, 45),
  ),
  dark(
    panel: LinearGradient(
      transform: _slope,
      colors: [Color(0x9E4A4A4A), Color(0x8F262626), Color(0x99262626)],
      stops: [0, 0.4, 1],
    ),
    bar: Color(0x733C3C3C),
    edge: Color(0x80000000),
    shadow: BoxShadow(
      color: Color(0x80000000),
      offset: Offset(0, 12),
      blurRadius: 32,
    ),
    rim: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0x6BFFFFFF), Color(0x1AFFFFFF), Color(0x38FFFFFF)],
    ),
    lens: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0x29FFFFFF), Color(0x0FFFFFFF)],
    ),
    lensEdge: Color(0x00000000),
    lensShadow: BoxShadow(
      color: Color(0x4D000000),
      offset: Offset(0, 4),
      blurRadius: 12,
    ),
    panelLift: (0.4, 0),
    barLift: (0.4, 0),
  );

  const NamaaGlassTokens({
    required this.panel,
    required this.bar,
    required this.edge,
    required this.shadow,
    required this.rim,
    required this.lens,
    required this.lensEdge,
    required this.lensShadow,
    required this._panelLift,
    required this._barLift,
  });

  /// 160 degrees, as in CSS: down and slightly to the right.
  static const _slope = GradientRotation(70 * 3.1415926535897932 / 180);
  static const double panelBlur = 24;
  static const double barBlur = 10;
  static const double _saturation = 1.5;

  final LinearGradient panel;
  final Color bar;

  /// One pixel around the glass.
  final Color edge;
  final BoxShadow shadow;

  /// The light along the inside of the edge.
  final LinearGradient rim;

  /// The chosen place in the dock, and the middle row of the time wheel.
  final LinearGradient lens;
  final Color lensEdge;
  final BoxShadow lensShadow;

  /// Calms what shows through the glass, so text above it stays readable:
  /// each channel becomes `value × scale + shift`.
  final (double, double) _panelLift;
  final (double, double) _barLift;

  /// The glass for words in [colors], whatever the theme is.
  static NamaaGlassTokens of(NamaaColors colors) =>
      colors.isDark ? dark : light;

  /// The filter while the glass is appearing: [t] goes from 0 to 1. [grown]
  /// turns a bar into a panel, from 0 to 1.
  ui.ImageFilter filter(NamaaGlassKind kind, {double t = 1, double grown = 0}) {
    final part = kind == NamaaGlassKind.bar ? grown : 1.0;
    double mix(double bar, double panel) => bar + (panel - bar) * part;
    final blur = mix(barBlur, panelBlur) * t;
    final fullScale = mix(_barLift.$1, _panelLift.$1);
    final fullShift = mix(_barLift.$2 * 1.0, _panelLift.$2 * 1.0);
    final scale = 1 + (fullScale - 1) * t;
    final shift = fullShift * t;
    final s = 1 + (_saturation - 1) * t;
    List<double> row(double r, double g, double b) => [
      scale * r,
      scale * g,
      scale * b,
      0,
      shift,
    ];
    const lr = 0.213, lg = 0.715, lb = 0.072;
    return ui.ImageFilter.compose(
      outer: ColorFilter.matrix([
        ...row(lr + (1 - lr) * s, lg * (1 - s), lb * (1 - s)),
        ...row(lr * (1 - s), lg + (1 - lg) * s, lb * (1 - s)),
        ...row(lr * (1 - s), lg * (1 - s), lb + (1 - lb) * s),
        0, 0, 0, 1, 0, //
      ]),
      inner: ui.ImageFilter.blur(
        sigmaX: blur,
        sigmaY: blur,
        tileMode: TileMode.mirror,
      ),
    );
  }
}
