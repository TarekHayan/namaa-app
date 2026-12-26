import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';

/// How one screen changes a shared component. What is left out keeps the
/// approved design, so an empty style changes nothing:
///
/// ```dart
/// NamaaButton(
///   label: 'Pray',
///   onPressed: pray,
///   style: NamaaStyle(color: green, corners: BorderRadius.circular(12)),
/// )
/// ```
///
/// Give a color once: the words on it, and how it looks under the mouse and
/// pressed, follow it and stay readable. What cannot be used keeps its approved
/// look, and an error stays red. To change the colors of a whole screen use
/// `NamaaTint`.
@immutable
class NamaaStyle {
  const NamaaStyle({
    this.color,
    this.accent,
    this.textColor,
    this.line,
    this.lineWidth,
    this.corners,
    this.padding,
    this.width,
    this.height,
    this.text,
    this.iconSize,
  });

  /// The surface of the component. Glass turns into this color: give it some
  /// transparency to keep what is behind it.
  final Color? color;

  /// The part that stands out: what is chosen, on, done or written in.
  final Color? accent;

  /// Words and icons, where the ones that go with [color] are not wanted.
  final Color? textColor;

  /// The edge. It adds one where the design has none.
  final Color? line;
  final double? lineWidth;

  /// The shape: 0 is a square, and half the height a capsule or a circle.
  final BorderRadiusGeometry? corners;

  /// Between the edge and the content.
  final EdgeInsetsGeometry? padding;
  final double? width;

  /// The least height, so large text still has room.
  final double? height;

  /// Added to the main words, such as their size and weight. Their color is
  /// [textColor].
  final TextStyle? text;
  final double? iconSize;

  /// The colors of a component whose surface is [NamaaColors.fill], and of what
  /// is inside it. One that is not [enabled] has no surface.
  NamaaColors filled(NamaaColors colors, {bool enabled = true}) =>
      _apply(colors, enabled ? color : null, (c, color) => c.filledWith(color));

  /// The colors of a component with no surface, or whose [color] is only a part
  /// of it, such as the box of a check mark.
  NamaaColors tinted(NamaaColors colors) =>
      _apply(colors, null, (c, color) => c);

  /// The colors of what sits on a page, a window, a bar or a field in this
  /// style. One that is not [enabled] has no surface.
  NamaaColors holding(NamaaColors colors, {bool enabled = true}) =>
      _apply(colors, enabled ? color : null, (c, color) => c.over(color));

  NamaaColors _apply(
    NamaaColors colors,
    Color? color,
    NamaaColors Function(NamaaColors colors, Color color) on,
  ) {
    var all = color == null ? colors : on(colors, color);
    if (accent != null) all = all.withPrimary(accent!);
    if (textColor != null) all = all.withWords(textColor!);
    return all;
  }

  /// The main words: [approved], with [text] over it.
  TextStyle words(TextStyle approved) {
    assert(text?.color == null, 'The color of the words is textColor.');
    return text == null ? approved : approved.merge(text);
  }

  BorderRadiusGeometry cornersOr(double approved) =>
      corners ?? BorderRadius.circular(approved);

  /// The corners of something [gap] inside the edge, so that both curves share
  /// one center.
  BorderRadiusGeometry innerCorners(
    double approved,
    double gap,
    TextDirection direction,
  ) {
    final outer = corners?.resolve(direction);
    if (outer == null) return BorderRadius.circular(approved);
    Radius less(Radius radius) =>
        (radius - Radius.circular(gap)).clamp(minimum: Radius.zero);
    return BorderRadius.only(
      topLeft: less(outer.topLeft),
      topRight: less(outer.topRight),
      bottomLeft: less(outer.bottomLeft),
      bottomRight: less(outer.bottomRight),
    );
  }

  /// This style, with [other] for what it leaves out.
  NamaaStyle or(NamaaStyle other) => NamaaStyle(
    color: color ?? other.color,
    accent: accent ?? other.accent,
    textColor: textColor ?? other.textColor,
    line: line ?? other.line,
    lineWidth: lineWidth ?? other.lineWidth,
    corners: corners ?? other.corners,
    padding: padding ?? other.padding,
    width: width ?? other.width,
    height: height ?? other.height,
    text: text ?? other.text,
    iconSize: iconSize ?? other.iconSize,
  );

  /// For what opens from a component: it has the accent of [owner] too.
  NamaaStyle openedBy(NamaaStyle owner) => or(NamaaStyle(accent: owner.accent));

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NamaaStyle &&
          other.color == color &&
          other.accent == accent &&
          other.textColor == textColor &&
          other.line == line &&
          other.lineWidth == lineWidth &&
          other.corners == corners &&
          other.padding == padding &&
          other.width == width &&
          other.height == height &&
          other.text == text &&
          other.iconSize == iconSize;

  @override
  int get hashCode => Object.hash(
    color,
    accent,
    textColor,
    line,
    lineWidth,
    corners,
    padding,
    width,
    height,
    text,
    iconSize,
  );
}
