import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_password_rules.dart';
import 'package:namaa/foundation/account/password_rule.dart';
import 'package:namaa/l10n/namaa_strings_ar.dart';
import 'package:namaa/l10n/namaa_strings_en.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../support/namaa_host.dart';
import '../support/real_fonts.dart';

const _length = PasswordRule.length;
const _number = PasswordRule.number;
const _symbol = PasswordRule.symbol;

Future<void> _show(
  WidgetTester tester, {
  Set<PasswordRule> met = const {},
  int letters = 0,
  bool missing = false,
  TargetPlatform platform = mobile,
  String language = 'ar',
  double width = 342,
  double textScale = 1,
  bool still = false,
}) => pumpNamaa(
  tester,
  SizedBox(
    width: width,
    child: NamaaPasswordRules(met: met, letters: letters, missing: missing),
  ),
  platform: platform,
  language: language,
  textScale: textScale,
  still: still,
);

Finder _rule(PasswordRule rule) => find.byKey(ValueKey(rule));
Rect _at(WidgetTester tester, PasswordRule rule) => tester.getRect(_rule(rule));

T _in<T extends Widget>(WidgetTester tester, PasswordRule rule, [int i = 0]) =>
    tester.widget<T>(
      find.descendant(of: _rule(rule), matching: find.byType(T)).at(i),
    );

/// The ring, the filled circle, the warning, and the color of the word.
(double, double, double, Color?) _looks(
  WidgetTester tester,
  PasswordRule rule,
) => (
  _in<AnimatedOpacity>(tester, rule).opacity,
  _in<AnimatedScale>(tester, rule).scale,
  _in<AnimatedOpacity>(tester, rule, 1).opacity,
  _in<AnimatedDefaultTextStyle>(tester, rule).style.color,
);

void main() {
  final ar = NamaaStringsAr();
  final en = NamaaStringsEn();
  setUpAll(loadRealFonts);

  testWidgets('not yet, met and missing look apart, at one size', (
    tester,
  ) async {
    await _show(tester);
    final colors = NamaaColors.of(
      tester.element(find.byType(NamaaPasswordRules)),
    );
    final sizes = [for (final rule in PasswordRule.values) _at(tester, rule)];
    expect(_looks(tester, _length), (1, 0, 0, colors.text2));

    await _show(tester, met: {_length}, letters: 8, missing: true);
    await tester.pumpAndSettle();
    expect(_looks(tester, _length), (0, 1, 0, colors.text));
    expect(_looks(tester, _number), (0, 0, 1, colors.danger));
    expect([for (final rule in PasswordRule.values) _at(tester, rule)], sizes);
    final warning = find.descendant(
      of: _rule(_number),
      matching: find.byIcon(PhosphorIconsLight.warningCircle),
    );
    expect(tester.getSize(warning), const Size(20, 20));
  });

  for (final (platform, gap) in [(mobile, 16.0), (desktop, 24.0)]) {
    testWidgets('the rules are $gap apart on ${platform.name}', (tester) async {
      await _show(tester, platform: platform);
      expect(
        _at(tester, _length).left - _at(tester, _number).right,
        closeTo(gap, 0.01),
      );
      expect(
        _at(tester, _number).left - _at(tester, _symbol).right,
        closeTo(gap, 0.01),
      );
    });
  }

  // The note of a field at 360 wide is 264, and a narrower one makes the line
  // stick out.
  for (final (width, out) in [(264.0, -0.23), (256.0, 7.77)]) {
    testWidgets('English in $width stays on one line, 8 apart', (tester) async {
      await _show(tester, language: 'en', width: width);
      final box = tester.getRect(find.byType(NamaaPasswordRules));
      final first = _at(tester, _length);
      final last = _at(tester, _symbol);
      expect(last.top, first.top);
      expect(_at(tester, _number).left - first.right, closeTo(8, 0.01));
      expect(first.left, box.left);
      expect(last.right - box.right, closeTo(out, 0.05));
      expect(tester.takeException(), isNull);
    });
  }

  for (final language in ['ar', 'en']) {
    testWidgets('large text takes whole rules to the next line in $language', (
      tester,
    ) async {
      await _show(tester, language: language, width: 264, textScale: 2);
      final box = tester.getRect(find.byType(NamaaPasswordRules));
      expect(_at(tester, _symbol).top, greaterThan(_at(tester, _length).top));
      for (final rule in PasswordRule.values) {
        expect(_at(tester, rule).height, 44);
        expect(_at(tester, rule).left, greaterThanOrEqualTo(box.left));
        expect(_at(tester, rule).right, lessThanOrEqualTo(box.right));
      }
      expect(tester.takeException(), isNull);
      // A rule wider than the whole line gets shorter.
      await _show(tester, language: language, width: 90, textScale: 2);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('each change takes its own time', (tester) async {
    Duration ring() => _in<AnimatedOpacity>(tester, _length).duration;
    Duration circle() => _in<AnimatedScale>(tester, _length).duration;
    await _show(tester);
    await _show(tester, met: {_length}, letters: 8);
    expect(circle(), NamaaMotion.baseEnter);
    expect(ring(), NamaaMotion.baseEnter);
    expect(_in<AnimatedScale>(tester, _length).curve, NamaaMotion.easeEnter);
    // The ring waits for the circle.
    await tester.pump(const Duration(milliseconds: 170));
    final opacity = find.descendant(
      of: _rule(_length),
      matching: find.byType(FadeTransition),
    );
    expect(tester.widget<FadeTransition>(opacity.first).opacity.value, 1);
    await tester.pumpAndSettle();

    await _show(tester, letters: 7);
    expect(circle(), NamaaMotion.fastExit);
    expect(ring(), NamaaMotion.fastEnter);
    expect(_in<AnimatedScale>(tester, _length).curve, NamaaMotion.easeExit);
    expect(
      _in<AnimatedDefaultTextStyle>(tester, _length).duration,
      NamaaMotion.fastEnter,
    );
    await tester.pumpAndSettle();
  });

  testWidgets('less motion changes at once', (tester) async {
    await _show(tester, still: true);
    await _show(tester, still: true, met: {_length}, letters: 8);
    expect(_in<AnimatedScale>(tester, _length).duration, Duration.zero);
    expect(_in<AnimatedOpacity>(tester, _length).duration, Duration.zero);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  for (final strings in [ar, en]) {
    final language = strings.localeName;
    testWidgets('a screen reader hears each state in $language', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _show(tester, language: language, met: {_length});
      expect(
        find.bySemanticsLabel(
          strings.passwordRuleMet(strings.passwordRuleLength),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          strings.passwordRuleNotMet(strings.passwordRuleNumber),
        ),
        findsOneWidget,
      );
      await _show(tester, language: language, missing: true);
      expect(
        find.bySemanticsLabel(
          strings.passwordRuleMissing(strings.passwordRuleSymbol),
        ),
        findsOneWidget,
      );
      semantics.dispose();
    });
  }

  testWidgets('all three are read once, after typing stops', (tester) async {
    final semantics = tester.ensureSemantics();
    String said() => tester
        .widget<Semantics>(
          find
              .descendant(
                of: find.byType(NamaaPasswordRules),
                matching: find.byType(Semantics),
              )
              .first,
        )
        .properties
        .label!;
    Future<void> wait(int ms) => tester.pump(Duration(milliseconds: ms));

    await _show(tester, still: true);
    await wait(2000);
    expect(said(), '');

    await _show(tester, still: true, met: {_number}, letters: 1);
    await wait(800);
    // Another letter, with the same rules, holds it back.
    await _show(tester, still: true, met: {_number}, letters: 2);
    await wait(800);
    expect(said(), '');
    await wait(100);
    final sentence = [
      ar.passwordRuleNotMet(ar.passwordRuleLength),
      ar.passwordRuleMet(ar.passwordRuleNumber),
      ar.passwordRuleNotMet(ar.passwordRuleSymbol),
    ].join('. ');
    expect(said(), sentence);
    expect(
      tester.getSemantics(find.bySemanticsLabel(sentence)),
      isSemantics(isLiveRegion: true),
    );

    await _show(tester, still: true, met: {_number}, letters: 3);
    await wait(900);
    expect(said(), sentence);
    await _show(tester, still: true);
    await wait(900);
    expect(said(), '');
    semantics.dispose();
  });

  testWidgets('rules that come back with something written are read', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _show(tester, still: true, met: {_number}, letters: 1);
    await tester.pump(const Duration(milliseconds: 900));
    expect(
      find.bySemanticsLabel(
        [
          ar.passwordRuleNotMet(ar.passwordRuleLength),
          ar.passwordRuleMet(ar.passwordRuleNumber),
          ar.passwordRuleNotMet(ar.passwordRuleSymbol),
        ].join('. '),
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('a field turns red for what is missing, and an error takes the '
      'place of the rules', (tester) async {
    Future<void> field({bool missing = false, String? error}) async {
      await pumpNamaa(
        tester,
        NamaaField(
          label: 'كلمة السر',
          kind: NamaaFieldKind.password,
          help: 'help',
          error: error,
          newPassword: NamaaNewPassword(
            met: const {},
            letters: 0,
            missing: missing,
          ),
        ),
        platform: mobile,
      );
      await tester.pumpAndSettle();
    }

    bool red() =>
        tester.widget<NamaaFieldBox>(find.byType(NamaaFieldBox)).error;

    await field();
    expect(red(), isFalse);
    expect(find.text('help'), findsNothing);
    expect(
      tester.getRect(find.byType(NamaaPasswordRules)).top -
          tester.getRect(find.byType(NamaaFieldBox)).bottom,
      4,
    );
    await field(missing: true);
    expect(red(), isTrue);
    await field(error: 'leaked');
    expect(find.text('leaked'), findsOneWidget);
    expect(find.byType(NamaaPasswordRules), findsNothing);
    await field();
    expect(find.text('leaked'), findsNothing);
    expect(find.byType(NamaaPasswordRules), findsOneWidget);
  });

  test('the words of the rules', () {
    expect(ar.passwordRuleLength, '8 حروف أو أكتر');
    expect(en.passwordRuleSymbol, 'Symbol');
  });
}
