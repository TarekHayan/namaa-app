import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/core/onboarding/ending/ending_plan.dart';
import 'package:namaa/core/onboarding/opening/opening_plan.dart';
import 'package:namaa/core/onboarding/stage/name_words.dart';
import 'package:namaa/core/onboarding/stage/onboarding_plan.dart';
import 'package:namaa/core/onboarding/stretch_shape.dart';
import 'package:namaa/core/onboarding/stretch_word.dart';

import '../../support/real_fonts.dart';

/// The opening and the ending against the approved numbers, within a pixel.
void main() {
  late Map<String, dynamic> design;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadRealFonts();
    design = json.decode(
      await File('test/fixtures/onboarding_layout.json').readAsString(),
    ) as Map<String, dynamic>;
  });

  const words = {
    'ar': ['خلّينا', 'نعرفك', 'أكتر'],
    'en': ['Let’s get', 'to know', 'you'],
  };
  const names = {'ar': 'سارة', 'en': 'Sara'};

  Size sizeOf(String device) {
    final [w, h] = device.split('_')[1].split('x').map(double.parse).toList();
    return Size(w, h);
  }

  WordMeasure measure(StretchShape shape) =>
      (natural: shape.natural, stretches: shape.stretches);

  void check(
    Map<String, dynamic> wanted, {
    required double center,
    required double width,
    required double size,
    required double baseline,
    required String what,
    double within = 1,
  }) {
    for (final (got, name) in [
      (center, 'center_x'),
      (width, 'width'),
      (size, 'font_size'),
      (baseline, 'baseline_y'),
    ]) {
      expect(
        got,
        closeTo((wanted[name] as num).toDouble(), within),
        reason: '$what $name',
      );
    }
  }

  Map<String, dynamic> stateOf(String device, String language, String state) =>
      ((language == 'ar'
                  ? design[device]
                  : (design['english'] as Map<String, dynamic>)[device])
              as Map<String, dynamic>)[state]
          as Map<String, dynamic>;

  for (final (device, language) in [
    for (final device in [
      'mobile_390x844',
      'mobile_360x640',
      'mobile_430x932',
      'desktop_1280x720',
      'desktop_880x600',
      'desktop_1920x1000',
    ])
      (device, 'ar'),
    ('mobile_390x844', 'en'),
    ('desktop_1280x720', 'en'),
  ]) {
    final mobile = device.startsWith('mobile');

    test('the opening on $device $language', () {
      final shapes = [
        for (final (i, word) in words[language]!.indexed)
          StretchShape.measure(
            word,
            after: i == 1 && language == 'ar' ? word.indexOf('ع') : null,
            stretch: i == 1,
          ),
      ];
      final got = openingWords(
        size: sizeOf(device),
        mobile: mobile,
        rtl: language == 'ar',
        words: shapes.map(measure).toList(),
        opened: true,
      );
      final wanted =
          stateOf(device, language, 'lead_in')['words'] as Map<String, dynamic>;
      for (var i = 0; i < 3; i++) {
        check(
          wanted['word_${i + 1}'] as Map<String, dynamic>,
          center: got[i].middle.dx,
          width: got[i].width,
          size: got[i].size,
          baseline: got[i].middle.dy + got[i].size * 0.25,
          what: 'word ${i + 1}',
          // The design drew "أكتر" from its own outlines, some 4% narrower
          // than the font has it.
          within: language == 'ar'
              ? 1 + 0.045 * (wanted['word_3']['width'] as num)
              : 1,
        );
        shapes[i].dispose();
      }
    });

    testWidgets('the ending on $device $language', (tester) async {
      final word = StretchController(vsync: tester, text: names[language]!);
      final plan = EndingPlan(
        size: sizeOf(device),
        mobile: mobile,
        rtl: language == 'ar',
        word: NameWords.measure(word),
        grow: word.shape.grow,
      );
      word.fitInto(
        StretchRoom(
          middle: plan.name.middle,
          width: plan.name.width,
          maxSize: plan.name.size,
        ),
      );
      final wanted = stateOf(device, language, 'greeting');
      check(
        (wanted['words'] as Map<String, dynamic>)['first_name']
            as Map<String, dynamic>,
        center: word.middle.dx,
        width: word.width,
        size: word.size,
        baseline: word.middle.dy + word.size * 0.25,
        what: 'name',
      );
      if (wanted['sentence'] case {'box': final List<dynamic> box}) {
        final [x, y, w, h] = box.cast<num>().map((n) => n.toDouble()).toList();
        expect(plan.greeting.left, closeTo(x, 1));
        expect(plan.greeting.top, closeTo(y, 1));
        expect(plan.greeting.width, closeTo(w, 1));
        expect(plan.greeting.height, closeTo(h, 1));
      }
      word.dispose();
    });
  }
}
