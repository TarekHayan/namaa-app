import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/core/onboarding/stage/word_marks.dart';
import 'package:namaa/core/onboarding/stretch_word.dart';
import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/foundation/account/account_state.dart';

import '../../support/namaa_host.dart' show recordHaptics;
import '../../support/real_fonts.dart';
import 'onboarding_host.dart';

const _words = {
  'ar': (
    question: 'اسمك إيه؟',
    first: 'سارة',
    family: 'محمود',
    button: 'نكمّل',
    letters: 'الاسم حروف بس',
    long: 'أطول اسم 20 حرف',
    firstMissing: 'الاسم الأول ناقص',
    familyMissing: 'اسم العيلة ناقص',
    out: 'تسجيل الخروج',
    gender: 'نكلّمك إزاي؟',
    firstLabel: 'الاسم الأول',
    ghost: 'اسمك',
  ),
  'en': (
    question: 'What’s your name?',
    first: 'Sara',
    family: 'Hassan',
    button: 'Let’s keep going',
    letters: 'Letters only in a name',
    long: '20 letters at most',
    firstMissing: 'Write your first name',
    familyMissing: 'Write your family name',
    out: 'Sign out',
    gender: 'How should we talk to you?',
    firstLabel: 'First name',
    ghost: 'First',
  ),
};

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadRealFonts();
  });

  Finder button() => find.byKey(const Key('main_button'));

  for (final platform in [mobile, desktop]) {
    for (final language in ['ar', 'en']) {
      final words = _words[language]!;
      group('${platform.name} $language', () {
        testWidgets('the names are written and kept', (tester) async {
          final host = await pumpOnboarding(
            tester,
            platform: platform,
            language: language,
          );
          expect(find.text(words.question), findsOneWidget);
          expect(host.word(0).text, words.ghost);
          // A computer waits in the first name, a phone opens no keyboard.
          expect(host.focused('first'), platform == desktop);

          await host.write('first', words.first.toLowerCase());
          await host.write('family', words.family);
          await host.rest();
          expect(host.text('first').text, words.first);
          expect(host.word(0).text, words.first);
          expect(host.word(1).text, words.family);
          final kept = await host.kept();
          expect(kept!.firstName, words.first);
          expect(kept.familyName, words.family);
          await host.close();
        });

        testWidgets('refuses a digit and a 21st letter', (tester) async {
          final haptics = recordHaptics(tester);
          final host = await pumpOnboarding(
            tester,
            platform: platform,
            language: language,
          );
          await tester.tap(find.byKey(const Key('field_first')));
          await tester.pump();
          await host.write('first', '${words.first}7');
          await tester.pump(const Duration(milliseconds: 100));
          expect(host.text('first').text, words.first);
          expect(find.text(words.letters), findsOneWidget);
          expect(find.byType(FlyingLetter), findsOneWidget);
          await host.rest();
          expect(find.byType(FlyingLetter), findsNothing);
          expect(haptics.isNotEmpty, platform == mobile);

          final long = words.first[0] * 21;
          await host.write('first', long);
          expect(host.text('first').text.characters.length, 20);
          expect(find.text(words.long), findsOneWidget);
          // Leaving the field takes the notice away.
          await tester.tap(find.byKey(const Key('field_family')));
          await host.rest();
          expect(find.text(words.long), findsNothing);
          await host.close();
        });

        testWidgets('says what is missing and leads to it', (tester) async {
          final host = await pumpOnboarding(
            tester,
            platform: platform,
            language: language,
          );
          await tester.tap(button());
          await host.rest();
          expect(find.text(words.firstMissing), findsOneWidget);
          expect(find.text(words.familyMissing), findsOneWidget);
          expect(host.focused('first'), isTrue);
          expect(
            tester
                .widgetList<StretchWord>(find.byType(StretchWord))
                .map((word) => word.ink)
                .take(2),
            [StretchInk.missing, StretchInk.missing],
          );
          await host.write('first', words.first);
          expect(find.text(words.firstMissing), findsNothing);
          await tester.tap(button());
          await host.rest();
          expect(host.focused('family'), isTrue);
          await host.close();
        });

        testWidgets('goes on to the small name, and comes back', (
          tester,
        ) async {
          final host = await pumpOnboarding(
            tester,
            platform: platform,
            language: language,
          );
          await host.write('first', words.first);
          await host.write('family', words.family);
          await host.rest();
          final big = host.word(0).size;
          await tester.tap(button());
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          // On its way, on the spring.
          expect(
            host.word(0).size,
            inExclusiveRange(platform == mobile ? 38 : 56, big),
          );
          await host.rest();
          expect(find.text(words.gender), findsOneWidget);
          expect(host.word(0).size, platform == mobile ? 38 : 56);
          expect((await host.kept())!.step, OnboardingStep.gender);

          await tester.tap(find.byKey(const Key('back_button')));
          await host.rest();
          expect(host.word(0).size, closeTo(big, 0.5));
          expect(host.text('first').text, words.first);
          expect((await host.kept())!.step, OnboardingStep.names);
          await host.close();
        });

        testWidgets('the question of signing out opens', (tester) async {
          final host = await pumpOnboarding(
            tester,
            platform: platform,
            language: language,
          );
          await host.write('first', words.first);
          await tester.tap(find.text(words.out));
          await host.rest();
          expect(find.byKey(const Key('sign_out_yes')), findsOneWidget);
          await tester.tap(find.byKey(const Key('sign_out_stay')));
          await host.rest();
          expect(host.who.outs, 0);
          expect((await host.kept())!.firstName, words.first);
          await host.close();
        });

        testWidgets('200% text fits or scrolls', (tester) async {
          final host = await pumpOnboarding(
            tester,
            platform: platform,
            language: language,
            textScale: 2,
            size: platform == mobile
                ? const Size(360, 640)
                : const Size(880, 600),
          );
          expect(tester.takeException(), isNull);
          if (platform == desktop) {
            final foot = tester.getRect(find.byKey(const Key('bottom_line')));
            expect(foot.center.dx, closeTo(880 / 2, 1));
            expect(foot.width, lessThan(600));
          }
          await tester.ensureVisible(button());
          await tester.pump();
          await tester.tap(button());
          await host.rest();
          expect(tester.takeException(), isNull);
          final label = tester.getRect(find.text(words.firstMissing));
          final line = tester.getRect(find.byKey(const Key('field_first')));
          expect(label.bottom, lessThanOrEqualTo(line.top + 1));
          await host.close();
        });
      });
    }
  }

  testWidgets('Google’s names are there to be changed', (tester) async {
    final host = await pumpOnboarding(tester, googleName: 'sara hassan');
    expect(host.text('first').text, 'Sara');
    expect(host.text('family').text, 'Hassan');
    expect(host.word(0).text, 'Sara');
    await host.write('first', 'Sarah');
    expect((await host.kept())!.firstName, 'Sarah');
    await host.close();
  });

  testWidgets('what was kept comes back, on its step', (tester) async {
    final host = await pumpOnboarding(
      tester,
      draft: const OnboardingDraft(
        step: OnboardingStep.gender,
        firstName: 'سارة',
        familyName: 'محمود',
      ),
      googleName: 'Nour Ali',
    );
    expect(find.text('نكلّمك إزاي؟'), findsOneWidget);
    expect(host.word(0).text, 'سارة');
    expect(host.word(0).size, 38);
    await host.close();
  });

  testWidgets('another language keeps what was written', (tester) async {
    final host = await pumpOnboarding(tester, platform: desktop);
    await host.write('first', 'سارة');
    await tester.tap(find.byKey(const Key('language_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(host.who.languages, ['en']);
    expect(find.text('What’s your name?'), findsOneWidget);
    expect(host.text('first').text, 'سارة');
    // At once, with no spring: it already sits where English has it.
    expect(host.word(1).text, 'Family');
    final at = host.word(0).middle;
    await host.rest();
    expect(host.word(0).middle, at);
    await host.close();
  });

  testWidgets('a press of the mouse on a name keeps the focus in the names', (
    tester,
  ) async {
    final host = await pumpOnboarding(tester, platform: desktop);
    expect(host.focused('first'), true);
    // The space that leaving a field would take away.
    await host.write('first', 'Om ');
    Future<TestGesture> down(Finder at) => tester.startGesture(
      tester.getCenter(at),
      kind: PointerDeviceKind.mouse,
    );
    var press = await down(find.byKey(const Key('field_first')));
    await tester.pump();
    expect(host.focused('first'), true);
    expect(host.text('first').text, 'Om ');
    await press.up();
    await host.rest();

    press = await down(find.byKey(const Key('field_family')));
    await press.up();
    await host.rest();
    expect(host.focused('family'), true);

    press = await down(find.byKey(const Key('question')));
    await press.up();
    await host.rest();
    expect(host.focused('first'), false);
    expect(host.focused('family'), false);
    await host.close();
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('the question of signing out keeps its words as it goes', (
    tester,
  ) async {
    final host = await pumpOnboarding(
      tester,
      platform: desktop,
      saved: const AboutUser(gender: Gender.female),
    );
    await tester.tap(find.text('تسجيل الخروج'));
    await host.rest();
    const hers = 'حاجتك محفوظة على حسابك، وهتلاقيها لما ترجعي.';
    expect(find.text(hers), findsOneWidget);
    // The account closes, and the voice is neutral again.
    host.who.now(const SignedOut(usedBefore: true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text(hers), findsOneWidget);
    await host.rest();
    await host.close();
  });

  testWidgets('a paste keeps the letters', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => switch (call.method) {
        'Clipboard.getData' => {'text': 'سارة 7'},
        'Clipboard.hasStrings' => {'value': true},
        _ => null,
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final host = await pumpOnboarding(tester, platform: desktop);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
    await tester.pump();
    expect(host.text('first').text, 'سارة');
    expect(find.text('الاسم حروف بس'), findsOneWidget);
    await host.rest();
    await host.close();
  });

  testWidgets('a long press on a phone offers to paste, and selects nothing', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => switch (call.method) {
        'Clipboard.getData' => {'text': 'محمود'},
        'Clipboard.hasStrings' => {'value': true},
        _ => null,
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final host = await pumpOnboarding(tester);
    await tester.longPress(find.byKey(const Key('field_family')));
    await host.rest();
    await tester.tap(find.text('لصق'));
    await host.rest();
    expect(host.text('family').text, 'محمود');
    expect(host.text('family').selection.isCollapsed, isTrue);
    expect(find.text('لصق'), findsNothing);
    await host.close();
  });

  testWidgets('a word that the keyboard composes stays whole', (tester) async {
    final host = await pumpOnboarding(tester);
    await tester.showKeyboard(find.byKey(const Key('field_first')));
    Future<void> compose(String text) async {
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
          composing: TextRange(start: 0, end: text.length),
        ),
      );
      await tester.pump();
    }

    await compose('o');
    // The capital letter keeps the composing range.
    expect(host.text('first').text, 'O');
    expect(
      host.text('first').value.composing,
      const TextRange(start: 0, end: 1),
    );
    await compose('Om');
    expect(host.word(0).text, 'Om');
    expect(
      host.text('first').value.composing,
      const TextRange(start: 0, end: 2),
    );
    await compose('Om1');
    expect(host.text('first').text, 'Om');
    expect(host.text('first').value.composing.isValid, isFalse);
    await host.rest();
    await host.close();
  });

  testWidgets('the caret stays at the end', (tester) async {
    final host = await pumpOnboarding(tester, platform: desktop);
    await host.write('first', 'Omar');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pump();
    expect(
      host.text('first').selection,
      const TextSelection.collapsed(offset: 4),
    );
    await host.close();
  });

  testWidgets('the keys of the computer', (tester) async {
    final host = await pumpOnboarding(tester, platform: desktop);
    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await host.rest();
    }

    await host.write('first', 'Sara');
    await press(LogicalKeyboardKey.enter);
    expect(host.focused('family'), isTrue);
    await press(LogicalKeyboardKey.arrowUp);
    expect(host.focused('first'), isTrue);
    await press(LogicalKeyboardKey.arrowDown);
    expect(host.focused('family'), isTrue);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await press(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(host.focused('first'), isTrue);
    await press(LogicalKeyboardKey.tab);
    expect(host.focused('family'), isTrue);
    await host.write('family', 'Ali');
    await press(LogicalKeyboardKey.enter);
    expect(find.text('نكلّمك إزاي؟'), findsOneWidget);
    await press(LogicalKeyboardKey.escape);
    expect((await host.kept())!.step, OnboardingStep.names);
    // Back on the names, the first empty one or the family name has it.
    expect(host.focused('family'), isTrue);
    await host.close();
  });

  testWidgets('back on Android goes a step back, and leaves at the first', (
    tester,
  ) async {
    final host = await pumpOnboarding(
      tester,
      draft: const OnboardingDraft(
        step: OnboardingStep.gender,
        firstName: 'Sara',
        familyName: 'Ali',
      ),
    );
    PopScope scope() =>
        tester.widget(find.byWidgetPredicate((widget) => widget is PopScope));
    expect(scope().canPop, isFalse);
    await tester.binding.handlePopRoute();
    await host.rest();
    expect((await host.kept())!.step, OnboardingStep.names);
    expect(scope().canPop, isTrue);
    await host.close();
  });

  testWidgets('with the keyboard of the phone open', (tester) async {
    final host = await pumpOnboarding(
      tester,
      keyboard: const EdgeInsets.only(bottom: 300),
    );
    expect(find.text('اسمك إيه؟'), findsNothing);
    expect(find.text('تسجيل الخروج'), findsNothing);
    expect(
      tester.getRect(find.byKey(const Key('field_first'))),
      const Rect.fromLTWH(24, 86, 342, 148),
    );
    expect(tester.getRect(button()), const Rect.fromLTWH(24, 432, 342, 56));
    await host.close();
  });

  testWidgets('the keyboard that comes up is the one that writes', (
    tester,
  ) async {
    for (final (draft, field, text) in [
      (null, 'first', 'نور'),
      (null, 'family', 'حسن'),
      (const OnboardingDraft(step: OnboardingStep.birthDate), 'day', '12'),
    ]) {
      final host = await pumpOnboarding(tester, draft: draft);
      await tester.tap(find.byKey(Key('field_$field')));
      await tester.pump();
      for (final height in [300.0, 0.0, 300.0]) {
        tester.view.viewInsets = FakeViewPadding(bottom: height);
        await tester.pump();
        expect(tester.testTextInput.isVisible, isTrue, reason: field);
      }
      tester.testTextInput.enterText(text);
      await tester.pump();
      expect(host.text(field).text, endsWith(text));
      await host.close();
    }
  });

  testWidgets('the parts are where the design has them', (tester) async {
    for (final (platform, size, at) in [
      (
        mobile,
        const Size(390, 844),
        const {'main_button': Rect.fromLTWH(24, 728, 342, 56)},
      ),
      (
        desktop,
        const Size(1280, 720),
        const {
          'main_button': Rect.fromLTWH(56, 620, 240, 60),
          'enter_hint': Rect.fromLTWH(312, 637, 48, 26),
        },
      ),
    ]) {
      final host = await pumpOnboarding(tester, platform: platform, size: size);
      for (final MapEntry(key: name, value: wanted) in at.entries) {
        final got = tester.getRect(find.byKey(Key(name)));
        expect(got.left, closeTo(wanted.left, 2), reason: '$name $got');
        expect(got.top, closeTo(wanted.top, 1), reason: '$name $got');
        expect(got.width, closeTo(wanted.width, 3), reason: '$name $got');
        expect(got.height, closeTo(wanted.height, 1), reason: '$name $got');
      }
      final language = tester.getRect(find.byKey(const Key('language_button')));
      if (platform == mobile) {
        expect(language.topLeft, const Offset(24, 12));
      }
      await host.close();
    }
  });

  testWidgets('a screen reader hears the fields and what is said', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final host = await pumpOnboarding(tester);
    SemanticsNode node(String label) =>
        tester.getSemantics(find.bySemanticsLabel(label));
    var data = node('الاسم الأول').getSemanticsData();
    expect(data.flagsCollection.isTextField, isTrue);
    expect(data.flagsCollection.isRequired.toBoolOrNull(), isTrue);
    // The faint word is not read.
    expect(find.bySemanticsLabel('اسمك'), findsNothing);
    await tester.tap(button());
    await host.rest();
    data = node('الاسم الأول').getSemanticsData();
    expect(data.hint, 'الاسم الأول ناقص');
    expect(
      node('الاسم الأول ناقص').getSemanticsData().flagsCollection.isLiveRegion,
      isTrue,
    );
    await host.close();
    semantics.dispose();
  });

  testWidgets('a step that left is not read', (tester) async {
    final semantics = tester.ensureSemantics();
    final host = await pumpOnboarding(tester);
    expect(find.semantics.byLabel('اسمك إيه؟'), findsOne);
    await host.write('first', 'سارة');
    await host.write('family', 'محمود');
    await tester.tap(button());
    await host.rest();
    expect(find.semantics.byLabel('اسمك إيه؟'), findsNothing);
    expect(find.semantics.byLabel('الاسم الأول'), findsNothing);
    expect(find.semantics.byLabel('سارة'), findsOne);
    expect(find.semantics.byLabel('نكلّمك إزاي؟'), findsOne);
    await host.close();
    semantics.dispose();
  });

  testWidgets('with motion reduced all is at once', (tester) async {
    final host = await pumpOnboarding(
      tester,
      platform: desktop,
      still: true,
      rest: false,
    );
    await tester.pump();
    await tester.pump();
    expect(host.focused('first'), isTrue);
    final full = host.word(0).width;
    await tester.pump(const Duration(seconds: 1));
    expect(host.word(0).width, full);
    expect(tester.binding.hasScheduledFrame, isFalse);

    await host.write('first', 'سارة7');
    expect(find.byType(FlyingLetter), findsNothing);
    await host.write('family', 'محمود');
    await tester.tap(button());
    await tester.pump();
    await tester.pump();
    expect(host.word(0).size, 56);
    await host.close();
  });

  testWidgets('the two names share the line and never pass it', (tester) async {
    final host = await pumpOnboarding(tester, platform: desktop);
    final first = host.word(0), family = host.word(1);
    double both() => first.width + first.size * 0.34 + family.width;
    for (final (field, name) in [
      ('first', 'سارة'),
      ('family', 'محمود'),
      ('first', 'عبد الرحمن عبد الله'),
    ]) {
      await host.write(field, name);
      expect(both(), lessThanOrEqualTo(1168 + 1), reason: name);
      await host.rest();
      expect(both(), closeTo(1168, 1), reason: name);
    }
    await host.write('first', 'سارة');
    await host.rest();
    // The design's numbers.
    expect(first.width, closeTo(449.7, 1));
    expect(family.width, closeTo(655, 1));
    await host.close();
  });

  testWidgets('the words open from their own width to the line', (
    tester,
  ) async {
    final host = await pumpOnboarding(tester, rest: false);
    await tester.pump();
    final word = host.word(0);
    final closed = word.width;
    expect(closed, closeTo(word.shape.natural * word.size, 0.5));
    await host.rest();
    expect(word.width, closeTo(322, 0.5));
    await host.close();
  });

  testWidgets('a draft that fails to be kept as the page goes is reported', (
    tester,
  ) async {
    final host = await pumpOnboarding(tester);
    await host.db.customStatement(
      'CREATE TRIGGER fail BEFORE INSERT ON onboarding_drafts '
      "BEGIN SELECT RAISE(ABORT, 'test'); END",
    );
    // The file is busy until the page has gone.
    final busy = Completer<void>();
    final other = host.db.transaction(() => busy.future);
    await host.write('first', 'سارة');
    await tester.pumpWidget(const SizedBox());
    expect(host.who.heard.errors, isEmpty);
    busy.complete();
    await other;
    await host.close();
    expect(host.who.heard.errors, hasLength(1));
  });
}
