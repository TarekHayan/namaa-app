import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_date_field.dart';
import 'package:namaa/app/widgets/namaa_date_text.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_search_field.dart';
import 'package:namaa/app/widgets/namaa_select.dart';
import 'package:namaa/app/widgets/namaa_time_field.dart';

import '../support/namaa_host.dart';

const _options = [
  NamaaOption(value: 1, label: 'شغل'),
  NamaaOption(value: 2, label: 'بيت'),
  NamaaOption(value: 3, label: 'دراسة'),
  NamaaOption(value: 4, label: 'صحة'),
];

/// Keeps a value the way a screen does.
class _Keep<T> extends StatefulWidget {
  const _Keep(this.start, this.builder, {super.key});

  final T start;
  final Widget Function(T value, ValueChanged<T> set) builder;

  @override
  State<_Keep<T>> createState() => _KeepState<T>();
}

class _KeepState<T> extends State<_Keep<T>> {
  late T value = widget.start;

  @override
  Widget build(BuildContext context) =>
      widget.builder(value, (v) => setState(() => value = v));
}

T _kept<T>(WidgetTester tester) =>
    tester.state<_KeepState<T>>(find.byType(_Keep<T>)).value;

void main() {
  final today = DateTime(2026, 12, 23);

  group('reads a typed date', () {
    for (final (text, expected) in [
      ('23/12/2026', DateTime(2026, 12, 23)),
      ('٢٥/١٢', DateTime(2026, 12, 25)),
      ('1-1', DateTime(2027)),
      ('بكرة', DateTime(2026, 12, 24)),
      ('السبت الجاي', DateTime(2026, 12, 26)),
      ('In a month', DateTime(2027, 1, 23)),
      ('31/2/2027', null),
      ('كلام', null),
    ]) {
      test(text, () => expect(namaaParseDate(text, today: today), expected));
    }

    test('without a year it is the nearest past day where past is open', () {
      expect(
        namaaParseDate('25/12', today: today, past: true),
        DateTime(2025, 12, 25),
      );
      expect(namaaParseDate('29/2', today: today), DateTime(2028, 2, 29));
    });

    test('a month later is the same day, or the last of a short month', () {
      expect(namaaAddMonths(DateTime(2027, 1, 31), 1), DateTime(2027, 2, 28));
      expect(namaaNextSaturday(DateTime(2026, 12, 26)), DateTime(2027, 1, 2));
    });
  });

  group('reads a typed time', () {
    for (final (text, hour, minute) in const [
      ('4:52', 16, 52),
      ('452', 16, 52),
      ('4', 16, 0),
      ('4ص', 4, 0),
      ('٩:٠٥', 9, 5),
      ('12', 12, 0),
      ('12 am', 0, 0),
      ('16:52', 16, 52),
    ]) {
      test(
        text,
        () => expect(
          namaaParseTime(text)?.time,
          TimeOfDay(hour: hour, minute: minute),
        ),
      );
    }
    test('refuses what is not a time', () {
      for (final text in ['25', '4:75', '13م', 'كلام', '']) {
        expect(namaaParseTime(text), isNull, reason: text);
      }
    });
  });

  test('tiles always fill their rows', () {
    expect(namaaTileRows(5), [3, 2]);
    expect(namaaTileRows(4), [2, 2]);
    expect(namaaTileRows(7), [3, 2, 2]);
    expect(namaaTileRows(6), [3, 3]);
  });

  group('select', () {
    Widget one() => _Keep<int?>(
      null,
      (value, set) => NamaaSelect<int>(
        label: 'التصنيف',
        placeholder: 'اختار',
        options: _options,
        value: value,
        onChanged: set,
      ),
    );

    testWidgets('mobile opens a panel and closes it after the choice', (
      tester,
    ) async {
      await pumpNamaa(tester, one(), platform: mobile);
      await tester.tap(find.text('اختار'));
      await tester.pumpAndSettle();
      final panel = tester.getRect(find.byType(NamaaGlass));
      expect(panel.left, 8);
      expect(panel.bottom, 844 - 8);
      await tester.tap(find.text('بيت'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(NamaaGlass), findsOneWidget);
      await tester.pumpAndSettle(NamaaTiming.choiceClose);
      expect(find.byType(NamaaGlass), findsNothing);
      expect(_kept<int?>(tester), 2);
    });

    testWidgets('dragging the panel down closes it, less brings it back', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      await pumpNamaa(tester, one(), platform: mobile);
      await tester.tap(find.text('اختار'));
      await tester.pumpAndSettle();
      await tester.timedDrag(
        find.text('التصنيف').last,
        const Offset(0, 60),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(find.byType(NamaaGlass), findsOneWidget);
      expect(haptics, isEmpty);
      await tester.timedDrag(
        find.text('التصنيف').last,
        const Offset(0, 160),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(find.byType(NamaaGlass), findsNothing);
      expect(haptics, ['selectionClick']);
    });

    testWidgets('desktop works by the keyboard alone', (tester) async {
      await pumpNamaa(tester, one(), platform: desktop);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(find.text('شغل'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle(NamaaTiming.choiceClose);
      expect(_kept<int?>(tester), 2);
      expect(find.text('شغل'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('شغل'), findsNothing);
    });

    testWidgets('going to the next field closes the desktop menu', (
      tester,
    ) async {
      await pumpNamaa(
        tester,
        Column(children: [one(), const TextField()]),
        platform: desktop,
      );
      await tester.tap(find.text('اختار'));
      await tester.pumpAndSettle();
      expect(find.text('شغل'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(find.text('شغل'), findsNothing);
    });

    testWidgets('its name is read with the comma of the language', (
      tester,
    ) async {
      for (final (language, spoken) in [
        ('ar', 'التصنيف، اختار'),
        ('en', 'التصنيف, اختار'),
      ]) {
        await pumpNamaa(tester, one(), platform: mobile, language: language);
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel(spoken), findsOneWidget);
      }
    });

    testWidgets('the menu opens upward when there is no room below', (
      tester,
    ) async {
      await pumpNamaa(
        tester,
        Align(alignment: Alignment.bottomCenter, child: one()),
        platform: desktop,
      );
      await tester.tap(find.text('اختار'));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(NamaaGlass)).bottom,
        lessThan(tester.getRect(find.text('اختار')).top),
      );
    });

    testWidgets('several choices stay open and are summed up', (tester) async {
      for (final platform in [mobile, desktop]) {
        await pumpNamaa(
          tester,
          _Keep<Set<int>>(
            const {},
            key: ValueKey(platform),
            (value, set) => NamaaMultiSelect<int>(
              label: 'الأيام',
              placeholder: 'اختار',
              options: _options,
              values: value,
              onChanged: set,
            ),
          ),
          platform: platform,
        );
        await tester.tap(find.text('اختار'));
        await tester.pumpAndSettle();
        for (final label in ['شغل', 'بيت', 'دراسة']) {
          await tester.tap(find.text(label).last);
          await tester.pumpAndSettle(NamaaTiming.choiceCheck);
        }
        expect(find.byType(NamaaGlass), findsOneWidget);
        await tester.tap(find.text('تم'));
        await tester.pumpAndSettle();
        expect(find.byType(NamaaGlass), findsNothing);
        for (final pill in ['شغل', 'بيت', '+1']) {
          expect(find.text(pill), findsOneWidget);
        }
        expect(find.text('دراسة'), findsNothing);
      }
    });
  });

  group('select box', () {
    for (final platform in [mobile, desktop]) {
      testWidgets('a side word shows in the list only, ${platform.name}', (
        tester,
      ) async {
        await pumpNamaa(
          tester,
          NamaaSelect<int>(
            label: 'التكرار',
            options: const [
              NamaaOption(value: 1, label: 'مرة واحدة'),
              NamaaOption(value: 2, label: 'كل شهر', note: 'يوم 23'),
            ],
            value: 2,
            onChanged: (_) {},
          ),
          platform: platform,
        );
        expect(find.text('كل شهر'), findsOneWidget);
        expect(find.text('يوم 23'), findsNothing);
        await tester.tap(find.text('كل شهر'));
        await tester.pumpAndSettle();
        expect(find.text('يوم 23'), findsOneWidget);
      });
    }
  });

  group('date', () {
    Widget date({bool past = false, bool need = false}) => _Keep<DateTime?>(
      null,
      (value, set) => NamaaDateField(
        label: 'التاريخ',
        placeholder: 'اختار التاريخ',
        value: value,
        today: today,
        allowPast: past,
        required: need,
        onChanged: set,
      ),
    );

    testWidgets('mobile keeps the panel until done, and past days are closed', (
      tester,
    ) async {
      await pumpNamaa(tester, date(), platform: mobile);
      await tester.tap(find.text('اختار التاريخ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('22'), warnIfMissed: false);
      expect(_kept<DateTime?>(tester), isNull);
      await tester.tap(find.text('28'));
      await tester.pumpAndSettle();
      expect(_kept<DateTime?>(tester), DateTime(2026, 12, 28));
      await tester.tap(find.text('تم'));
      await tester.pumpAndSettle();
      expect(find.text('الاثنين 28 ديسمبر 2026'), findsOneWidget);
    });

    testWidgets('a swipe changes the month in the reading direction', (
      tester,
    ) async {
      await pumpNamaa(tester, date(), platform: mobile);
      await tester.tap(find.text('اختار التاريخ'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.text('16'),
        const Offset(100, 0),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(find.text('يناير 2027'), findsOneWidget);
    });

    testWidgets('desktop reads what is typed and explains what is wrong', (
      tester,
    ) async {
      await pumpNamaa(tester, date(), platform: desktop);
      await tester.tap(find.byType(EditableText));
      await tester.pumpAndSettle();
      expect(find.text('ديسمبر 2026'), findsOneWidget);
      expect(find.text('يناير 2027'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'كلام');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(
        find.text('التاريخ مش مفهوم. اكتبه كده: 23/12/2026'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(EditableText), '1/12/2026');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('اليوم ده فات. اختار النهارده أو بعده'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'بكرة');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(_kept<DateTime?>(tester), DateTime(2026, 12, 24));
      expect(find.textContaining('فات. اختار'), findsNothing);
      expect(find.text('24/12/2026'), findsOneWidget);
    });

    testWidgets('desktop closes at once after a day', (tester) async {
      await pumpNamaa(tester, date(past: true), platform: desktop);
      await tester.tap(find.byType(EditableText));
      await tester.pumpAndSettle();
      await tester.tap(find.text('10').first);
      await tester.pumpAndSettle();
      expect(_kept<DateTime?>(tester), DateTime(2026, 12, 10));
      expect(find.byType(NamaaGlass), findsNothing);
    });

    testWidgets('a needed date that was left empty says so', (tester) async {
      const problem = 'التاريخ فاضي. اختار اليوم';
      await pumpNamaa(tester, date(need: true), platform: mobile);
      await tester.tap(find.text('اختار التاريخ'));
      await tester.pumpAndSettle();
      expect(find.text(problem), findsNothing);
      await tester.tap(find.text('تم'));
      await tester.pumpAndSettle();
      expect(find.text(problem), findsOneWidget);

      for (final need in [true, false]) {
        await pumpNamaa(
          tester,
          Column(
            key: ValueKey(need),
            children: [
              const TextField(),
              date(need: need),
            ],
          ),
          platform: desktop,
        );
        await tester.tap(find.byType(EditableText).last);
        await tester.pumpAndSettle();
        expect(find.text(problem), findsNothing);
        await tester.tap(find.byType(EditableText).first);
        await tester.pumpAndSettle();
        expect(find.text(problem), need ? findsOneWidget : findsNothing);
      }
    });

    testWidgets('an empty date is a problem only when saving needs it', (
      tester,
    ) async {
      final form = GlobalKey<FormState>();
      await pumpNamaa(
        tester,
        Form(key: form, child: date(need: true)),
        platform: mobile,
      );
      expect(form.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();
      expect(find.text('التاريخ فاضي. اختار اليوم'), findsOneWidget);
    });
  });

  group('time', () {
    Widget time() => _Keep<TimeOfDay?>(
      null,
      (value, set) => NamaaTimeField(
        label: 'الوقت',
        placeholder: 'اختار الوقت',
        value: value,
        now: const TimeOfDay(hour: 20, minute: 27),
        onChanged: set,
      ),
    );

    testWidgets('mobile turns the wheels with a tick for each number', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      await pumpNamaa(tester, time(), platform: mobile);
      await tester.tap(find.text('اختار الوقت'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('9'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ص'));
      await tester.pumpAndSettle();
      expect(haptics.toSet(), {'selectionClick'});
      await tester.tap(find.text('تم'));
      await tester.pumpAndSettle();
      expect(_kept<TimeOfDay?>(tester), const TimeOfDay(hour: 9, minute: 27));
      expect(find.text('9:27 ص'), findsOneWidget);
    });

    testWidgets('desktop reads, flips the half, and picks from the grid', (
      tester,
    ) async {
      await pumpNamaa(tester, time(), platform: desktop);
      await tester.tap(find.byType(EditableText));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), '452');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(_kept<TimeOfDay?>(tester), const TimeOfDay(hour: 16, minute: 52));
      await tester.tap(find.bySemanticsLabel('مساءً'));
      await tester.pumpAndSettle();
      expect(_kept<TimeOfDay?>(tester), const TimeOfDay(hour: 4, minute: 52));
      await tester.tap(find.byType(EditableText));
      await tester.pumpAndSettle();
      await tester.tap(find.text('35'));
      await tester.pumpAndSettle();
      expect(_kept<TimeOfDay?>(tester), const TimeOfDay(hour: 4, minute: 35));
      await tester.enterText(find.byType(EditableText), '99');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('الوقت مش مفهوم. اكتبه كده: 4:52'), findsOneWidget);
    });
  });

  group('search', () {
    testWidgets('desktop: slash, arrows, enter, and escape twice', (
      tester,
    ) async {
      var chosen = '';
      await pumpNamaa(
        tester,
        _Keep<String>(
          '',
          (text, set) => NamaaSearchField(
            hint: 'دوّر',
            onChanged: set,
            results: [
              for (final name in ['قراية', 'رياضة'])
                if (text.isNotEmpty)
                  NamaaSearchResult(label: name, onChosen: () => chosen = name),
            ],
          ),
        ),
        platform: desktop,
      );
      final input = tester.widget<EditableText>(find.byType(EditableText));
      await tester.sendKeyEvent(LogicalKeyboardKey.slash);
      await tester.pump();
      expect(input.focusNode.hasFocus, isTrue);
      await tester.enterText(find.byType(EditableText), 'ر');
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(chosen, 'رياضة');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(input.controller.text, isEmpty);
      expect(input.focusNode.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(input.focusNode.hasFocus, isFalse);
    });

    testWidgets('a page that shows its results gets no list', (tester) async {
      await pumpNamaa(
        tester,
        _Keep<String>(
          '',
          (text, set) => NamaaSearchField(
            hint: 'دوّر',
            nothingFound: text.isNotEmpty,
            onChanged: set,
          ),
        ),
        platform: desktop,
      );
      await tester.enterText(find.byType(EditableText), 'سفر');
      await tester.pumpAndSettle();
      expect(find.byType(NamaaGlass), findsNothing);
    });

    testWidgets('mobile: cancel slides in and empties the field', (
      tester,
    ) async {
      var text = '';
      await pumpNamaa(
        tester,
        NamaaSearchField(hint: 'دوّر', onChanged: (t) => text = t),
        platform: mobile,
      );
      final before = tester.getSize(find.byType(EditableText)).width;
      await tester.enterText(find.byType(EditableText), 'قراية');
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(EditableText)).width, lessThan(before));
      expect(text, 'قراية');
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(text, isEmpty);
    });
  });
}
