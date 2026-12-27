import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_row.dart';
import 'package:namaa/app/widgets/namaa_select.dart';
import 'package:namaa/app/widgets/namaa_time_field.dart';
import 'package:namaa/app/widgets/namaa_toast.dart';
import 'package:namaa/app/widgets/namaa_toggle.dart';

import '../support/moving_icons.dart';
import '../support/namaa_host.dart';

/// Which icon moves at which moment. An icon that moves without a reason is
/// as wrong as one that stays still.
class _Keep<T> extends StatefulWidget {
  const _Keep(this.start, this.builder);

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

/// The first frame starts a motion and the second is inside it.
Future<void> _justAfter(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 60));
}

void main() {
  testWidgets('a choice moves its icon when made, not when undone', (
    tester,
  ) async {
    await pumpNamaa(
      tester,
      _Keep<bool>(
        false,
        (on, set) => NamaaToggle(
          label: 'فكّرني',
          icon: NamaaActionIcon(NamaaActionIcons.bell, play: on),
          value: on,
          onChanged: set,
        ),
      ),
      platform: mobile,
    );
    expect(movingIcons(tester), isEmpty);
    await tester.tap(find.text('فكّرني'));
    await _justAfter(tester);
    expect(movingIcons(tester), ['bell']);
    await tester.pumpAndSettle();
    await tester.tap(find.text('فكّرني'));
    await _justAfter(tester);
    expect(movingIcons(tester), isEmpty);
    await tester.pumpAndSettle();
  });

  group('morning and evening', () {
    Widget time() => _Keep<TimeOfDay?>(
      const TimeOfDay(hour: 9, minute: 30),
      (value, set) =>
          NamaaTimeField(label: 'الوقت', value: value, onChanged: set),
    );

    testWidgets('only the chosen one moves on mobile', (tester) async {
      await pumpNamaa(tester, time(), platform: mobile);
      await tester.tap(find.text('9:30 ص'));
      await tester.pumpAndSettle();
      for (final (half, icon) in [('م', 'moon'), ('ص', 'sun')]) {
        await tester.tap(find.text(half));
        await _justAfter(tester);
        expect(movingIcons(tester), [icon]);
        await tester.pumpAndSettle();
        // Pressing it again changes nothing.
        await tester.tap(find.text(half));
        await _justAfter(tester);
        expect(movingIcons(tester), isEmpty);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('only the chosen one moves on desktop, and the stars stay '
        'beside a chosen moon', (tester) async {
      await pumpNamaa(tester, time(), platform: desktop);
      await tester.tap(find.byType(EditableText));
      await tester.pumpAndSettle();
      List<bool> stars() => [
        for (final icon in tester.widgetList<NamaaActionIcon>(
          find.byType(NamaaActionIcon),
        ))
          if (icon.icon == NamaaActionIcons.moon) icon.active,
      ];
      expect(stars(), [false]);
      await tester.tap(find.text('م'));
      await _justAfter(tester);
      // The badge in the field turns from the sun to the moon with it.
      expect(movingIcons(tester).toSet(), {'moon'});
      await tester.pumpAndSettle();
      expect(stars(), [true, true]);
      await tester.tap(find.text('ص').last);
      await _justAfter(tester);
      expect(movingIcons(tester).toSet(), {'sun'});
      await tester.pumpAndSettle();
    });
  });

  testWidgets('only the chosen circle moves its icon', (tester) async {
    await pumpNamaa(
      tester,
      _Keep<int>(
        0,
        (value, set) => NamaaRadioGroup<int>(
          options: [
            NamaaRadioOption(
              value: 0,
              label: 'إشعار',
              icon: NamaaActionIcon(NamaaActionIcons.phone, play: value == 0),
            ),
            NamaaRadioOption(
              value: 1,
              label: 'إيميل',
              icon: NamaaActionIcon(
                NamaaActionIcons.envelope,
                play: value == 1,
              ),
            ),
          ],
          value: value,
          onChanged: set,
        ),
      ),
      platform: desktop,
    );
    expect(movingIcons(tester), isEmpty);
    await tester.tap(find.text('إيميل'));
    await _justAfter(tester);
    expect(movingIcons(tester), ['envelope']);
    await tester.pumpAndSettle();
    await tester.tap(find.text('إشعار'));
    await _justAfter(tester);
    expect(movingIcons(tester), ['phone']);
    await tester.pumpAndSettle();
  });

  testWidgets('the envelope opens for a good address only', (tester) async {
    await pumpNamaa(
      tester,
      NamaaField(
        label: 'الإيميل',
        kind: NamaaFieldKind.email,
        validator: (text) => text.contains('@') ? null : 'مش كامل',
      ),
      platform: desktop,
    );
    Future<void> leaveWith(String text) async {
      await tester.showKeyboard(find.byType(EditableText));
      await tester.enterText(find.byType(EditableText), text);
      FocusManager.instance.primaryFocus!.unfocus();
      await _justAfter(tester);
    }

    await leaveWith('name');
    expect(movingIcons(tester), ['warning']);
    await tester.pumpAndSettle();
    await leaveWith('name@mail.com');
    expect(movingIcons(tester), ['envelope']);
    await tester.pumpAndSettle();
  });

  testWidgets('the eye blinks when the password shows and when it hides', (
    tester,
  ) async {
    await pumpNamaa(
      tester,
      const NamaaField(label: 'كلمة السر', kind: NamaaFieldKind.password),
      platform: mobile,
    );
    for (final label in ['ظهّر كلمة السر', 'خبّي كلمة السر']) {
      await tester.tap(find.byType(NamaaActionIcon));
      await _justAfter(tester);
      expect(movingIcons(tester), ['eye'], reason: label);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a check mark is drawn when chosen, not when the menu opens', (
    tester,
  ) async {
    await pumpNamaa(
      tester,
      Column(
        children: [
          _Keep<bool>(
            true,
            (on, set) => NamaaToggle(
              kind: NamaaToggleKind.check,
              label: 'موافق',
              value: on,
              onChanged: set,
            ),
          ),
          _Keep<int>(
            1,
            (value, set) => NamaaRowGroup(
              children: [
                for (final i in [0, 1])
                  NamaaRow(
                    title: 'صف $i',
                    selected: value == i,
                    onTap: () => set(i),
                  ),
              ],
            ),
          ),
        ],
      ),
      platform: mobile,
    );
    await _justAfter(tester);
    expect(movingIcons(tester), isEmpty);
    await tester.tap(find.text('صف 0'));
    await _justAfter(tester);
    expect(movingIcons(tester), ['check']);
    await tester.pumpAndSettle();
    await tester.tap(find.text('موافق'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('موافق'));
    await _justAfter(tester);
    expect(movingIcons(tester), ['check']);
    await tester.pumpAndSettle();
  });

  for (final platform in [mobile, desktop]) {
    testWidgets('a list opens still, then moves what is chosen on '
        '${platform.name}', (tester) async {
      await pumpNamaa(
        tester,
        _Keep<int>(
          0,
          (value, set) => NamaaSelect<int>(
            label: 'التكرار',
            options: const [
              NamaaOption(
                value: 0,
                label: 'كل يوم',
                motion: NamaaActionIcons.sun,
              ),
              NamaaOption(
                value: 1,
                label: 'كل شهر',
                motion: NamaaActionIcons.moon,
              ),
            ],
            value: value,
            onChanged: set,
          ),
        ),
        platform: platform,
      );
      await tester.tap(find.text('كل يوم'));
      await _justAfter(tester);
      expect(movingIcons(tester), isEmpty);
      await tester.pumpAndSettle();
      await tester.tap(find.text('كل شهر'));
      await _justAfter(tester);
      expect(movingIcons(tester).toSet(), {'moon', 'check'});
      await tester.pumpAndSettle();
    });
  }

  testWidgets('the undo arrow turns as the message appears', (tester) async {
    await pumpNamaa(
      tester,
      NamaaToasts(
        child: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                NamaaToasts.show(context, NamaaToast('اتحذفت', onUndo: () {})),
            child: const Text('احذف'),
          ),
        ),
      ),
      platform: mobile,
    );
    await tester.tap(find.text('احذف'));
    await _justAfter(tester);
    expect(movingIcons(tester), ['undo']);
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
  });

  group('the commands of a row', () {
    Future<void> pump(WidgetTester tester, List<String> done) async {
      await pumpNamaa(
        tester,
        NamaaRow(
          title: 'مكالمة',
          onTap: () {},
          actions: [
            NamaaRowAction.edit(onPressed: () => done.add('edit')),
            NamaaRowAction.delete(onPressed: () => done.add('delete')),
          ],
        ),
        platform: desktop,
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: tester.getCenter(find.text('مكالمة')));
      await tester.pumpAndSettle();
    }

    testWidgets('the pencil writes, then the form opens', (tester) async {
      final done = <String>[];
      await pump(tester, done);
      await tester.tap(find.bySemanticsLabel('تعديل'));
      await _justAfter(tester);
      expect(movingIcons(tester), ['pencil']);
      expect(done, isEmpty);
      await tester.pumpAndSettle();
      expect(done, ['edit']);
    });

    testWidgets('the words go to the trash before it shuts', (tester) async {
      final done = <String>[];
      await pump(tester, done);
      double shown() => tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.text('مكالمة'),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      final start = tester.getCenter(find.text('مكالمة')).dx;
      await tester.tap(find.bySemanticsLabel('حذف'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(movingIcons(tester), ['trash']);
      expect(shown(), 1);
      await tester.pump(const Duration(milliseconds: 250));
      expect(shown(), inExclusiveRange(0, 1));
      expect(tester.getCenter(find.text('مكالمة')).dx, lessThan(start));
      await tester.pump(const Duration(milliseconds: 300));
      expect(shown(), 0);
      expect(done, isEmpty);
      await tester.pumpAndSettle();
      expect(done, ['delete']);
    });
  });
}
