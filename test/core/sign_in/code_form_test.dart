import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/widgets/namaa_link.dart';
import 'package:namaa/core/sign_in/pieces/code_boxes.dart';
import 'package:namaa/core/sign_in/pieces/form_news.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/core/welcome/stage/welcome_words.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:namaa/l10n/namaa_strings_ar.dart';
import 'package:namaa/l10n/namaa_strings_en.dart';

import '../../support/namaa_host.dart';
import '../../support/real_fonts.dart';
import 'sign_in_host.dart';

/// Opens the create screen and goes on to the code.
Future<SignInHost> _toCode(
  WidgetTester tester, {
  TargetPlatform platform = mobile,
  Size? size,
  String language = 'ar',
  double textScale = 1,
  bool still = true,
  String email = 'nour@mail.com',
}) async {
  final page = await pumpSignIn(
    tester,
    platform: platform,
    size: size,
    language: language,
    textScale: textScale,
    still: still,
  );
  if (!still) await pumpFor(tester, 2000);
  await makeAccount(tester, email: email);
  // The boxes take the focus after half a second.
  await pumpFor(tester, 1200);
  return page;
}

TextField _field(WidgetTester tester) => tester.widget(byName('field_code'));
String _written(WidgetTester tester) => _field(tester).controller!.text;
bool _focused(WidgetTester tester) => _field(tester).focusNode!.hasFocus;

Future<void> _type(WidgetTester tester, String digits) async {
  await tester.enterText(byName('field_code'), digits);
  await tester.pump();
  await tester.pump();
}

/// The colour and the width of the edge of a box.
(Color, double) _edge(WidgetTester tester, int i) {
  final box = tester.widget(byName('code_box_$i'));
  final decoration =
      (box is AnimatedContainer
              ? box.decoration
              : (box as DecoratedBox).decoration)!
          as BoxDecoration;
  final side = (decoration.border! as Border).top;
  return (side.color, side.width);
}

NamaaColors _colors(WidgetTester tester) =>
    NamaaColors.of(tester.element(byName('field_code')));

/// From `layout.json` of the approved design, in Arabic: the plant, the title,
/// the sentence, the email line, the message, the foot, the language, and then
/// the six boxes.
const _layout = [
  (
    mobile,
    Size(390, 844),
    [
      [109.0, 56.0, 172.0, 172.0],
      [24.0, 228.0, 342.0, 40.0],
      [24.0, 272.0, 342.0, 28.0],
      [24.0, 300.0, 342.0, 28.0],
      [24.0, 436.0, 342.0, 28.0],
      [24.0, 780.0, 342.0, 48.0],
      [24.0, 12.0, 112.0, 48.0],
    ],
    [24.0, 80.3, 136.7, 205.0, 261.3, 317.7],
    [360.0, 48.3, 64.0],
  ),
  (
    mobile,
    Size(360, 640),
    [
      [95.0, 56.0, 170.0, 170.0],
      [24.0, 226.0, 312.0, 40.0],
      [24.0, 270.0, 312.0, 28.0],
      [24.0, 298.0, 312.0, 28.0],
      [24.0, 434.0, 312.0, 28.0],
      [24.0, 576.0, 312.0, 48.0],
      [24.0, 12.0, 112.0, 48.0],
    ],
    [24.0, 75.3, 126.7, 190.0, 241.3, 292.7],
    [358.0, 43.3, 64.0],
  ),
  (
    mobile,
    Size(430, 932),
    [
      [129.0, 56.0, 172.0, 172.0],
      [24.0, 228.0, 382.0, 40.0],
      [24.0, 272.0, 382.0, 28.0],
      [24.0, 300.0, 382.0, 28.0],
      [24.0, 436.0, 382.0, 28.0],
      [24.0, 868.0, 382.0, 48.0],
      [24.0, 12.0, 112.0, 48.0],
    ],
    [33.0, 93.0, 153.0, 225.0, 285.0, 345.0],
    [360.0, 52.0, 64.0],
  ),
  (
    desktop,
    Size(1280, 800),
    [
      [106.7, 240.0, 320.0, 320.0],
      [646.7, 255.0, 520.0, 58.0],
      [646.7, 317.0, 520.0, 30.0],
      [646.7, 347.0, 520.0, 30.0],
      [646.7, 501.0, 520.0, 28.0],
      [646.7, 545.0, 520.0, 40.0],
      [24.0, 16.0, 102.0, 36.0],
    ],
    [646.7, 732.7, 818.7, 918.7, 1004.7, 1090.7],
    [409.0, 76.0, 80.0],
  ),
  (
    desktop,
    Size(1920, 936),
    [
      [200.0, 268.0, 400.0, 400.0],
      [1060.0, 310.0, 600.0, 68.0],
      [1060.0, 382.0, 600.0, 34.0],
      [1060.0, 416.0, 600.0, 30.0],
      [1060.0, 582.0, 600.0, 28.0],
      [1060.0, 626.0, 600.0, 40.0],
      [24.0, 16.0, 102.0, 36.0],
    ],
    [1060.0, 1159.3, 1258.7, 1372.0, 1471.3, 1570.7],
    [478.0, 89.3, 92.0],
  ),
  (
    desktop,
    Size(880, 600),
    [
      [53.3, 170.0, 260.0, 260.0],
      [406.7, 164.0, 433.3, 50.0],
      [406.7, 218.0, 433.3, 28.0],
      [406.7, 246.0, 433.3, 30.0],
      [406.7, 388.0, 433.3, 28.0],
      [406.7, 420.0, 433.3, 40.0],
      [24.0, 16.0, 102.0, 36.0],
    ],
    [406.7, 478.2, 549.8, 635.3, 706.9, 778.4],
    [308.0, 61.5, 68.0],
  ),
];

const _parts = [
  'plant_box',
  'title',
  'sentence',
  'email_line',
  'code_message',
  'bottom_line',
  'language_button',
];

void main() {
  final ar = NamaaStringsAr();
  final en = NamaaStringsEn();
  setUpAll(loadRealFonts);

  group('the digits', () {
    String after(String before, String typed) => const CodeFormatter()
        .formatEditUpdate(
          TextEditingValue(text: before),
          TextEditingValue(text: typed),
        )
        .text;

    test('Arabic and Persian ones are written as the others', () {
      expect(after('', '١٢٣۴۵۶'), '123456');
    });

    test('nothing else is written, and no more than six', () {
      expect(after('12', '12a'), '12');
      expect(after('12', '12 .-'), '12');
      expect(after('123456', '1234567'), '123456');
    });

    test('a whole code that is pasted takes the place of what was there', () {
      expect(after('123', '123654321'), '654321');
      expect(after('12', '12123456'), '123456');
      expect(after('123456', '123456 998877'), '998877');
      expect(after('', 'Your code: 482 913'), '482913');
    });

    test('nothing changes while it is locked', () {
      final kept = CodeFormatter(locked: () => true).formatEditUpdate(
        const TextEditingValue(text: '12'),
        const TextEditingValue(text: '123'),
      );
      expect(kept.text, '12');
    });
  });

  group('everything is where the design says', () {
    void check(
      WidgetTester tester,
      TargetPlatform platform,
      Size size,
      List<List<double>> boxes,
      List<double> lefts,
      List<double> box, {
      bool mirrored = false,
    }) {
      for (final (i, name) in _parts.indexed) {
        final [x, y, w, h] = boxes[i];
        final at = rectOf(tester, name);
        if (name == 'language_button') {
          // The button of Welcome is as wide as its word.
          expect(at.top, closeTo(y, 1.5));
          expect(
            mirrored ? at.right : at.left,
            closeTo(mirrored ? size.width - x : x, 1.5),
          );
          continue;
        }
        near(at, [mirrored ? size.width - x - w : x, y, w, h], name);
      }
      final [top, width, height] = box;
      for (var i = 0; i < 6; i++) {
        // The boxes go from the left in both languages.
        final left = mirrored ? size.width - lefts[5 - i] - width : lefts[i];
        near(rectOf(tester, 'code_box_$i'), [
          left,
          top,
          width,
          height,
        ], 'box $i');
      }
      // The font of the system is not here, so only its line is measured.
      final email = rectOf(tester, 'email_text');
      expect(email.top, closeTo(boxes[3][1], 1.5));
      expect(email.height, closeTo(boxes[3][3], 1.5));
      final change = tester.getRect(find.byType(NamaaLink).first);
      // Centred on the phone, and at the start of the form on the computer.
      final [x, _, w, _] = boxes[3];
      if (platform == mobile) {
        expect(
          email.expandToInclude(change).center.dx,
          closeTo(size.width / 2, 1.5),
        );
      } else if (mirrored) {
        expect(email.left, closeTo(size.width - x - w, 1.5));
      } else {
        expect(email.right, closeTo(x + w, 1.5));
      }
      expect(
        (email.left - change.right).abs() < 12.5 ||
            (change.left - email.right).abs() < 12.5,
        isTrue,
      );
    }

    for (final (platform, size, boxes, lefts, box) in _layout) {
      testWidgets('at ${size.width.toInt()} by ${size.height.toInt()}', (
        tester,
      ) async {
        await _toCode(tester, platform: platform, size: size);
        check(tester, platform, size, boxes, lefts, box);
        expect(tester.takeException(), isNull);
      });
    }

    for (final (platform, size, boxes, lefts, box) in [
      _layout[0],
      _layout[3],
    ]) {
      testWidgets('mirrored in English on ${platform.name}', (tester) async {
        await _toCode(tester, platform: platform, size: size, language: 'en');
        check(tester, platform, size, boxes, lefts, box, mirrored: true);
      });
    }

    for (final (platform, size) in const [
      (mobile, Size(360, 640)),
      (desktop, Size(880, 600)),
    ]) {
      testWidgets('nothing overflows with large text and a long email on '
          '${platform.name}', (tester) async {
        final page = await _toCode(
          tester,
          platform: platform,
          size: size,
          textScale: 2,
          email: 'a.very.long.name.of.somebody@a-long-domain.example.com',
        );
        page.account.codeAnswer = SignInProblem.offline;
        await _type(tester, '123456');
        await pumpFor(tester, 600);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('its words are in English too', (tester) async {
      await _toCode(tester, language: 'en');
      expect(find.text(en.codeResendIn), findsOneWidget);
      expect(find.text(en.codeChangeEmail), findsOneWidget);
    });

    testWidgets('the email is in the font of the system, from the left', (
      tester,
    ) async {
      await _toCode(tester);
      final email = tester.widget<Text>(
        find.descendant(of: byName('email_text'), matching: find.byType(Text)),
      );
      expect(email.data, 'nour@mail.com');
      expect(email.textDirection, TextDirection.ltr);
      expect(email.style!.fontFamily, isNot('Thmanyah Sans'));
      expect(email.style!.fontWeight, FontWeight.w500);
    });
  });

  group('the field', () {
    testWidgets('is one, for the phone to fill and a screen reader to read', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _toCode(tester);
      final field = _field(tester);
      expect(field.autofillHints, [AutofillHints.oneTimeCode]);
      expect(field.keyboardType, TextInputType.number);
      expect(field.enableSuggestions, isFalse);
      expect(field.autocorrect, isFalse);
      expect(field.enableInteractiveSelection, isTrue);
      expect(
        rectOf(tester, 'field_code').width,
        greaterThanOrEqualTo(
          rectOf(tester, 'code_box_5').right -
              rectOf(tester, 'code_box_0').left,
        ),
      );
      await _type(tester, '12');
      final node = tester.getSemantics(byName('field_code'));
      expect(node.label, contains(ar.codeLabel));
      expect(node.value, '12');
      // The boxes are for the eye.
      expect(find.bySemanticsLabel('1'), findsNothing);
      semantics.dispose();
    });

    testWidgets('the caret stays at the end', (tester) async {
      await _toCode(tester);
      await _type(tester, '123');
      _field(tester).controller!.selection = const TextSelection.collapsed(
        offset: 0,
      );
      expect(
        _field(tester).controller!.selection,
        const TextSelection.collapsed(offset: 3),
      );
    });

    for (final platform in [TargetPlatform.iOS, TargetPlatform.windows]) {
      testWidgets('takes the focus 500 after the screen opens on '
          '${platform.name}', (tester) async {
        await pumpSignIn(tester, platform: platform, still: false);
        await pumpFor(tester, 2500);
        await makeAccount(tester);
        await pumpFor(tester, 440);
        expect(_focused(tester), isFalse);
        await pumpFor(tester, 80);
        expect(_focused(tester), isTrue);
      }, variant: TargetPlatformVariant.only(platform));
    }

    testWidgets('takes the focus when the boxes arrive after its time', (
      tester,
    ) async {
      await pumpSignIn(tester, platform: mobile, still: false);
      await pumpFor(tester, 2500);
      await makeAccount(tester);
      // A slow phone: the times pass before it draws again.
      await tester.pump(const Duration(milliseconds: 700));
      await pumpFor(tester, 300);
      expect(_focused(tester), isTrue);
    });

    testWidgets('the current box has a heavier edge, and a caret', (
      tester,
    ) async {
      await _toCode(tester, still: false);
      final colors = _colors(tester);
      expect(_edge(tester, 0), (colors.text, 2));
      expect(_edge(tester, 1), (colors.line, 1));
      for (var i = 0; byName('code_caret').evaluate().isEmpty; i++) {
        expect(i, lessThan(60));
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(tester.getSize(byName('code_caret')), const Size(2, 28));
      // It blinks: seen for half of its time.
      var seen = 0;
      for (var i = 0; i < 55; i++) {
        await tester.pump(const Duration(milliseconds: 20));
        if (byName('code_caret').evaluate().isNotEmpty) seen++;
      }
      expect(seen, inInclusiveRange(25, 30));
      await _type(tester, '12');
      await pumpFor(tester, 200);
      expect(_edge(tester, 2), (colors.text, 2));
      expect(_edge(tester, 0), (colors.line, 1));
    });

    testWidgets('a digit rises into its box, and is felt', (tester) async {
      final haptics = recordHaptics(tester);
      await _toCode(tester, still: false);
      await pumpFor(tester, 3000);
      haptics.clear();
      final lean = motionOf(tester).pose.lean;
      await _type(tester, '4');
      final digit = find.descendant(
        of: byName('code_box_0'),
        matching: find.text('4'),
      );
      final low = tester.getCenter(digit).dy;
      await pumpFor(tester, 500);
      expect(low - tester.getCenter(digit).dy, greaterThan(5));
      expect(motionOf(tester).pose.lean, isNot(lean));
      expect(haptics, ['selectionClick']);
    });
  });

  group('the counter', () {
    testWidgets('counts down, then offers another code', (tester) async {
      await _toCode(tester);
      String left() =>
          tester.widget<Semantics>(byName('counter')).properties.label!;
      expect(left(), '0:59');
      await tester.pump(const Duration(seconds: 10));
      expect(left(), '0:49');
      expect(find.text(ar.codeResend), findsNothing);
      await tester.pump(const Duration(seconds: 50));
      expect(byName('counter'), findsNothing);
      expect(find.text(ar.codeResendIn), findsNothing);
      expect(find.text(ar.codeResend), findsOneWidget);
    });

    testWidgets('goes on while a code is taken, which is used by then', (
      tester,
    ) async {
      final page = await _toCode(tester, still: false);
      page.account.codeHold = Completer<void>();
      await _type(tester, '123456');
      page.account.codes.used(CodeKind.confirm, 'nour@mail.com');
      await tester.pump(const Duration(seconds: 1));
      expect(byName('counter'), findsOneWidget);
      page.account.codeHold!.complete();
      await pumpFor(tester, 300);
      expect(byName('counter'), findsOneWidget);
      expect(find.text(ar.codeResend), findsNothing);
      await pumpFor(tester, 3000);
    });

    testWidgets('coming back within the minute shows the rest', (tester) async {
      final page = await _toCode(tester);
      await tester.pump(const Duration(seconds: 20));
      await tester.tap(find.text(ar.codeChangeEmail));
      await pumpFor(tester, 600);
      await tester.tap(byName('main_button'));
      await tester.pump();
      await tester.pump();
      expect(page.account.asked, 2);
      final left = tester.widget<Semantics>(byName('counter')).properties.label;
      expect(left, anyOf('0:38', '0:39'));
    });

    testWidgets('its digits are in cells, from the left', (tester) async {
      await _toCode(tester);
      final cells = tester
          .widgetList<SizedBox>(
            find.descendant(
              of: byName('counter'),
              matching: find.byType(SizedBox),
            ),
          )
          .map((box) => box.width)
          .toList();
      expect(cells, [16 * 0.70, 16 * 0.35, 16 * 0.70, 16 * 0.70]);
      final row = tester.widget<Row>(
        find.descendant(of: byName('counter'), matching: find.byType(Row)),
      );
      expect(row.textDirection, TextDirection.ltr);
    });
  });

  group('checking', () {
    testWidgets('comes after the sixth digit, and there is no button', (
      tester,
    ) async {
      final page = await _toCode(tester);
      await _type(tester, '12345');
      expect(page.account.confirmed, isEmpty);
      await _type(tester, '١٢٣٤٥٦');
      expect(page.account.confirmed, [
        ('nour@mail.com', '123456', 'namaa#2026'),
      ]);
      expect(byName('main_button'), findsNothing);
    });

    testWidgets('that takes long says so, and the boxes take turns to rise', (
      tester,
    ) async {
      final page = await _toCode(tester, still: false);
      page.account.codeHold = Completer();
      await pumpFor(tester, 2000);
      final top = rectOf(tester, 'code_box_0').top;
      await _type(tester, '123456');
      await pumpFor(tester, 200);
      expect(find.text(ar.codeChecking), findsNothing);
      await pumpFor(tester, 100);
      expect(find.text(ar.codeChecking), findsOneWidget);
      // Read only meanwhile.
      await _type(tester, '12');
      expect(_written(tester), '123456');
      expect(
        tester.widget<NamaaLink>(find.byType(NamaaLink).first).onPressed,
        isNull,
      );
      var first = 0.0, last = 0.0;
      var order = <int>[];
      for (var i = 0; i < 45; i++) {
        await tester.pump(const Duration(milliseconds: 20));
        final a = top - rectOf(tester, 'code_box_0').top;
        final b = top - rectOf(tester, 'code_box_5').top;
        if (a > 5 && !order.contains(0)) order.add(0);
        if (b > 5 && !order.contains(5)) order.add(5);
        first = a > first ? a : first;
        last = b > last ? b : last;
      }
      expect(first, closeTo(6, 0.5));
      expect(last, closeTo(6, 0.5));
      expect(order, [0, 5]);
      page.account.codeHold!.complete();
      await pumpFor(tester, 100);
    });

    testWidgets('that is quick says nothing', (tester) async {
      final page = await _toCode(tester, still: false);
      page.account.codeAnswer = SignInProblem.offline;
      await _type(tester, '123456');
      await pumpFor(tester, 600);
      expect(find.text(ar.codeChecking), findsNothing);
    });
  });

  group('a code that is not taken', () {
    for (final (problem, words) in [
      (SignInProblem.wrongCode, ar.codeWrong),
      (SignInProblem.oldCode, ar.codeExpired),
    ]) {
      testWidgets('${problem.name} shakes the row and empties the boxes', (
        tester,
      ) async {
        final haptics = recordHaptics(tester);
        final page = await _toCode(tester, still: false);
        page.account.codeAnswer = problem;
        await pumpFor(tester, 3000);
        final left = rectOf(tester, 'code_box_0').left;
        final colors = _colors(tester);
        haptics.clear();
        await _type(tester, '123456');
        final sides = <double>[];
        for (var i = 0; i < 25; i++) {
          await tester.pump(const Duration(milliseconds: 20));
          sides.add(rectOf(tester, 'code_box_0').left - left);
        }
        expect(sides.reduce((a, b) => a < b ? a : b), lessThan(-7));
        expect(sides.reduce((a, b) => a > b ? a : b), greaterThan(5));
        expect(sides.last, 0);
        expect(haptics, contains('errorNotification'));
        expect(find.text(words), findsOneWidget);
        expect(_edge(tester, 0).$1, colors.danger);
        // Nothing is taken before the boxes are empty.
        await _type(tester, '9');
        expect(_written(tester), '123456');
        await pumpFor(tester, 340);
        expect(_written(tester), '');
        expect(_focused(tester), isTrue);
        await pumpFor(tester, 200);
        expect(find.text(words), findsOneWidget);
        expect(_edge(tester, 0), (colors.danger, 2));
        await _type(tester, '1');
        await pumpFor(tester, 400);
        expect(find.text(words), findsNothing);
        expect(_edge(tester, 0), (colors.line, 1));
      });
    }

    testWidgets('an old one offers another at once', (tester) async {
      final page = await _toCode(tester);
      page.account.codeAnswer = SignInProblem.oldCode;
      expect(find.text(ar.codeResend), findsNothing);
      await _type(tester, '123456');
      expect(find.text(ar.codeResend), findsOneWidget);
      expect(_written(tester), '');
    });

    testWidgets('the message has its icon, and is read at once', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final page = await _toCode(tester);
      page.account.codeAnswer = SignInProblem.wrongCode;
      await _type(tester, '123456');
      expect(
        tester.getSemantics(find.text(ar.codeWrong)),
        matchesSemantics(isLiveRegion: true, label: ar.codeWrong),
      );
      expect(
        tester.widget<Text>(find.text(ar.codeWrong)).style!.color,
        _colors(tester).danger,
      );
      semantics.dispose();
    });

    testWidgets('news keeps the digits, and typing again tries again', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      final page = await _toCode(tester, still: false);
      page.account.codeAnswer = SignInProblem.offline;
      await pumpFor(tester, 3000);
      await _type(tester, '123456');
      final before = motionOf(tester).pose.lean;
      await pumpFor(tester, 400);
      expect(motionOf(tester).pose.lean, isNot(before));
      expect(haptics, contains('errorNotification'));
      expect(find.byType(FormNews), findsOneWidget);
      expect(find.text(ar.commonOffline), findsOneWidget);
      expect(_written(tester), '123456');
      await _type(tester, '12345');
      await pumpFor(tester, 400);
      expect(find.text(ar.commonOffline), findsNothing);
      await _type(tester, '123457');
      expect(page.account.confirmed, hasLength(2));
    });
  });

  group('another code', () {
    testWidgets('empties the boxes, says so for a while, and counts again', (
      tester,
    ) async {
      final page = await _toCode(tester);
      await tester.pump(const Duration(seconds: 61));
      await _type(tester, '12');
      page.account.sendHold = Completer();
      await tester.tap(find.text(ar.codeResend));
      await tester.pump();
      // While it runs the link does nothing.
      await tester.tap(find.text(ar.codeResend));
      expect(page.account.sent, hasLength(1));
      page.account.sendHold!.complete();
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.text(ar.codeNewSent), findsOneWidget);
      expect(
        tester.widget<Text>(find.text(ar.codeNewSent)).style!.color,
        _colors(tester).success,
      );
      expect(_written(tester), '');
      expect(_focused(tester), isTrue);
      expect(byName('counter'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      expect(find.text(ar.codeNewSent), findsNothing);
    });

    testWidgets('that cannot be sent says why', (tester) async {
      final page = await _toCode(tester);
      await tester.pump(const Duration(seconds: 61));
      page.account.sendAnswer = SignInProblem.offline;
      await tester.tap(find.text(ar.codeResend));
      await tester.pump();
      await tester.pump();
      expect(find.text(ar.commonOffline), findsOneWidget);
      expect(find.text(ar.codeResend), findsOneWidget);
    });

    testWidgets('that fails after a wrong code leaves only the news', (
      tester,
    ) async {
      final page = await _toCode(tester);
      page.account.codeAnswer = SignInProblem.wrongCode;
      await tester.pump(const Duration(seconds: 61));
      await _type(tester, '123456');
      page.account.sendAnswer = SignInProblem.offline;
      await tester.tap(find.text(ar.codeResend));
      await tester.pump();
      await tester.pump();
      expect(find.text(ar.codeWrong), findsNothing);
      expect(find.text(ar.commonOffline), findsOneWidget);
    });
  });

  group('going back', () {
    Future<void> isBack(WidgetTester tester) async {
      await pumpFor(tester, 1000);
      expect(byName('field_code'), findsNothing);
      final email = tester.widget<TextField>(inputOf('field_email'));
      expect(email.controller!.text, 'nour@mail.com');
      expect(email.focusNode!.hasFocus, isTrue);
      expect(
        email.controller!.selection,
        const TextSelection.collapsed(offset: 13),
      );
      expect(
        tester.widget<TextField>(inputOf('field_password')).controller!.text,
        'namaa#2026',
      );
    }

    for (final platform in [TargetPlatform.iOS, TargetPlatform.windows]) {
      testWidgets(
        'by the link, to everything as written, on ${platform.name}',
        (tester) async {
          await _toCode(tester, platform: platform);
          await tester.tap(find.text(ar.codeChangeEmail));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(
            tester
                .widget<TextField>(inputOf('field_email'))
                .focusNode!
                .hasFocus,
            isFalse,
          );
          await isBack(tester);
        },
        variant: TargetPlatformVariant.only(platform),
      );
    }

    testWidgets('by Esc on the computer', (tester) async {
      await _toCode(tester, platform: desktop);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await isBack(tester);
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

    testWidgets('by Back on Android', (tester) async {
      await _toCode(tester, platform: TargetPlatform.android);
      await tester.binding.handlePopRoute();
      await isBack(tester);
    });

    testWidgets('not while the code is checked', (tester) async {
      final page = await _toCode(tester, platform: desktop);
      page.account.codeHold = Completer();
      await _type(tester, '123456');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.binding.handlePopRoute();
      await tester.tap(find.text(ar.codeChangeEmail));
      await tester.pump(const Duration(seconds: 1));
      expect(byName('field_code'), findsOneWidget);
      page.account.codeHold!.complete();
      await tester.pump();
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

    testWidgets('the boxes are empty when the code is opened again', (
      tester,
    ) async {
      await _toCode(tester);
      await _type(tester, '12');
      await tester.tap(find.text(ar.codeChangeEmail));
      await pumpFor(tester, 600);
      await tester.tap(byName('main_button'));
      await tester.pump();
      await tester.pump();
      expect(_written(tester), '');
    });
  });

  group('from one screen to the next', () {
    Future<SignInHost> create(WidgetTester tester, {bool still = false}) async {
      final page = await pumpSignIn(tester, still: still);
      await pumpFor(tester, 2500);
      await makeAccount(tester);
      return page;
    }

    testWidgets('the old content fades and takes nothing, the new one comes', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      final semantics = tester.ensureSemantics();
      await create(tester);
      expect(haptics.last, 'lightImpact');
      expect(find.byType(WelcomeTitle), findsNWidgets(2));
      expect(find.semantics.byLabel(ar.accountCreateText), findsNothing);
      await tester.tap(byName('google'), warnIfMissed: false);
      await pumpFor(tester, 100);
      expect(
        tester.widgetList<WelcomeTitle>(find.byType(WelcomeTitle)).last.shown,
        isFalse,
      );
      await pumpFor(tester, 120);
      expect(find.byType(WelcomeTitle), findsOneWidget);
      expect(
        tester.widget<WelcomeTitle>(find.byType(WelcomeTitle)).shown,
        true,
      );
      semantics.dispose();
    });

    testWidgets('the plant takes its time to its new place', (tester) async {
      await create(tester);
      Rect plant() => tester.widget<PottedPlant>(find.byType(PottedPlant)).box;
      final start = plant();
      await pumpFor(tester, 300);
      final middle = plant();
      await pumpFor(tester, 500);
      expect(start.top, 56);
      expect(start.width, closeTo(164, 0.5));
      expect(middle.width, inExclusiveRange(164, 172));
      expect(plant().width, closeTo(172, 0.5));
    });

    testWidgets('the email flies from its field to its place', (tester) async {
      await create(tester);
      double hidden() => tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: byName('email_text'),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      await pumpFor(tester, 40);
      expect(hidden(), 0);
      final from = tester.getTopLeft(byName('email_flight'));
      await pumpFor(tester, 300);
      final between = tester.getTopLeft(byName('email_flight'));
      expect(between, isNot(from));
      await pumpFor(tester, 500);
      expect(byName('email_flight'), findsNothing);
      expect(hidden(), 1);
      final to = rectOf(tester, 'email_text').topLeft;
      expect((between - to).distance, lessThan((from - to).distance));
    });

    testWidgets('the email does not fly back', (tester) async {
      await create(tester);
      await pumpFor(tester, 2000);
      await tester.tap(find.text(ar.codeChangeEmail));
      await tester.pump();
      expect(byName('email_flight'), findsNothing);
    });

    testWidgets('an email that was not seen does not fly', (tester) async {
      await pumpSignIn(tester, size: const Size(360, 640), still: false);
      await pumpFor(tester, 2500);
      await tester.enterText(inputOf('field_email'), 'nour@mail.com');
      await tester.enterText(inputOf('field_password'), 'namaa#2026');
      tester.view.viewInsets = const FakeViewPadding(bottom: 500);
      await pumpFor(tester, 600);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.pump();
      expect(byName('email_flight'), findsNothing);
    });

    testWidgets('with less motion everything changes at once', (tester) async {
      await create(tester, still: true);
      expect(find.byType(WelcomeTitle), findsOneWidget);
      expect(byName('email_flight'), findsNothing);
      expect(
        tester.widget<PottedPlant>(find.byType(PottedPlant)).box.width,
        closeTo(172, 0.5),
      );
      // The boxes take the focus at 500, and nothing blinks.
      await pumpFor(tester, 900);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('with the keyboard', () {
    for (final size in const [Size(390, 844), Size(360, 640)]) {
      testWidgets('the email and the last line stay at ${size.width.toInt()}', (
        tester,
      ) async {
        await _toCode(tester, size: size);
        tester.view.viewInsets = const FakeViewPadding(bottom: 336);
        await pumpFor(tester, 600);
        expect(find.text(ar.codeTextCreate), findsNothing);
        final sight = size.height - 336;
        expect(
          rectOf(tester, 'bottom_line').bottom,
          lessThanOrEqualTo(sight + 0.5),
        );
        expect(find.text(ar.codeChangeEmail), findsOneWidget);
        expect(
          rectOf(tester, 'code_box_0').bottom,
          lessThanOrEqualTo(sight + 0.5),
        );
        expect(rectOf(tester, 'email_line').top, greaterThanOrEqualTo(0));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the code of a forgotten password', () {
    Future<SignInHost> open(
      WidgetTester tester, {
      TargetPlatform platform = mobile,
      bool still = true,
    }) async {
      final page = await pumpSignIn(
        tester,
        platform: platform,
        still: still,
        signedInBefore: true,
      );
      if (!still) await pumpFor(tester, 2000);
      await toRecoveryCode(tester);
      await pumpFor(tester, 1200);
      return page;
    }

    testWidgets('says nothing about the account, and counts its own wait', (
      tester,
    ) async {
      final page = await open(tester);
      final ar = NamaaStringsAr();
      expect(find.text(ar.codeTextForgot), findsOneWidget);
      expect(find.text('nour@mail.com'), findsOneWidget);
      expect(find.text(ar.codeResendIn), findsOneWidget);
      await tester.pump(const Duration(seconds: 61));
      await tester.tap(find.widgetWithText(NamaaLink, ar.codeResend));
      await tester.pump();
      expect(page.account.sent, [
        (CodeKind.recover, 'nour@mail.com'),
        (CodeKind.recover, 'nour@mail.com'),
      ]);
    });

    testWidgets('goes back to the email by Change, Esc and Back', (
      tester,
    ) async {
      final ar = NamaaStringsAr();
      await open(tester, platform: desktop);
      Future<void> settle() async {
        await tester.pump();
        await tester.pump();
        expect(find.text(ar.forgotText), findsOneWidget);
        await pressMain(tester);
        expect(find.text(ar.codeTextForgot), findsOneWidget);
      }

      await tester.tap(find.widgetWithText(NamaaLink, ar.codeChangeEmail));
      await settle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle();
      await tester.binding.handlePopRoute();
      await settle();
    });

    testWidgets('gathers into a drop that waters the new password', (
      tester,
    ) async {
      final page = await open(tester, still: false);
      await typeCode(tester);
      expect(page.account.recovered, [('nour@mail.com', '123456')]);
      expect(motionOf(tester).dropFrom, isNull);
      await pumpFor(tester, 600);
      expect(motionOf(tester).dropFrom, isNotNull);
      expect(find.text(NamaaStringsAr().newPasswordText), findsOneWidget);
    });

    testWidgets('a wrong one is told, as everywhere', (tester) async {
      final page = await open(tester);
      page.account.codeAnswer = SignInProblem.wrongCode;
      await typeCode(tester);
      expect(find.text(NamaaStringsAr().codeWrong), findsOneWidget);
    });
  });

  group('a right code', () {
    testWidgets('gathers into a drop, which flies into the pot', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      final page = await _toCode(tester, still: false);
      await pumpFor(tester, 2000);
      final row = rectOf(tester, 'code_box_0').center.dy;
      haptics.clear();
      await _type(tester, '123456');
      expect(haptics, contains('successNotification'));
      expect(_focused(tester), isFalse);
      expect(find.text(ar.codeChecking), findsNothing);
      await pumpFor(tester, 500);
      final drop = rectOf(tester, 'code_box_2');
      expect(drop.width, closeTo(14, 1));
      expect(drop.height, closeTo(18, 1));
      expect(drop.center.dy, closeTo(row, 1));
      expect(motionOf(tester).dropFrom, isNull);
      await pumpFor(tester, 100);
      expect(byName('code_box_2'), findsNothing);
      expect(motionOf(tester).dropFrom!.dx, closeTo(195, 1));
      expect(motionOf(tester).dropFrom!.dy, closeTo(row, 1));
      haptics.clear();
      await pumpFor(tester, 700);
      expect(haptics, isEmpty);
      await pumpFor(tester, 100);
      expect(haptics, ['lightImpact']);
      expect(motionOf(tester).squash.height, lessThan(1));
      expect(page.ins, 0);
      await pumpFor(tester, 500);
      expect(motionOf(tester).squash, const Size(1, 1));
      expect(page.ins, 1);
    });

    testWidgets('opens at once with less motion', (tester) async {
      final haptics = recordHaptics(tester);
      final page = await _toCode(tester);
      haptics.clear();
      await _type(tester, '123456');
      expect(haptics.last, 'successNotification');
      expect(page.ins, 1);
    });
  });
}
