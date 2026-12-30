import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_command_menu.dart';
import 'package:namaa/app/widgets/namaa_dialog.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_shortcut.dart';
import 'package:namaa/app/widgets/namaa_toast.dart';

import '../support/namaa_host.dart';

/// A page whose context the tests can use.
class _Page extends StatelessWidget {
  const _Page({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

final _page = GlobalKey();

BuildContext get _context => _page.currentContext!;

void main() {
  group('dialog', () {
    Future<bool?> Function() open({
      bool deletes = false,
      Future<String?> Function()? onConfirm,
    }) {
      bool? result;
      showNamaaDialog(
        _context,
        title: 'تحذفها؟',
        description: 'هتختفي من القايمة',
        confirmLabel: 'احذف',
        cancelLabel: 'لأ، سيبها',
        deletes: deletes,
        onConfirm: onConfirm,
      ).then((value) => result = value);
      return () async => result;
    }

    testWidgets('sits at the bottom on mobile', (tester) async {
      await pumpNamaa(tester, _Page(key: _page), platform: mobile);
      open();
      await tester.pumpAndSettle();
      final box = tester.getRect(find.byType(NamaaGlass));
      expect(box.left, 8);
      expect(box.bottom, 844 - 24);
    });

    testWidgets('sits in the middle on desktop, 400 wide', (tester) async {
      await pumpNamaa(tester, _Page(key: _page), platform: desktop);
      open();
      await tester.pumpAndSettle();
      final box = tester.getRect(find.byType(NamaaGlass));
      expect(box.width, 400);
      expect(box.center.dx, 600);
      expect(box.center.dy, closeTo(400, 1));
    });

    testWidgets('delete starts on "no", so Enter keeps the thing', (
      tester,
    ) async {
      await pumpNamaa(tester, _Page(key: _page), platform: desktop);
      final result = open(deletes: true);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(await result(), false);
    });

    testWidgets('delete waits for the lid, then gives true', (tester) async {
      final haptics = recordHaptics(tester);
      await pumpNamaa(tester, _Page(key: _page), platform: mobile);
      final result = open(deletes: true, onConfirm: () async => null);
      await tester.pumpAndSettle();
      await tester.tap(find.text('احذف'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 800));
      expect(haptics, isEmpty);
      await tester.pump(const Duration(milliseconds: 50));
      expect(haptics, ['mediumImpact']);
      await tester.pumpAndSettle();
      expect(await result(), true);
    });

    testWidgets('stays open while it works, and shows a problem', (
      tester,
    ) async {
      await pumpNamaa(tester, _Page(key: _page), platform: desktop);
      final result = open(
        onConfirm: () => Future.delayed(
          const Duration(seconds: 1),
          () => 'مفيش نت. جرّب تاني',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('احذف'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.tapAt(const Offset(10, 10));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('تحذفها؟'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('مفيش نت. جرّب تاني'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(await result(), false);
    });
  });

  group('dialog', () {
    Future<bool> ask(Future<String?> Function() onConfirm) => showNamaaDialog(
      _context,
      title: 'تحفظ؟',
      confirmLabel: 'احفظ',
      cancelLabel: 'لأ',
      onConfirm: onConfirm,
    );

    testWidgets('work that breaks does not lock the user in', (tester) async {
      await pumpNamaa(tester, _Page(key: _page), platform: desktop);
      ask(() async => throw StateError('broken')).ignore();
      await tester.pumpAndSettle();
      Object? reported;
      await runZonedGuarded(
        () => tester.tap(find.text('احفظ'), warnIfMissed: false),
        (error, _) => reported = error,
      );
      await tester.pumpAndSettle();
      expect(reported, isStateError);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('تحفظ؟'), findsNothing);
    });

    testWidgets('leaving while it says "done" keeps the good answer', (
      tester,
    ) async {
      await pumpNamaa(tester, _Page(key: _page), platform: desktop);
      // A page of its own below the dialog, which must stay.
      Navigator.of(_context).push(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => const Text('تحت', key: ValueKey('below')),
        ),
      );
      await tester.pumpAndSettle();
      bool? answer;
      ask(() async => null).then((value) => answer = value).ignore();
      await tester.pumpAndSettle();
      await tester.tap(find.text('احفظ'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(answer, isTrue);
      expect(find.text('تحفظ؟'), findsNothing);
      expect(find.byKey(const ValueKey('below')), findsOneWidget);
    });

    testWidgets('two quick presses with the keyboard up open one', (
      tester,
    ) async {
      await pumpNamaa(tester, _Page(key: _page), platform: mobile);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      ask(() async => null).ignore();
      ask(() async => null).ignore();
      await tester.pump();
      expect(find.text('تحفظ؟'), findsNothing);
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(find.text('تحفظ؟'), findsOneWidget);
    });
  });

  group('dialog that its owner changes', () {
    late ValueNotifier<NamaaDialogNow> now;
    late List<bool> hovers;
    late int presses;
    bool? answer;

    NamaaDialogNow say(
      String words, {
      double? room,
      bool busy = false,
      bool locked = false,
      bool done = false,
    }) => NamaaDialogNow(
      description: Text(words),
      room: room,
      busy: busy,
      locked: locked,
      done: done,
    );

    Future<void> open(WidgetTester tester, TargetPlatform platform) async {
      now = ValueNotifier(say('واحد'));
      addTearDown(now.dispose);
      hovers = [];
      presses = 0;
      answer = null;
      await pumpNamaa(tester, _Page(key: _page), platform: platform);
      showNamaaDialog(
        _context,
        title: 'تخرج؟',
        picture: const SizedBox.expand(key: Key('picture')),
        confirmLabel: 'اخرج',
        cancelLabel: 'خليني',
        busyLabel: 'بيخرج',
        now: now,
        onPress: () => presses++,
        onConfirmHover: hovers.add,
        descriptionKey: const Key('line'),
        confirmKey: const Key('yes'),
      ).then((value) => answer = value).ignore();
      await tester.pumpAndSettle();
    }

    testWidgets('the picture takes the place of the circle', (tester) async {
      await open(tester, mobile);
      final picture = tester.getRect(find.byKey(const Key('picture')));
      expect(picture.size, const Size.square(132));
      expect(picture.center.dx, tester.getCenter(find.byType(NamaaGlass)).dx);
      expect(
        picture.bottom,
        lessThan(tester.getTopLeft(find.text('تخرج؟')).dy),
      );
    });

    testWidgets('on the computer it is at the end, beside the words', (
      tester,
    ) async {
      await open(tester, desktop);
      final picture = tester.getRect(find.byKey(const Key('picture')));
      final line = tester.getRect(find.byKey(const Key('line')));
      expect(picture.size, const Size.square(124));
      // Arabic: the end is on the left.
      expect(line.left - picture.right, 16);
    });

    testWidgets('the sentence changes and keeps its room', (tester) async {
      await open(tester, mobile);
      now.value = say('اتنين', room: 56);
      await tester.pumpAndSettle();
      expect(find.text('اتنين'), findsOneWidget);
      expect(tester.getSize(find.byKey(const Key('line'))).height, 56);
    });

    testWidgets('busy: the confirm button works, "no" still closes', (
      tester,
    ) async {
      await open(tester, desktop);
      await tester.tap(find.byKey(const Key('yes')));
      expect(presses, 1);
      now.value = say('واحد', busy: true);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const Key('yes')), warnIfMissed: false);
      expect(presses, 1);
      expect(find.text('بيخرج'), findsOneWidget);
      await tester.tap(find.text('خليني'));
      await tester.pumpAndSettle();
      expect(answer, isFalse);
    });

    testWidgets('locked: nothing leaves it, until it is done', (tester) async {
      await open(tester, desktop);
      now.value = say('واحد', busy: true, locked: true);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('خليني'), warnIfMissed: false);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.tapAt(const Offset(10, 10));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('تخرج؟'), findsOneWidget);
      now.value = say('واحد', busy: true, locked: true, done: true);
      await tester.pumpAndSettle();
      expect(find.text('تخرج؟'), findsNothing);
      expect(answer, isTrue);
    });

    testWidgets('tells when the mouse is over the confirm button', (
      tester,
    ) async {
      await open(tester, desktop);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.byKey(const Key('yes'))));
      await tester.pump();
      await mouse.moveTo(Offset.zero);
      await tester.pump();
      expect(hovers, [true, false]);
      await mouse.removePointer();
    });
  });

  group('toast', () {
    Future<void> pump(WidgetTester tester, TargetPlatform platform) =>
        pumpNamaa(
          tester,
          NamaaToasts(child: _Page(key: _page)),
          platform: platform,
          center: false,
        );

    void show(String text, {VoidCallback? onUndo}) =>
        NamaaToasts.show(_context, NamaaToast(text, onUndo: onUndo));

    testWidgets('floats above the dock and leaves after 4 seconds', (
      tester,
    ) async {
      await pump(tester, mobile);
      show('اتحفظت');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final box = tester.getRect(find.byType(NamaaGlass));
      expect(box.bottom, 844 - 96);
      expect(box.width, 390 - 32);
      expect(box.height, 56);
      await tester.pump(const Duration(milliseconds: 3000));
      expect(find.text('اتحفظت'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
      expect(find.text('اتحفظت'), findsNothing);
    });

    testWidgets('keeps three', (tester) async {
      await pump(tester, mobile);
      for (final text in ['1', '2', '3', '4']) {
        show(text);
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 20));
      expect(find.byType(NamaaGlass), findsNWidgets(3));
      expect(find.text('1'), findsNothing);
    });

    testWidgets('undo runs once and the toast leaves', (tester) async {
      var undone = 0;
      await pump(tester, mobile);
      show('اتحذفت', onUndo: () => undone++);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 5000));
      await tester.tap(find.text('رجّعها'));
      await tester.pumpAndSettle();
      expect(undone, 1);
      expect(find.byType(NamaaGlass), findsNothing);
    });

    testWidgets('a swipe down removes it', (tester) async {
      await pump(tester, mobile);
      show('عادية');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.drag(find.text('عادية'), const Offset(0, 60));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(find.text('عادية'), findsNothing);
    });

    testWidgets('the mouse spreads them and holds their time', (tester) async {
      await pump(tester, desktop);
      show('أولى');
      await tester.pump(const Duration(milliseconds: 400));
      show('تانية');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('تانية')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 10));
      expect(
        tester.getCenter(find.text('تانية')).dy -
            tester.getCenter(find.text('أولى')).dy,
        48 + 8,
      );
      await mouse.moveTo(Offset.zero);
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.byType(NamaaGlass), findsNothing);
    });

    testWidgets('hiding holds the time', (tester) async {
      await pump(tester, mobile);
      show('عادية');
      await tester.pump();
      NamaaToasts.of(_context).hidden = true;
      await tester.pump();
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('عادية'), findsOneWidget);
      NamaaToasts.of(_context).hidden = false;
      await tester.pumpAndSettle();
      expect(find.text('عادية'), findsNothing);
    });
  });

  group('command menu', () {
    late List<String> ran;
    setUp(() => ran = []);

    Widget thing() => NamaaCommandMenu(
      commands: [
        NamaaCommand(
          label: 'حذف',
          motion: NamaaActionIcons.trash,
          shortcut: const NamaaShortcut(
            LogicalKeyboardKey.delete,
            command: false,
          ),
          deletes: true,
          onRun: () => ran.add('delete'),
        ),
        NamaaCommand(
          label: 'تعديل',
          motion: NamaaActionIcons.pencil,
          shortcut: const NamaaShortcut(LogicalKeyboardKey.keyE),
          onRun: () => ran.add('edit'),
        ),
        const NamaaCommand(label: 'مقفول', onRun: null),
      ],
      child: NamaaPressable(
        onTap: () => ran.add('tap'),
        autofocus: true,
        builder: (context, state) =>
            const SizedBox(width: 300, height: 64, child: Text('حاجة')),
      ),
    );

    testWidgets('a long press opens it, delete is last', (tester) async {
      final haptics = recordHaptics(tester);
      await pumpNamaa(tester, thing(), platform: mobile);
      final thingBox = tester.getRect(find.byType(NamaaPressable));
      await tester.longPress(find.text('حاجة'));
      await tester.pumpAndSettle();
      expect(haptics, ['selectionClick']);
      final box = tester.getRect(find.byType(NamaaGlass));
      expect(box.width, 264);
      expect(box.top, closeTo(thingBox.bottom + 8, 1));
      expect(box.right, closeTo(thingBox.right, 4));
      expect(
        tester.getTopLeft(find.text('حذف')).dy,
        greaterThan(tester.getTopLeft(find.text('مقفول')).dy),
      );
      await tester.tap(find.text('تعديل'));
      await tester.pumpAndSettle();
      expect(ran, ['edit']);
    });

    testWidgets('a disabled command does nothing', (tester) async {
      await pumpNamaa(tester, thing(), platform: mobile);
      await tester.longPress(find.text('حاجة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('مقفول'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(ran, isEmpty);
      expect(find.byType(NamaaGlass), findsOneWidget);
    });

    testWidgets('a right click opens it at the mouse', (tester) async {
      await pumpNamaa(tester, thing(), platform: desktop);
      final at = tester.getCenter(find.text('حاجة'));
      await tester.tapAt(at, buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      final box = tester.getRect(find.byType(NamaaGlass));
      expect(box.width, 240);
      expect(box.topRight, at);
      expect(find.text('Ctrl E'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.byType(NamaaGlass), findsNothing);
    });

    testWidgets('the keyboard opens it, moves, skips and runs', (tester) async {
      await pumpNamaa(tester, thing(), platform: desktop);
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.f10);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(find.byType(NamaaGlass), findsOneWidget);
      // From "edit" over the disabled one to "delete".
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(ran, ['delete']);
    });

    testWidgets('a shortcut works without the menu', (tester) async {
      await pumpNamaa(tester, thing(), platform: desktop);
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyE);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(ran, ['edit']);
    });

    testWidgets('the delete key of a Mac is the one that goes back', (
      tester,
    ) async {
      await pumpNamaa(tester, thing(), platform: TargetPlatform.macOS);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      expect(ran, ['delete']);
      await pumpNamaa(tester, thing(), platform: desktop);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      expect(ran, ['delete']);
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      expect(ran, ['delete', 'delete']);
    });
  });
}
