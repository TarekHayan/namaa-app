import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_style.dart';

const _approved = {'light': NamaaColors.light, 'dark': NamaaColors.dark};

/// Colors from all around, light and dark, strong and faint.
final _surfaces = [
  for (var hue = 0; hue < 360; hue += 30)
    for (final saturation in [0.0, 0.5, 1.0])
      for (final lightness in [0.05, 0.25, 0.45, 0.55, 0.75, 0.95])
        HSLColor.fromAHSL(1, hue * 1.0, saturation, lightness).toColor(),
];

void _expectSeen(String what, Color color, Color on, double least) => expect(
  NamaaColors.contrast(color, on),
  greaterThanOrEqualTo(least),
  reason: '$what: $color on $on',
);

void main() {
  for (final MapEntry(key: name, value: colors) in _approved.entries) {
    group(name, () {
      test('the primary is the words, turned over', () {
        expect(colors.primary, colors.text);
        expect(colors.onPrimary, colors.bg);
      });

      test('the rule for a new primary gives the approved one', () {
        final c = colors
            .withPrimary(const Color(0xFFB4470F))
            .withPrimary(colors.primary);
        for (final (color, approved) in [
          (c.primary, colors.primary),
          (c.onPrimary, colors.onPrimary),
          (c.primaryHover, colors.primaryHover),
          (c.primaryPress, colors.primaryPress),
          (c.onPrimary2, colors.onPrimary2),
        ]) {
          // The approved values are rounded to a whole step.
          expect(color.r * 255, closeTo(approved.r * 255, 1.01));
        }
      });

      test('an empty style changes nothing', () {
        const style = NamaaStyle();
        expect(style.filled(colors), same(colors));
        expect(style.holding(colors), same(colors));
        expect(style.tinted(colors), same(colors));
        expect(style.cornersOr(20), BorderRadius.circular(20));
        expect(
          style.innerCorners(14, 4, TextDirection.rtl),
          BorderRadius.circular(14),
        );
      });

      test('words are readable on any primary', () {
        for (final surface in _surfaces) {
          final c = colors.withPrimary(surface);
          _expectSeen('words', c.onPrimary, c.primary, 4.5);
          _expectSeen('quiet words', c.onPrimary2, c.primary, 4.5);
          _expectSeen('hover', c.onPrimary, c.primaryHover, 4.5);
          _expectSeen('press', c.onPrimary, c.primaryPress, 4.5);
          _expectSeen('edge', c.primaryEdge, c.bg, 3);
        }
      });

      test('words are readable on any surface', () {
        for (final surface in _surfaces) {
          for (final c in [colors.over(surface), colors.filledWith(surface)]) {
            for (final (what, color) in [
              ('text', c.text),
              ('text2', c.text2),
              ('text3', c.text3),
              ('danger', c.danger),
              ('success', c.success),
              ('warning', c.warning),
            ]) {
              _expectSeen(what, color, surface, 4.5);
              _expectSeen('$what in a card', color, c.fill, 4.5);
            }
            _expectSeen('line', c.line, surface, 3);
            _expectSeen('primary', c.primary, surface, 3);
            _expectSeen('on primary', c.onPrimary, c.primary, 4.5);
            _expectSeen('soft hover', c.text, c.softHover, 4.5);
            _expectSeen('soft press', c.text, c.softPress, 4.5);
          }
        }
      });

      test('the quieter words follow other words', () {
        const words = Color(0xFF7A1FA2);
        final c = colors.withWords(
          name == 'light' ? words : const Color(0xFFE1BEE7),
        );
        expect(c.text2, isNot(colors.text2));
        _expectSeen('text2', c.text2, c.bg, 4.5);
        _expectSeen('text3', c.text3, c.bg, 4.5);
      });
    });
  }

  test('the style of an item comes before the one of its group', () {
    const group = NamaaStyle(color: Color(0xFF00FF00), height: 60);
    const item = NamaaStyle(color: Color(0xFFFF0000));
    expect(
      item.or(group),
      const NamaaStyle(color: Color(0xFFFF0000), height: 60),
    );
  });
}
