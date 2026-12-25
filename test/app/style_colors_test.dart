import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/widgets/namaa_button.dart';

import '../support/catalogue.dart';
import '../support/namaa_host.dart';
import '../support/scenes.dart';

const _green = Color(0xFF0E5A43);
const _yellow = Color(0xFFFFC94D);

NamaaColors _colorsAt(WidgetTester tester, Finder finder) =>
    NamaaColors.of(tester.element(finder));

NamaaColors _warm(NamaaColors c) => c.withPrimary(const Color(0xFFB4470F));

void main() {
  for (final platform in [mobile, desktop]) {
    group(platform.name, () {
      for (final (brightness, language, style) in [
        (Brightness.light, 'ar', const NamaaStyle(color: _green)),
        (Brightness.light, 'en', const NamaaStyle(accent: _yellow)),
        (Brightness.dark, 'ar', const NamaaStyle(color: _yellow)),
        (
          Brightness.dark,
          'en',
          const NamaaStyle(color: Color(0xFFFFF3E0), accent: _green),
        ),
      ]) {
        testWidgets('words stay readable in the ${brightness.name} theme, '
            '$language', (tester) async {
          final semantics = tester.ensureSemantics();
          for (final MapEntry(key: name, value: build) in catalogue.entries) {
            await tester.pumpWidget(const SizedBox());
            await pumpNamaa(
              tester,
              SingleChildScrollView(child: build(style)),
              platform: platform,
              brightness: brightness,
              language: language,
              still: true,
            );
            await tester.pump(const Duration(seconds: 1));
            await expectLater(
              tester,
              meetsGuideline(textContrastGuideline),
              reason: name,
            );
          }
          semantics.dispose();
        });

        testWidgets('the parts around a page are readable in the '
            '${brightness.name} theme, $language', (tester) async {
          for (final MapEntry(key: name, value: scene) in scenes.entries) {
            await tester.pumpWidget(const SizedBox());
            await showScene(
              tester,
              scene,
              style,
              platform: platform,
              brightness: brightness,
              language: language,
            );
            expect(tester.takeException(), isNull, reason: name);
            for (final element in find.byType(Text).hitTestable().evaluate()) {
              final colors = NamaaColors.of(element);
              expect(
                NamaaColors.contrast(
                  colors.text,
                  Color.alphaBlend(
                    colors.bg,
                    brightness == Brightness.light
                        ? const Color(0xFFFFFFFF)
                        : const Color(0xFF000000),
                  ),
                ),
                greaterThanOrEqualTo(4.5),
                reason: '$name: $element',
              );
            }
          }
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 10));
        });
      }

      testWidgets('a tint reaches what opens above the page', (tester) async {
        for (final MapEntry(key: name, value: scene) in scenes.entries) {
          await tester.pumpWidget(const SizedBox());
          await showScene(
            tester,
            (
              page: (s) => NamaaTint(change: _warm, child: scene.page(s)),
              open: scene.open,
            ),
            const NamaaStyle(),
            platform: platform,
          );
          // The toasts are above every page, so they are not of one screen.
          for (final element in find.byType(NamaaButton).evaluate()) {
            if (name == 'toasts') continue;
            expect(
              NamaaColors.of(element).primary,
              const Color(0xFFB4470F),
              reason: name,
            );
          }
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 10));
      });
    });
  }

  testWidgets('a tint follows the theme, also in an open sheet', (
    tester,
  ) async {
    Widget page(NamaaStyle s) =>
        NamaaTint(change: _warm, child: scenes['sheet']!.page(s));
    final scene = (page: page, open: scenes['sheet']!.open);
    await showScene(tester, scene, const NamaaStyle(), platform: mobile);
    final done = find.widgetWithText(NamaaButton, 'Done');
    expect(_colorsAt(tester, done).text, NamaaColors.light.text);
    await pumpNamaa(
      tester,
      page(const NamaaStyle()),
      platform: mobile,
      brightness: Brightness.dark,
      center: false,
      still: true,
    );
    await tester.pump(const Duration(seconds: 1));
    final colors = _colorsAt(tester, done);
    expect(colors.text, NamaaColors.dark.text);
    expect(colors.primary, const Color(0xFFB4470F));
  });

  testWidgets('a tint inside another adds to it', (tester) async {
    await pumpNamaa(
      tester,
      NamaaTint(
        change: (c) => c.over(const Color(0xFFFFF3E0)),
        child: const NamaaTint(change: _warm, child: Text('Words')),
      ),
      platform: mobile,
    );
    final colors = _colorsAt(tester, find.text('Words'));
    expect(colors.bg, const Color(0xFFFFF3E0));
    expect(colors.primary, const Color(0xFFB4470F));
  });
}
