import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/core/onboarding/birth/birth_plan.dart';
import 'package:namaa/core/onboarding/gender/gender_plan.dart';
import 'package:namaa/core/onboarding/logic/birth_date_rule.dart';
import 'package:namaa/core/onboarding/stage/onboarding_plan.dart';
import 'package:namaa/core/onboarding/stretch_shape.dart';
import 'package:namaa/foundation/account/about_user.dart';

import '../../support/real_fonts.dart';

/// Against the approved numbers, within a pixel.
void main() {
  late Map<String, dynamic> design;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadRealFonts();
    design = json.decode(
      await File('test/fixtures/onboarding_layout.json').readAsString(),
    ) as Map<String, dynamic>;
  });

  Rect box(Map<String, dynamic> state, String name) {
    final [x, y, w, h] = (state[name]['box'] as List)
        .cast<num>()
        .map((n) => n.toDouble())
        .toList();
    return Rect.fromLTWH(x, y, w, h);
  }

  void near(Rect got, Rect wanted, String what) {
    for (final (a, b) in [
      (got.left, wanted.left),
      (got.top, wanted.top),
      (got.width, wanted.width),
      (got.height, wanted.height),
    ]) {
      expect(a, closeTo(b, 1), reason: '$what: $got, not $wanted');
    }
  }

  WordMeasure measure(String text) {
    final shape = StretchShape.measure(text);
    final result = (natural: shape.natural, stretches: shape.stretches);
    shape.dispose();
    return result;
  }

  /// Where the word of [place] ends up, as the controllers put it.
  ({double center, double width, double size}) settled(
    OnboardingPlan plan,
    WordPlace place,
    WordMeasure word,
    double start,
  ) {
    final fit = fitWord(
      natural: word.natural,
      stretches: word.stretches,
      room: place.width,
      maxSize: place.size,
    );
    final width = word.stretches ? fit.width : word.natural * fit.size;
    return (
      center: start + (plan.rtl ? -width / 2 : width / 2),
      width: width,
      size: fit.size,
    );
  }

  void checkWord(
    Map<String, dynamic> wanted,
    ({double center, double width, double size}) got,
    double baseline,
    String what,
  ) {
    expect(
      got.center,
      closeTo((wanted['center_x'] as num).toDouble(), 1),
      reason: '$what center',
    );
    expect(
      got.width,
      closeTo((wanted['width'] as num).toDouble(), 1),
      reason: '$what width',
    );
    expect(
      got.size,
      closeTo((wanted['font_size'] as num).toDouble(), 1),
      reason: '$what size',
    );
    expect(
      baseline,
      closeTo((wanted['baseline_y'] as num).toDouble(), 1),
      reason: '$what baseline',
    );
  }

  const ghosts = {'ar': ('اسمك', 'عيلتك'), 'en': ('First', 'Family')};
  const names = {'ar': ('سارة', 'محمود'), 'en': ('Sara', 'Hassan')};

  void checkState(String device, String state, {String language = 'ar'}) {
    final parts = device.split('_');
    final size = Size(
      double.parse(parts[1].split('x')[0]),
      double.parse(parts[1].split('x')[1]),
    );
    final mobile = parts[0] == 'mobile';
    final rtl = language == 'ar';
    final keyboard = state.endsWith('keyboard_300') ? 300.0 : 0.0;
    // The design drew its keyboard state with a family name that it does not
    // say, a short one: the word is as big as its line allows.
    final texts = keyboard > 0
        ? ('سارة', 'عمر')
        : state == 'name_empty'
        ? ghosts[language]!
        : names[language]!;
    final words = (measure(texts.$1), measure(texts.$2));
    final plan = mobile
        ? OnboardingPlan.mobile(
            size: size,
            safe: EdgeInsets.zero,
            keyboard: keyboard,
            rtl: rtl,
            large: false,
            words: words,
          )
        : OnboardingPlan.desktop(
            size: size,
            rtl: rtl,
            large: false,
            words: words,
          );
    final wanted =
        (language == 'ar' ? design[device] : design['english'][device])[state]
            as Map<String, dynamic>;
    final what = '$device $state $language';

    // The second word of a line of the computer hangs from the first one.
    final first = settled(plan, plan.first, words.$1, plan.first.start);
    final secondStart = mobile
        ? plan.family.start
        : plan.first.start + (rtl ? -1 : 1) * (first.width + first.size * 0.34);
    final second = settled(plan, plan.family, words.$2, secondStart);
    final drawn = wanted['words'] as Map<String, dynamic>;
    checkWord(drawn['first_name'], first, plan.first.baseline, what);
    checkWord(drawn['family_name'], second, plan.family.baseline, what);
    if (language != 'ar') return;

    near(plan.firstLine, box(wanted, 'first_line'), '$what first line');
    near(plan.familyLine, box(wanted, 'family_line'), '$what family line');
    for (final (label, name) in [
      (plan.firstLabel, 'first_label'),
      (plan.familyLabel, 'family_label'),
    ]) {
      final at = box(wanted, name);
      // The words begin at the right of the row.
      expect(label.right, closeTo(at.right, 1), reason: '$what $name');
      expect(label.top, closeTo(at.top, 1), reason: '$what $name');
      expect(label.height, closeTo(at.height, 1), reason: '$what $name');
    }
    near(plan.button, box(wanted, 'main_button'), '$what button');
    if (keyboard > 0) return;
    near(plan.question, box(wanted, 'question'), '$what question');
    final foot = box(wanted, 'sign_out_line');
    expect(plan.foot.top, closeTo(foot.top, 1), reason: '$what foot');
    expect(plan.foot.height, closeTo(foot.height, 1), reason: '$what foot');
    if (!mobile) {
      final hint = box(wanted, 'enter_hint');
      expect(hint.left, closeTo(plan.button.right + 16, 1));
      expect(hint.center.dy, closeTo(plan.button.center.dy, 1));
    }
  }

  for (final device in ['mobile_390x844', 'mobile_360x640', 'mobile_430x932']) {
    test('the names on $device', () {
      checkState(device, 'name_empty');
      checkState(device, 'name_filled');
      checkState(device, 'name_keyboard_300');
    });
  }

  for (final device in [
    'desktop_1280x720',
    'desktop_880x600',
    'desktop_1920x1000',
  ]) {
    test('the names on $device', () {
      checkState(device, 'name_empty');
      checkState(device, 'name_filled');
    });
  }

  void checkDate(String device, String state, {String language = 'ar'}) {
    final parts = device.split('_');
    final size = Size(
      double.parse(parts[1].split('x')[0]),
      double.parse(parts[1].split('x')[1]),
    );
    final mobile = parts[0] == 'mobile';
    final rtl = language == 'ar';
    final words = (measure(names[language]!.$1), measure(names[language]!.$2));
    final page = mobile
        ? OnboardingPlan.mobile(
            size: size,
            safe: EdgeInsets.zero,
            keyboard: state.endsWith('keyboard_300') ? 300 : 0,
            rtl: rtl,
            large: false,
            words: words,
          )
        : OnboardingPlan.desktop(
            size: size,
            rtl: rtl,
            large: false,
            words: words,
          );
    final plan = BirthPlan(
      page,
      heights: (
        question: 34,
        label: mobile ? 22 : 24,
        helper: 44,
        button: mobile ? 56 : 60,
      ),
    );
    final wanted = design[device][state] as Map<String, dynamic>;
    final what = '$device $state $language';
    for (final part in DateBox.values) {
      // The design is drawn from right to left.
      final at = box(wanted, part.name);
      near(plan.boxes[part]!, at, '$what ${part.name}');
      final label = box(wanted, '${part.name}_label');
      expect(plan.labels[part]!.top, closeTo(label.top, 1), reason: what);
      expect(plan.labels[part]!.height, closeTo(label.height, 1), reason: what);
      expect(
        mobile ? plan.labels[part]!.center.dx : plan.labels[part]!.right,
        closeTo(mobile ? label.center.dx : label.right, 1),
        reason: '$what ${part.name} label',
      );
      expect(
        plan.digit,
        closeTo((wanted[part.name]['text'] as List).first as num, 0.1),
        reason: what,
      );
    }
    near(plan.helper, box(wanted, 'helper'), '$what helper');
    near(plan.button, box(wanted, 'main_button'), '$what button');
    expect(
      plan.questionTop,
      closeTo(box(wanted, 'question').top, 1),
      reason: '$what question',
    );
  }

  test('the birth date on the phones, also with the keyboard', () {
    for (final device in [
      'mobile_390x844',
      'mobile_360x640',
      'mobile_430x932',
    ]) {
      checkDate(device, 'birthday_filled');
      checkDate(device, 'birthday_keyboard_300');
    }
  });

  test('the birth date on the computers', () {
    for (final device in [
      'desktop_1280x720',
      'desktop_880x600',
      'desktop_1920x1000',
    ]) {
      checkDate(device, 'birthday_filled');
    }
  });

  test('the English words', () {
    for (final device in ['mobile_390x844', 'desktop_1280x720']) {
      checkState(device, 'name_empty', language: 'en');
      checkState(device, 'name_filled', language: 'en');
    }
  });

  test('the first name in its small place, and what is around it', () {
    for (final entry in design.entries) {
      if (!entry.key.contains('_')) continue;
      if (entry.key == '_about') continue;
      final parts = entry.key.split('_');
      final size = Size(
        double.parse(parts[1].split('x')[0]),
        double.parse(parts[1].split('x')[1]),
      );
      final mobile = parts[0] == 'mobile';
      final words = (measure('سارة'), measure('محمود'));
      final plan = mobile
          ? OnboardingPlan.mobile(
              size: size,
              safe: EdgeInsets.zero,
              keyboard: 0,
              rtl: true,
              large: false,
              words: words,
            )
          : OnboardingPlan.desktop(
              size: size,
              rtl: true,
              large: false,
              words: words,
            );
      final wanted = entry.value['gender'] as Map<String, dynamic>;
      final what = entry.key;
      near(plan.back, box(wanted, 'back_button'), '$what back');
      near(plan.namePlace, box(wanted, 'name_place'), '$what name');
      expect(
        plan.nextQuestion,
        closeTo(box(wanted, 'question').top, 1),
        reason: what,
      );
      final small = plan.smallName(words.$1);
      checkWord(
        wanted['words']['first_name'],
        (center: small.middle.dx, width: small.width, size: small.size),
        small.middle.dy + small.size * 0.25,
        '$what small name',
      );
    }
  });

  /// The words of the choice against [state] of the design.
  void checkChoice(String device, {String language = 'ar'}) {
    final parts = device.split('_');
    final size = Size(
      double.parse(parts[1].split('x')[0]),
      double.parse(parts[1].split('x')[1]),
    );
    final mobile = parts[0] == 'mobile';
    final rtl = language == 'ar';
    final names = (measure('سارة'), measure('محمود'));
    final page = mobile
        ? OnboardingPlan.mobile(
            size: size,
            safe: EdgeInsets.zero,
            keyboard: 0,
            rtl: rtl,
            large: false,
            words: names,
          )
        : OnboardingPlan.desktop(
            size: size,
            rtl: rtl,
            large: false,
            words: names,
          );
    final words = rtl
        ? (measure('ذكر'), measure('أنثى'))
        : (measure('Male'), measure('Female'));
    final plan = GenderPlan(page, words: words);
    final all = language == 'ar' ? design[device] : design['english'][device];

    void check(String state, Gender gender, GenderPlace place) {
      final word = gender == Gender.male ? words.$1 : words.$2;
      final fit = fitWord(
        natural: word.natural,
        stretches: word.stretches,
        room: place.room,
        maxSize: place.size,
        grow: place.grow,
      );
      checkWord(
        all[state]['words'][gender.name] as Map<String, dynamic>,
        (
          center: place.middle.dx,
          width: word.stretches ? fit.width : word.natural * fit.size,
          size: fit.size,
        ),
        place.middle.dy + fit.size * 0.25,
        '$device $state ${gender.name} $language',
      );
    }

    for (final gender in Gender.values) {
      check('gender', gender, plan.rest(gender));
    }
    check('gender_came_back', Gender.male, plan.rest(Gender.male));
    check(
      'gender_came_back',
      Gender.female,
      plan.rest(Gender.female, hot: true),
    );
    check('gender_chosen_moment', Gender.female, plan.flood(Gender.female));
    if (language != 'ar') return;
    for (final gender in Gender.values) {
      near(
        plan.area(gender),
        box(all['gender'] as Map<String, dynamic>, '${gender.name}_area'),
        '$device ${gender.name}',
      );
    }
  }

  for (final device in [
    'mobile_390x844',
    'mobile_360x640',
    'mobile_430x932',
    'desktop_1280x720',
    'desktop_880x600',
    'desktop_1920x1000',
  ]) {
    test('the choice on $device', () => checkChoice(device));
  }

  test('the English words of the choice', () {
    for (final device in ['mobile_390x844', 'desktop_1280x720']) {
      checkChoice(device, language: 'en');
    }
  });
}
