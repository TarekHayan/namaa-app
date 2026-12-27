import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_command_menu.dart';
import 'package:namaa/app/widgets/namaa_date_field.dart';
import 'package:namaa/app/widgets/namaa_dialog.dart';
import 'package:namaa/app/widgets/namaa_page.dart';
import 'package:namaa/app/widgets/namaa_row.dart';
import 'package:namaa/app/widgets/namaa_search_field.dart';
import 'package:namaa/app/widgets/namaa_select.dart';
import 'package:namaa/app/widgets/namaa_sheet.dart';
import 'package:namaa/app/widgets/namaa_shell.dart';
import 'package:namaa/app/widgets/namaa_time_field.dart';
import 'package:namaa/app/widgets/namaa_toast.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'catalogue.dart';
import 'namaa_host.dart';

typedef Scene = ({
  Widget Function(NamaaStyle s) page,
  Future<void> Function(WidgetTester tester, NamaaStyle s) open,
});

final GlobalKey _spot = GlobalKey();

Widget _page(NamaaStyle s, {Widget? child}) => NamaaShell(
  groups: groups,
  current: 1,
  onPlace: (_) {},
  adds: adds,
  sidebarStyle: s,
  dockStyle: s,
  child: NamaaPage(
    title: 'Tasks',
    onBack: () {},
    actions: [
      NamaaPageAction(
        icon: PhosphorIconsLight.bell,
        label: 'Bell',
        onPressed: () {},
      ),
    ],
    search: NamaaSearchField(hint: 'Search', onChanged: (_) {}),
    style: s,
    barStyle: s,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(key: _spot, height: 1),
        const Text('Words'),
        ?child,
        NamaaRowGroup(
          title: 'Group',
          children: [
            for (var i = 0; i < 20; i++)
              NamaaRow(title: 'Row $i', onTap: () {}),
          ],
        ),
      ],
    ),
  ),
);

Future<void> _still(WidgetTester tester, NamaaStyle s) async {}

/// The parts that frame a page or open above it.
final Map<String, Scene> scenes = {
  'page': (page: _page, open: _still),
  'page scrolled': (
    page: _page,
    open: (tester, s) async {
      await tester.drag(find.text('Row 1'), const Offset(0, -200));
    },
  ),
  'dock open': (
    page: _page,
    open: (tester, s) async {
      final plus = find.byIcon(PhosphorIconsLight.plus);
      if (tester.any(plus)) await tester.tap(plus.first);
    },
  ),
  'sheet': (
    page: _page,
    open: (tester, s) async {
      showNamaaSheet<void>(
        _spot.currentContext!,
        title: 'Sheet',
        builder: (_) => const Text('Words'),
        footer: (_) =>
            NamaaButton(label: 'Done', expand: true, onPressed: () {}),
        style: s,
      ).ignore();
    },
  ),
  for (final deletes in [false, true])
    'dialog $deletes': (
      page: _page,
      open: (tester, s) async {
        showNamaaDialog(
          _spot.currentContext!,
          title: 'Sure?',
          description: 'It goes away',
          confirmLabel: 'Yes',
          cancelLabel: 'No',
          deletes: deletes,
          style: s,
        ).ignore();
      },
    ),
  'menu': (
    page: _page,
    open: (tester, s) async {
      openNamaaMenu(_spot.currentContext!, commands, style: s).ignore();
    },
  ),
  'toasts': (
    page: _page,
    open: (tester, s) async {
      for (final kind in NamaaToastKind.values) {
        NamaaToasts.show(
          _spot.currentContext!,
          NamaaToast(kind.name, kind: kind, onUndo: () {}, style: s),
        );
      }
    },
  ),
  'one choice': (
    page: (s) => _page(
      s,
      child: NamaaSelect(
        label: 'One',
        options: options,
        value: 1,
        onChanged: (_) {},
        style: s,
      ),
    ),
    open: (tester, s) => tester.tap(find.text('One').last),
  ),
  'many choices': (
    page: (s) => _page(
      s,
      child: NamaaMultiSelect(
        label: 'Many',
        options: options,
        values: const {1, 2},
        onChanged: (_) {},
        style: s,
      ),
    ),
    open: (tester, s) => tester.tap(find.text('Two').last),
  ),
  'day': (
    page: (s) => _page(
      s,
      child: NamaaDateField(
        label: 'Day',
        value: DateTime(2026, 12, 25),
        today: DateTime(2026, 12, 25),
        onChanged: (_) {},
        style: s,
      ),
    ),
    open: (tester, s) => tester.tap(find.byType(NamaaDateField)),
  ),
  'hour': (
    page: (s) => _page(
      s,
      child: NamaaTimeField(
        label: 'Hour',
        value: const TimeOfDay(hour: 16, minute: 5),
        now: const TimeOfDay(hour: 16, minute: 5),
        onChanged: (_) {},
        style: s,
      ),
    ),
    open: (tester, s) => tester.tap(find.byType(NamaaTimeField)),
  ),
};

/// Shows [scene] open, at rest.
Future<void> showScene(
  WidgetTester tester,
  Scene scene,
  NamaaStyle s, {
  required TargetPlatform platform,
  Brightness brightness = Brightness.light,
  String language = 'ar',
}) async {
  await pumpNamaa(
    tester,
    NamaaToasts(child: scene.page(s)),
    platform: platform,
    brightness: brightness,
    language: language,
    center: false,
    still: true,
  );
  await tester.pump(const Duration(seconds: 1));
  await scene.open(tester, s);
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
