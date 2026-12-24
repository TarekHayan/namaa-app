import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/identity_tokens.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_shadows.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/theme/namaa_theme.dart';

List<int> _values(NamaaColors c) => [
  for (final color in [
    c.bg,
    c.card,
    c.window,
    c.fill,
    c.border,
    c.line,
    c.text,
    c.text2,
    c.text3,
    c.danger,
    c.success,
    c.warning,
  ])
    color.toARGB32() & 0xFFFFFF,
];

void main() {
  // Expected values are copied from DESIGN.md.
  test('colors', () {
    expect(_values(NamaaColors.light), [
      0xffffff,
      0xffffff,
      0xffffff,
      0xf5f5f5,
      0xe8e8e8,
      0x8a8a8a,
      0x111111,
      0x5a5a5a,
      0x6e6e6e,
      0xb3261e,
      0x1f6f43,
      0x9a4c00,
    ]);
    expect(_values(NamaaColors.dark), [
      0x000000,
      0x0b0b0b,
      0x161616,
      0x1c1c1c,
      0x282828,
      0x7a7a7a,
      0xf2f2f2,
      0xa8a8a8,
      0x8f8f8f,
      0xff8f85,
      0x7fd3a0,
      0xffb36b,
    ]);
  });

  test('colors blend and copy field by field', () {
    expect(
      _values(NamaaColors.light.lerp(NamaaColors.dark, 1)),
      _values(NamaaColors.dark),
    );
    final copy = NamaaColors.light.copyWith(text: const Color(0xFF123456));
    expect(copy.text, const Color(0xFF123456));
    expect(copy.text2, NamaaColors.light.text2);
  });

  test('text styles', () {
    for (final (style, size, line, weight) in const [
      (NamaaText.display, 44, 58, 500),
      (NamaaText.title1, 30, 42, 500),
      (NamaaText.title2, 22, 34, 500),
      (NamaaText.title3, 18, 30, 500),
      (NamaaText.body, 16, 28, 400),
      (NamaaText.label, 16, 24, 500),
      (NamaaText.small, 14, 22, 400),
      (NamaaText.caption, 12, 18, 500),
      (NamaaText.number, 48, 60, 300),
    ]) {
      expect(style.fontFamily, 'Thmanyah Sans');
      expect(style.fontSize, size);
      expect(style.fontSize! * style.height!, closeTo(line, 0.001));
      expect(style.fontWeight!.value, weight);
      expect(style.letterSpacing, 0);
    }
    expect((NamaaText.digitCellLight, NamaaText.digitCell), (0.65, 0.70));
  });

  test('spacing, radius, icon sizes and border', () {
    expect(
      [
        NamaaSpace.s1,
        NamaaSpace.s2,
        NamaaSpace.s3,
        NamaaSpace.s4,
        NamaaSpace.s5,
        NamaaSpace.s6,
      ],
      [4, 8, 16, 24, 40, 64],
    );
    expect([NamaaRadius.sm, NamaaRadius.md, NamaaRadius.lg], [16, 28, 40]);
    expect(
      [NamaaIconSize.sm, NamaaIconSize.md, NamaaIconSize.lg],
      [20, 24, 32],
    );
    expect(NamaaLine.border, 1);
  });

  test('motion', () {
    expect(
      [
        NamaaMotion.fastEnter,
        NamaaMotion.fastExit,
        NamaaMotion.baseEnter,
        NamaaMotion.baseExit,
        NamaaMotion.calmEnter,
        NamaaMotion.calmExit,
      ].map((d) => d.inMilliseconds),
      [180, 180, 360, 180, 640, 360],
    );
    expect(
      NamaaMotion.easeEnter.toString(),
      const Cubic(0.16, 1, 0.3, 1).toString(),
    );
    expect(
      NamaaMotion.easeExit.toString(),
      const Cubic(0.7, 0, 0.84, 0).toString(),
    );
    expect(IdentityMotion.grow, NamaaMotion.easeEnter);
  });

  testWidgets('reduce motion turns every duration into zero', (tester) async {
    for (final reduce in [false, true]) {
      late Duration duration;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: Builder(
            builder: (context) {
              duration = NamaaMotion.of(context, NamaaMotion.calmEnter);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(duration, reduce ? Duration.zero : NamaaMotion.calmEnter);
    }
  });

  for (final brightness in Brightness.values) {
    final light = brightness == Brightness.light;
    final colors = light ? NamaaColors.light : NamaaColors.dark;

    testWidgets('shadows in ${brightness.name} mode', (tester) async {
      late List<BoxShadow> card, window;
      await tester.pumpWidget(
        Theme(
          data: namaaTheme(brightness),
          child: Builder(
            builder: (context) {
              card = NamaaShadows.card(context);
              window = NamaaShadows.window(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(
        card,
        light
            ? const [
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
              ]
            : isEmpty,
      );
      expect(
        window,
        light
            ? const [
                BoxShadow(
                  color: Color.fromRGBO(0, 0, 0, 0.12),
                  offset: Offset(0, 24),
                  blurRadius: 64,
                ),
              ]
            : isEmpty,
      );
    });

    test('${brightness.name} theme uses our values only', () {
      final theme = namaaTheme(brightness);
      final s = theme.colorScheme;
      expect(theme.scaffoldBackgroundColor, colors.bg);
      expect(theme.extension<NamaaColors>(), colors);
      expect(theme.iconTheme.size, NamaaIconSize.md);
      expect(theme.textTheme.bodyMedium!.fontFamily, NamaaText.family);
      expect(theme.textTheme.bodyMedium!.fontSize, 16);
      expect(theme.textTheme.bodyMedium!.color, colors.text);

      final ours = _values(colors);
      for (final color in [
        s.primary,
        s.onPrimary,
        s.primaryContainer,
        s.onPrimaryContainer,
        s.secondary,
        s.onSecondary,
        s.secondaryContainer,
        s.onSecondaryContainer,
        s.tertiary,
        s.onTertiary,
        s.tertiaryContainer,
        s.onTertiaryContainer,
        s.error,
        s.onError,
        s.errorContainer,
        s.onErrorContainer,
        s.surface,
        s.onSurface,
        s.surfaceDim,
        s.surfaceBright,
        s.surfaceContainerLowest,
        s.surfaceContainerLow,
        s.surfaceContainer,
        s.surfaceContainerHigh,
        s.surfaceContainerHighest,
        s.onSurfaceVariant,
        s.outline,
        s.outlineVariant,
        s.inverseSurface,
        s.onInverseSurface,
        s.inversePrimary,
      ]) {
        expect(ours, contains(color.toARGB32() & 0xFFFFFF));
      }
      expect(s.surfaceTint.a, 0);
    });
  }
}
