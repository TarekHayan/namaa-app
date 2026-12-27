import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// The approved colors, light and dark (`DESIGN.md`).
@immutable
class NamaaColors extends ThemeExtension<NamaaColors> {
  const NamaaColors({
    required this.bg,
    required this.card,
    required this.window,
    required this.fill,
    required this.border,
    required this.line,
    required this.text,
    required this.text2,
    required this.text3,
    required this.danger,
    required this.success,
    required this.warning,
    required this.primary,
    required this.onPrimary,
    required this.primaryHover,
    required this.primaryPress,
    required this.softHover,
    required this.softPress,
    required this.onPrimary2,
    required this.dangerHover,
    required this.dangerPress,
    required this.glassText2,
    required this.glassLine,
    required this.glassSoft,
    required this.scrim,
  });

  static const light = NamaaColors(
    bg: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    window: Color(0xFFFFFFFF),
    fill: Color(0xFFF5F5F5),
    border: Color(0xFFE8E8E8),
    line: Color(0xFF8A8A8A),
    text: Color(0xFF111111),
    text2: Color(0xFF5A5A5A),
    text3: Color(0xFF6E6E6E),
    danger: Color(0xFFB3261E),
    success: Color(0xFF1F6F43),
    warning: Color(0xFF9A4C00),
    primary: Color(0xFF111111),
    onPrimary: Color(0xFFFFFFFF),
    primaryHover: Color(0xFF373737),
    primaryPress: Color(0xFF545454),
    softHover: Color(0xFFE7E7E7),
    softPress: Color(0xFFDADADA),
    onPrimary2: Color(0xFFA8A8A8),
    dangerHover: Color(0xFF99231C),
    dangerPress: Color(0xFF86201A),
    glassText2: Color(0xFF444444),
    glassLine: Color(0xFF5A5A5A),
    glassSoft: Color(0x12111111),
    scrim: Color(0x29000000),
  );

  static const dark = NamaaColors(
    bg: Color(0xFF000000),
    card: Color(0xFF0B0B0B),
    window: Color(0xFF161616),
    fill: Color(0xFF1C1C1C),
    border: Color(0xFF282828),
    line: Color(0xFF7A7A7A),
    text: Color(0xFFF2F2F2),
    text2: Color(0xFFA8A8A8),
    text3: Color(0xFF8F8F8F),
    danger: Color(0xFFFF8F85),
    success: Color(0xFF7FD3A0),
    warning: Color(0xFFFFB36B),
    primary: Color(0xFFF2F2F2),
    onPrimary: Color(0xFF000000),
    primaryHover: Color(0xFFCBCBCB),
    primaryPress: Color(0xFFAEAEAE),
    softHover: Color(0xFF292929),
    softPress: Color(0xFF363636),
    onPrimary2: Color(0xFF5A5A5A),
    dangerHover: Color(0xFFFD9F96),
    dangerPress: Color(0xFFFBABA4),
    glassText2: Color(0xFFCCCCCC),
    glassLine: Color(0xFFA8A8A8),
    glassSoft: Color(0x1FFFFFFF),
    scrim: Color(0x80000000),
  );

  final Color bg;

  /// Fields, and the circles inside cards and rows.
  final Color card;

  /// Windows and menus above the screen, when they are not glass.
  final Color window;

  /// Cards, rows and secondary buttons.
  final Color fill;

  /// Decoration only: too faint to carry meaning alone.
  final Color border;

  /// Edges that must be seen (3:1 or more).
  final Color line;
  final Color text;
  final Color text2;
  final Color text3;

  /// The three meaning colors always come with an icon and a word.
  final Color danger;
  final Color success;
  final Color warning;

  /// What is filled to stand out: the primary button, the chosen thing, a
  /// switch that is on, and progress. It has the value of [text] in the
  /// approved design, and a name of its own so that a screen can change it
  /// without changing the words. Use [withPrimary] for that.
  final Color primary;

  /// Words and icons on [primary].
  final Color onPrimary;

  /// A [primary] surface, under the mouse.
  final Color primaryHover;
  final Color primaryPress;

  /// A [fill] surface, under the mouse.
  final Color softHover;
  final Color softPress;

  /// Secondary text on [primary].
  final Color onPrimary2;

  /// The solid red button of the confirm dialog.
  final Color dangerHover;
  final Color dangerPress;

  /// Replaces [text2] and [text3] on glass.
  final Color glassText2;

  /// Replaces [line] on glass.
  final Color glassLine;

  /// Replaces [fill] on glass.
  final Color glassSoft;

  /// Behind a floating panel.
  final Color scrim;

  /// The colors for the place of [context]: the theme, with what the screen,
  /// the glass or the component around it changed.
  static NamaaColors of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NamaaColorScope>()?.colors ??
      Theme.of(context).extension<NamaaColors>()!;

  /// The same colors for content that sits on glass.
  NamaaColors get onGlass => copyWith(
    text2: glassText2,
    text3: glassText2,
    line: glassLine,
    fill: glassSoft,
  );

  /// The same colors with another [primary]. What goes with it is worked out by
  /// the rule of the approved design, and the words on it stay readable.
  NamaaColors withPrimary(Color color) {
    if (color == primary) return this;
    final on = wordsOn(color);
    return copyWith(
      primary: color,
      onPrimary: on,
      primaryHover: shade(color, _strongHover),
      primaryPress: shade(color, _strongPress),
      onPrimary2: _seen(_mix(on, color, 0.37), color, on, _readable),
    );
  }

  /// The same colors with other words. The quieter ones follow them.
  NamaaColors withWords(Color color) => copyWith(
    text: color,
    text2: _seen(_mix(color, bg, 0.3), bg, color, _readable),
    text3: _seen(_mix(color, bg, 0.4), bg, color, _readable),
  );

  /// The colors for content that sits on [surface], when a screen gives a page,
  /// a window or a card a color of its own.
  NamaaColors over(Color surface) {
    final base = Color.alphaBlend(surface, bg);
    final words = wordsOn(surface);
    final soft = _shade(base, words, _softHover);
    // The quieter words are also inside cards and rows.
    final worst = contrast(words, soft) < contrast(words, base) ? soft : base;
    Color faint(double t, double least) =>
        _seen(_mix(words, base, t), worst, words, least);
    Color kept(Color color, double least) => _seen(color, worst, words, least);
    final red = kept(danger, _readable);
    final colors = copyWith(
      bg: surface,
      window: surface,
      card: surface,
      fill: soft,
      border: _mix(base, words, 0.12),
      line: faint(0.5, _visible),
      text: words,
      text2: faint(0.3, _readable),
      text3: faint(0.4, _readable),
      danger: red,
      dangerHover: shade(red, _strongHover),
      dangerPress: shade(red, _strongPress),
      success: kept(success, _readable),
      warning: kept(warning, _readable),
      softHover: _shade(soft, words, _softHover),
      softPress: _shade(soft, words, _softPress),
      glassText2: faint(0.3, _readable),
      glassLine: faint(0.4, _visible),
      glassSoft: words.withValues(alpha: 0.1),
    );
    return contrast(primary, base) < _visible
        ? colors.withPrimary(words)
        : colors;
  }

  /// The same for a component whose own surface is [fill].
  NamaaColors filledWith(Color surface) {
    final colors = over(surface);
    return colors.copyWith(
      fill: surface,
      card: _mix(Color.alphaBlend(surface, bg), colors.text, 0.1),
      softHover: shade(surface, _softHover),
      softPress: shade(surface, _softPress),
    );
  }

  /// Light words on a dark surface.
  bool get isDark => text.computeLuminance() > bg.computeLuminance();

  /// Words and icons that can be read on [surface].
  Color wordsOn(Color surface) {
    final base = Color.alphaBlend(surface, bg);
    const white = Color(0xFFFFFFFF);
    const black = Color(0xFF000000);
    final all = [text, bg.withValues(alpha: 1), white, black];
    return all.firstWhere(
      (color) => contrast(color, base) >= _readable,
      orElse: () =>
          contrast(white, base) > contrast(black, base) ? white : black,
    );
  }

  /// [surface] under the mouse or pressed. It goes toward its words, as in the
  /// approved design, or away from them where they would be hard to read.
  Color shade(Color surface, double t) => _shade(surface, wordsOn(surface), t);

  Color _shade(Color surface, Color words, double t) {
    final toward = _mix(surface, words, t);
    if (contrast(words, Color.alphaBlend(toward, bg)) >= _readable) {
      return toward;
    }
    return _mix(
      surface,
      words.computeLuminance() > 0.5
          ? const Color(0xFF000000)
          : const Color(0xFFFFFFFF),
      t,
    );
  }

  /// The edge of what is filled with [primary], and a mark in its color on the
  /// page: [text] where [primary] is too faint to be seen.
  Color get primaryEdge => contrast(primary, bg) >= _visible ? primary : text;

  /// From 1, the same color, to 21, black on white.
  static double contrast(Color a, Color b) {
    final x = a.computeLuminance();
    final y = b.computeLuminance();
    return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
  }

  static const double _readable = 4.5;
  static const double _visible = 3;
  static const double _strongHover = 0.16;
  static const double _strongPress = 0.28;
  static const double _softHover = 0.06;
  static const double _softPress = 0.12;

  static Color _mix(Color a, Color b, double t) =>
      Color(Color.lerp(a, b.withValues(alpha: a.a), t)!.toARGB32());

  /// [color] on [base], moved toward [words] until its contrast is [least].
  static Color _seen(Color color, Color base, Color words, double least) {
    for (var t = 0.0; t < 1; t += 0.1) {
      final mixed = t == 0 ? color : _mix(color, words, t);
      if (contrast(mixed, base) >= least) return mixed;
    }
    return words;
  }

  @override
  NamaaColors copyWith({
    Color? bg,
    Color? card,
    Color? window,
    Color? fill,
    Color? border,
    Color? line,
    Color? text,
    Color? text2,
    Color? text3,
    Color? danger,
    Color? success,
    Color? warning,
    Color? primary,
    Color? onPrimary,
    Color? primaryHover,
    Color? primaryPress,
    Color? softHover,
    Color? softPress,
    Color? onPrimary2,
    Color? dangerHover,
    Color? dangerPress,
    Color? glassText2,
    Color? glassLine,
    Color? glassSoft,
    Color? scrim,
  }) => NamaaColors(
    bg: bg ?? this.bg,
    card: card ?? this.card,
    window: window ?? this.window,
    fill: fill ?? this.fill,
    border: border ?? this.border,
    line: line ?? this.line,
    text: text ?? this.text,
    text2: text2 ?? this.text2,
    text3: text3 ?? this.text3,
    danger: danger ?? this.danger,
    success: success ?? this.success,
    warning: warning ?? this.warning,
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    primaryHover: primaryHover ?? this.primaryHover,
    primaryPress: primaryPress ?? this.primaryPress,
    softHover: softHover ?? this.softHover,
    softPress: softPress ?? this.softPress,
    onPrimary2: onPrimary2 ?? this.onPrimary2,
    dangerHover: dangerHover ?? this.dangerHover,
    dangerPress: dangerPress ?? this.dangerPress,
    glassText2: glassText2 ?? this.glassText2,
    glassLine: glassLine ?? this.glassLine,
    glassSoft: glassSoft ?? this.glassSoft,
    scrim: scrim ?? this.scrim,
  );

  @override
  NamaaColors lerp(NamaaColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return NamaaColors(
      bg: mix(bg, other.bg),
      card: mix(card, other.card),
      window: mix(window, other.window),
      fill: mix(fill, other.fill),
      border: mix(border, other.border),
      line: mix(line, other.line),
      text: mix(text, other.text),
      text2: mix(text2, other.text2),
      text3: mix(text3, other.text3),
      danger: mix(danger, other.danger),
      success: mix(success, other.success),
      warning: mix(warning, other.warning),
      primary: mix(primary, other.primary),
      onPrimary: mix(onPrimary, other.onPrimary),
      primaryHover: mix(primaryHover, other.primaryHover),
      primaryPress: mix(primaryPress, other.primaryPress),
      softHover: mix(softHover, other.softHover),
      softPress: mix(softPress, other.softPress),
      onPrimary2: mix(onPrimary2, other.onPrimary2),
      dangerHover: mix(dangerHover, other.dangerHover),
      dangerPress: mix(dangerPress, other.dangerPress),
      glassText2: mix(glassText2, other.glassText2),
      glassLine: mix(glassLine, other.glassLine),
      glassSoft: mix(glassSoft, other.glassSoft),
      scrim: mix(scrim, other.scrim),
    );
  }

  List<Color> get _all => [
    bg,
    card,
    window,
    fill,
    border,
    line,
    text,
    text2,
    text3,
    danger,
    success,
    warning,
    primary,
    onPrimary,
    primaryHover,
    primaryPress,
    softHover,
    softPress,
    onPrimary2,
    dangerHover,
    dangerPress,
    glassText2,
    glassLine,
    glassSoft,
    scrim,
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NamaaColors && listEquals(_all, other._all);

  @override
  int get hashCode => Object.hashAll(_all);
}

/// Changes [NamaaColors] for what is under it, in place of the theme.
class NamaaColorScope extends InheritedWidget {
  const NamaaColorScope._({
    required this.colors,
    required this._screen,
    required this._changes,
    required super.child,
  });

  /// The colors inside one component, such as the words on its glass.
  factory NamaaColorScope.part(
    BuildContext context, {
    required NamaaColors colors,
    required Widget child,
  }) {
    final around = _of(context);
    return NamaaColorScope._(
      colors: colors,
      screen: around?._screen,
      changes: around?._changes ?? const [],
      child: child,
    );
  }

  /// For what opens above the page from inside a component. It takes the colors
  /// of the screen, not of the component.
  factory NamaaColorScope.above(
    BuildContext context, {
    required Widget child,
  }) => NamaaColorScope.part(context, colors: screenOf(context), child: child);

  final NamaaColors colors;

  /// What the nearest [NamaaTint] made. Null when there is none.
  final NamaaColors? _screen;

  /// Every [NamaaTint] around, the outer first.
  final List<NamaaColorChange> _changes;

  /// The colors of the screen, whatever component [context] is in.
  static NamaaColors screenOf(BuildContext context) =>
      _of(context)?._screen ?? Theme.of(context).extension<NamaaColors>()!;

  static NamaaColorScope? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NamaaColorScope>();

  @override
  bool updateShouldNotify(NamaaColorScope old) =>
      colors != old.colors || _screen != old._screen;
}

typedef NamaaColorChange = NamaaColors Function(NamaaColors colors);

/// Changes the colors of a whole screen, or of a Section, in one place:
///
/// ```dart
/// NamaaTint(change: (c) => c.withPrimary(green), child: page)
/// ```
///
/// [change] gets the light or the dark colors, so it works in both.
class NamaaTint extends StatelessWidget {
  const NamaaTint({super.key, required this.change, required this.child});

  final NamaaColorChange change;
  final Widget child;

  /// Gives a new route the changes around [context]. It is above the page, so
  /// it would not find them itself.
  static Widget Function(Widget child) carry(BuildContext context) {
    final changes =
        context.getInheritedWidgetOfExactType<NamaaColorScope>()?._changes ??
        const <NamaaColorChange>[];
    return (child) => changes.reversed.fold(
      child,
      (child, change) => NamaaTint(change: change, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final around = NamaaColorScope._of(context);
    final colors = change(NamaaColors.of(context));
    return NamaaColorScope._(
      colors: colors,
      screen: colors,
      changes: [...?around?._changes, change],
      child: DefaultTextStyle.merge(
        style: TextStyle(color: colors.text),
        child: IconTheme.merge(
          data: IconThemeData(color: colors.text),
          child: child,
        ),
      ),
    );
  }
}
