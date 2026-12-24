import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/app_icon.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/widgets/namaa_page.dart';
import 'package:namaa/app/widgets/namaa_row.dart';
import 'package:namaa/dev/trial/trial_app.dart';
import 'package:namaa/dev/trial/trial_data.dart';
import 'package:namaa/dev/trial/trial_form.dart';
import 'package:namaa/dev/trial/trial_frames.dart';
import 'package:namaa/dev/trial/trial_settings.dart';

import '../support/moving_icons.dart';
import '../support/namaa_host.dart';
import '../support/scroll_cost.dart';

const _phone = Size(390, 844);

Future<TrialAppState> _open(
  WidgetTester tester, {
  Size size = _phone,
  TargetPlatform platform = mobile,
  TrialLook look = const TrialLook(),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    TrialApp(platform: platform, look: look, today: DateTime(2026, 12, 23)),
  );
  await _settle(tester);
  return tester.state(find.byType(TrialApp));
}

/// A loader never settles, so this waits for a while instead.
Future<void> _settle(WidgetTester tester, [int times = 4]) async {
  for (var i = 0; i < times; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  // Away from the bars that float over the page.
  await tester.pump();
  await tester.tap(finder, warnIfMissed: false);
  await _settle(tester);
}

/// Lets the toasts go, so no timer is left.
Future<void> _end(WidgetTester tester) => _settle(tester, 40);

/// Names of the tasks on the screen, from the top.
List<String> _rows(WidgetTester tester) => [
  for (final row in tester.widgetList<NamaaRow>(find.byType(NamaaRow)))
    row.title,
];

/// The bar has places with the same names.
Finder _group(String title) =>
    find.descendant(of: find.byType(NamaaRowGroup), matching: find.text(title));

NamaaRow _row(WidgetTester tester, String title) =>
    tester.widget(find.widgetWithText(NamaaRow, title));

void main() {
  for (final (platform, size, textSize) in const [
    (mobile, Size(320, 640), 2.0),
    (mobile, _phone, 1.0),
    (desktop, Size(880, 600), 1.3),
    (desktop, Size(1920, 1080), 1.0),
  ]) {
    for (final english in [false, true]) {
      testWidgets('every screen fits ${platform.name} at '
          '${size.width.round()}, text ×$textSize, '
          '${english ? 'English' : 'Arabic'}', (tester) async {
        final app = await _open(
          tester,
          platform: platform,
          size: size,
          look: TrialLook(english: english, textSize: textSize),
        );
        Future<void> check(String name) async {
          await _settle(tester);
          expect(tester.takeException(), isNull, reason: name);
        }

        Future<void> places(String state) async {
          for (final place in [
            'today',
            'tasks',
            if (platform == mobile) 'search',
            'pinned',
            'done',
            'settings',
          ]) {
            await app.go(place);
            await check('$place, $state');
          }
        }

        await places('full');
        await app.openForm();
        await check('new task');
        await app.go('tasks');
        await app.openForm(app.data.tasks[1]);
        await check('edit task');
        await app.go('tasks');
        if (platform == mobile) {
          await app.openTask(app.data.tasks.first);
          await check('task page');
        }
        await app.open(const AccountEditor());
        await check('account');
        app.data.remove(app.data.tasks);
        await places('empty');
        app.data.change(() => app.data.offline = true);
        await app.go('tasks');
        await check('offline');
      });
    }
  }

  for (final (platform, size) in const [
    (mobile, _phone),
    (desktop, Size(1200, 800)),
  ]) {
    testWidgets('a task is written, saved and shown on ${platform.name}', (
      tester,
    ) async {
      final app = await _open(tester, platform: platform, size: size);
      await app.openForm(Task(day: app.data.today));
      await _settle(tester);

      final save = find.text('حفظ المهمة');
      await _tap(tester, save);
      expect(find.text('اسم المهمة فاضي. اكتب كلمة أو اتنين'), findsOneWidget);
      expect(app.data.tasks, hasLength(9));

      await tester.enterText(
        find
            .descendant(
              of: find.byType(TaskForm),
              matching: find.byType(EditableText),
            )
            .first,
        'أكلم أمي',
      );
      await _settle(tester);
      await _tap(tester, save);
      await _settle(tester, 12);
      expect(app.data.tasks, hasLength(10));
      expect(find.byType(TaskForm), findsNothing);
      expect(find.text('أكلم أمي'), findsOneWidget);
      expect(_row(tester, 'أكلم أمي').description, 'من غير وقت');
      await _end(tester);
    });
  }

  testWidgets('leaving with something written asks first', (tester) async {
    final app = await _open(tester);
    await app.openForm();
    await _settle(tester);
    await tester.enterText(find.byType(EditableText).first, 'حاجة');
    app.back();
    await _settle(tester);
    expect(find.text('تخرج من غير حفظ؟'), findsOneWidget);
    await _tap(tester, find.text('كمّل كتابة'));
    expect(find.byType(TaskForm), findsOneWidget);
    app.back();
    await _settle(tester);
    await _tap(tester, find.text('اخرج'));
    await _settle(tester);
    expect(find.byType(TaskForm), findsNothing);
    expect(app.data.tasks, hasLength(9));
  });

  testWidgets('a deleted task comes back to its place', (tester) async {
    await _open(tester);
    final before = _rows(tester);
    _row(tester, 'مكالمة الدكتور').actions.last.onPressed();
    await _settle(tester);
    expect(find.text('مكالمة الدكتور'), findsNothing);
    await tester.tap(find.text('رجّعها'));
    await _settle(tester);
    expect(_rows(tester), before);
    await _end(tester);
  });

  testWidgets('a done task waits, then leaves the pinned group', (
    tester,
  ) async {
    await _open(tester);
    expect(_group('المثبّت'), findsOneWidget);
    expect(find.text('خلصت 0 من 4'), findsOneWidget);
    _row(tester, 'مراجعة العرض').onDone!(true);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('خلصت 1 من 4'), findsOneWidget);
    expect(_group('المثبّت'), findsOneWidget);
    await _settle(tester, 6);
    expect(_group('المثبّت'), findsNothing);
    expect(_row(tester, 'مراجعة العرض').done, isTrue);
  });

  testWidgets('a pinned task goes to the top of today', (tester) async {
    await _open(tester);
    await tester.longPress(find.text('تمرين الرجل'));
    await _settle(tester);
    await tester.tap(find.text('ثبّت فوق'));
    await _settle(tester);
    expect(_rows(tester).take(2), ['مراجعة العرض', 'تمرين الرجل']);
    await _end(tester);
  });

  testWidgets('search ignores how the letters are written', (tester) async {
    await _open(tester, platform: desktop, size: const Size(1200, 800));
    await tester.enterText(find.byType(EditableText).first, 'زياره');
    await _settle(tester);
    expect(_rows(tester), ['زيارة العيلة']);
    await tester.enterText(find.byType(EditableText).first, 'سفر');
    await _settle(tester);
    expect(find.text('مفيش مهمة بالاسم ده'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).first, '');
    await _settle(tester);
    expect(_rows(tester), hasLength(5));
  });

  testWidgets('trying again brings the tasks back', (tester) async {
    final app = await _open(tester);
    app.data.change(() => app.data.offline = true);
    await app.go('tasks');
    await _settle(tester);
    expect(find.text('مفيش نت'), findsOneWidget);
    await _tap(tester, find.text('جرّب تاني'));
    await _settle(tester, 14);
    expect(find.text('مفيش نت'), findsNothing);
    expect(find.text('مراجعة العرض'), findsOneWidget);
  });

  testWidgets('appearance and language change at once', (tester) async {
    final app = await _open(tester);
    await app.go('settings');
    await _settle(tester);
    BuildContext page() => tester.element(find.byType(NamaaPage));
    await _tap(tester, find.text('غامق'));
    expect(NamaaColors.of(page()), NamaaColors.dark);
    await _tap(tester, find.text('English'));
    expect(Directionality.of(page()), TextDirection.ltr);
  });

  testWidgets('the icon of the device takes the chosen color', (tester) async {
    final sent = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      appIconChannel,
      (call) async {
        sent.add(call.arguments);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        appIconChannel,
        null,
      ),
    );
    final app = await _open(tester);
    await app.go('settings');
    await _settle(tester);
    // The bar floats over the row, so it is pressed directly.
    _row(tester, 'أزرق').onTap!();
    await _settle(tester);
    // Tests run as an Android device unless they say otherwise.
    expect(sent, ['blue']);
    expect(_row(tester, 'أزرق').selected, isTrue);
    expect(_row(tester, 'الأصلي').selected, isFalse);
  });

  testWidgets('the bell and the way to remind move in the form', (
    tester,
  ) async {
    final app = await _open(tester);
    await app.openForm();
    await _settle(tester, 8);
    Future<void> press(String text, List<String> moves) async {
      await tester.ensureVisible(find.text(text));
      await _settle(tester);
      await tester.tap(find.text(text));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(movingIcons(tester), moves, reason: text);
      await _settle(tester, 8);
    }

    await press('فكّرني بيها', ['bell']);
    await press('إيميل', ['envelope']);
    await press('إشعار', ['phone']);
    await press('فكّرني بيها', []);
  });

  testWidgets('the glass looks around, then shakes if nothing is found', (
    tester,
  ) async {
    await _open(tester, platform: desktop, size: const Size(1200, 800));
    await tester.enterText(find.byType(EditableText).first, 'سفر');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(movingIcons(tester), ['search']);
    await tester.pump(const Duration(milliseconds: 420));
    await tester.pump(const Duration(milliseconds: 60));
    expect(movingIcons(tester), ['searchEmpty']);
    await _settle(tester);
    expect(movingIcons(tester), isEmpty);
  });

  testWidgets('dark mode raises the moon', (tester) async {
    final app = await _open(tester);
    await app.go('settings');
    await _settle(tester);
    await tester.ensureVisible(_group('غامق'));
    await _settle(tester);
    await tester.tap(_group('غامق'));
    final moved = <String>{};
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 60));
      moved.addAll(movingIcons(tester));
    }
    expect(moved, containsAll(['moon', 'check']));
    expect(moved, isNot(contains('sun')));
    await _settle(tester, 8);
  });

  for (final (platform, size) in const [
    (mobile, _phone),
    (desktop, Size(1200, 800)),
  ]) {
    testWidgets('every long page scrolls lightly on ${platform.name}', (
      tester,
    ) async {
      final app = await _open(tester, platform: platform, size: size);
      Future<void> check(String name) async {
        await _settle(tester);
        final cost = await scrollCost(tester, find.byType(NamaaPage).last);
        expect(
          cost.copies,
          inInclusiveRange(1, mostScreenCopies),
          reason: name,
        );
        expect(cost.painted, lessThan(mostPainted), reason: name);
      }

      await app.go('settings');
      await check('settings');
      if (platform == mobile) {
        await app.openForm(Task(day: app.data.today, remind: true));
        await check('new task');
      }
      await _end(tester);
    });
  }

  test('only the frames of a scroll are counted', () {
    const quick = Duration(milliseconds: 2);
    const slow = Duration(milliseconds: 12);
    final log = FrameLog()
      ..add(at: 5, build: slow, raster: slow)
      ..start(10)
      ..add(at: 11, build: quick, raster: quick)
      ..add(at: 12, build: quick, raster: quick)
      ..add(at: 13, build: quick, raster: slow)
      ..end(20)
      ..add(at: 21, build: slow, raster: slow);
    final fast = log.read(120);
    expect((fast.frames, fast.late), (3, 1));
    expect((fast.usual, fast.slow), (quick, slow));
    expect(log.read(60).late, 0);
    log.clear();
    expect(log.read(120).frames, 0);
  });

  test('the speed is that of the frames, not of the screen', () {
    const quick = Duration(milliseconds: 2);
    final log = FrameLog();
    // Two scrolls at 60 frames a second, with a rest between them.
    for (final from in [0, 5000000]) {
      log.start(from);
      for (var i = 1; i <= 10; i++) {
        log.add(at: from + i * 16667, build: quick, raster: quick);
      }
      log.end(from + 200000);
    }
    expect(log.read(90).speed, 60);
    expect((FrameLog()..start(0)).read(90).speed, isNull);
  });

  testWidgets('the screen is asked while the page scrolls', (tester) async {
    final app = await _open(tester);
    await app.go('settings');
    await _settle(tester);
    TrialFrames.log.clear();
    tester.view.display.refreshRate = 90;
    addTearDown(tester.view.display.resetRefreshRate);
    await tester.drag(find.byType(NamaaPage), const Offset(0, -200));
    await _settle(tester);
    // The page rests, and the phone slows its screen down.
    tester.view.display.refreshRate = 60;
    expect(TrialFrames.log.rate, 90);
    // A test has no frame times of its own.
    const quick = Duration(milliseconds: 2);
    TrialFrames.log
      ..start(10)
      ..add(at: 11, build: quick, raster: quick)
      ..end(20);
    _row(tester, 'قياس السكرول').onTap!();
    await _settle(tester);
    expect(_row(tester, 'قياس السكرول').description, contains('الشاشة 90'));
    expect(TrialFrames.log.rate, isNull);
  });

  testWidgets('the settings tell how the scroll went', (tester) async {
    TrialFrames.log
      ..clear()
      ..start(10)
      ..add(
        at: 11,
        build: const Duration(milliseconds: 1),
        raster: const Duration(milliseconds: 3),
      )
      ..end(20);
    final app = await _open(tester);
    await app.go('settings');
    await _settle(tester);
    _row(tester, 'قياس السكرول').onTap!();
    await _settle(tester);
    expect(
      _row(tester, 'قياس السكرول').description,
      'اتأخر 0 من 1. الرسم 3.0، والأبطأ 3.0 مللي. السرعة -، والشاشة 60، '
      'والمحرك القديم',
    );
  });

  test('the app never imports the trial', () {
    final app = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.contains('trial'));
    for (final file in app) {
      expect(file.readAsStringSync(), isNot(contains('dev/trial')));
    }
  });
}
