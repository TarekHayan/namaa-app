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

  /// A surface filled with [text], under the mouse.
  final Color primaryHover;
  final Color primaryPress;

  /// A [fill] surface, under the mouse.
  final Color softHover;
  final Color softPress;

  /// Secondary text on a surface filled with [text].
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

  static NamaaColors of(BuildContext context) =>
      Theme.of(context).extension<NamaaColors>()!;

  /// The same colors for content that sits on glass.
  NamaaColors get onGlass => copyWith(
    text2: glassText2,
    text3: glassText2,
    line: glassLine,
    fill: glassSoft,
  );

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
}
