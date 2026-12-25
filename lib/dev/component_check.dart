// Runs the motion of every shared component by itself on the device it is
// opened on, times its frames, and shows the result.
import 'dart:async';
import 'dart:developer' show Timeline;
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/launch_screen.dart';
import 'package:namaa/app/namaa_localizations.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_theme.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_card.dart';
import 'package:namaa/app/widgets/namaa_command_menu.dart';
import 'package:namaa/app/widgets/namaa_date_field.dart';
import 'package:namaa/app/widgets/namaa_dialog.dart';
import 'package:namaa/app/widgets/namaa_dock.dart';
import 'package:namaa/app/widgets/namaa_empty_state.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_page.dart';
import 'package:namaa/app/widgets/namaa_place.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_progress.dart';
import 'package:namaa/app/widgets/namaa_row.dart';
import 'package:namaa/app/widgets/namaa_search_field.dart';
import 'package:namaa/app/widgets/namaa_select.dart';
import 'package:namaa/app/widgets/namaa_sheet.dart';
import 'package:namaa/app/widgets/namaa_shell.dart';
import 'package:namaa/app/widgets/namaa_sidebar.dart';
import 'package:namaa/app/widgets/namaa_tabs.dart';
import 'package:namaa/app/widgets/namaa_tag.dart';
import 'package:namaa/app/widgets/namaa_theme_change.dart';
import 'package:namaa/app/widgets/namaa_time_field.dart';
import 'package:namaa/app/widgets/namaa_toast.dart';
import 'package:namaa/app/widgets/namaa_toggle.dart';
import 'package:namaa/app/widgets/namaa_window.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:window_manager/window_manager.dart';

bool get mobile => switch (defaultTargetPlatform) {
  TargetPlatform.iOS || TargetPlatform.android => true,
  _ => false,
};

/// A test puts its own clock here.
Future<void> Function(int ms) wait = (ms) =>
    Future<void>.delayed(Duration(milliseconds: ms));

final List<String> lines = [];
final List<String> problems = [];
void say(String line) {
  lines.add(line);
  debugPrintSynchronously('PARTS $line');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final shown = FlutterError.onError;
  FlutterError.onError = (details) {
    problems.add('${details.exception}'.split('\n').first);
    shown?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, _) {
    problems.add('$error'.split('\n').first);
    return false;
  };
  final up = Stopwatch()..start();
  await NamaaWindow.start();
  final launched = Completer<void>();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: namaaTheme(Brightness.light),
      localizationsDelegates: namaaLocalizations,
      home: Stack(
        children: [
          const Positioned.fill(child: NamaaGlassWarmUp()),
          LaunchScreen(onDone: launched.complete),
        ],
      ),
    ),
  );
  await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
  final mode = kReleaseMode
      ? 'release'
      : kProfileMode
      ? 'profile'
      : 'debug';
  say('${Platform.operatingSystem} $mode ${Platform.operatingSystemVersion}');
  say('first picture ${up.elapsedMilliseconds} ms after main');
  await launched.future;
  runApp(CheckApp(key: app));
  await wait(1500);
  try {
    for (final full in mobile ? [false] : [false, true]) {
      if (full) {
        await windowManager.maximize();
        await wait(900);
      }
      await run();
    }
  } catch (error, stack) {
    say('BROKE $error');
    say('$stack'.split('\n').take(4).join(' '));
  }
  say('problems: ${problems.length}');
  problems.toSet().take(10).forEach((p) => say('PROBLEM $p'));
  say('END');
  if (Platform.environment['CHECK_EXIT'] != null) exit(0);
  runApp(const _Results());
}

final page = GlobalKey();
final app = GlobalKey<CheckAppState>();
int missed = 0;

Element? find(Element from, bool Function(Widget) test) {
  if (test(from.widget)) return from;
  Element? found;
  from.visitChildren((child) => found ??= find(child, test));
  return found;
}

Element? on(bool Function(Widget) test) =>
    find(WidgetsBinding.instance.rootElement!, test);

/// The last one is the one above the others.
Element? top(bool Function(Widget) test) {
  Element? last;
  void walk(Element element) {
    if (test(element.widget)) last = element;
    element.visitChildren(walk);
  }

  walk(WidgetsBinding.instance.rootElement!);
  return last;
}

bool _says(Widget w, String t) => w is RichText && w.text.toPlainText() == t;
Element? text(String t) => on((w) => _says(w, t));
Element? topText(String t) => top((w) => _says(w, t));

Offset at(Element element) {
  final box = element.renderObject! as RenderBox;
  return box.localToGlobal(box.size.center(Offset.zero));
}

int _pointer = 1000;
PointerDeviceKind get _kind =>
    mobile ? PointerDeviceKind.touch : PointerDeviceKind.mouse;
void _send(PointerEvent event) =>
    GestureBinding.instance.handlePointerEvent(event);

void hover(Offset to) {
  if (mobile) return;
  _send(PointerHoverEvent(device: 77, kind: _kind, position: to));
}

Future<void> tap(
  Element? element, {
  int buttons = kPrimaryButton,
  int hold = 60,
}) async {
  if (element == null) {
    missed++;
    return;
  }
  final point = at(element);
  final id = _pointer++;
  hover(point);
  await wait(30);
  _send(
    PointerDownEvent(
      pointer: id,
      device: 77,
      kind: _kind,
      position: point,
      buttons: buttons,
    ),
  );
  await wait(hold);
  _send(PointerUpEvent(pointer: id, device: 77, kind: _kind, position: point));
}

/// A finger that moves [by] in [steps] frames.
Future<void> swipe(Offset from, Offset by, {int steps = 12}) async {
  final id = _pointer++;
  var time = Duration(microseconds: Timeline.now);
  _send(
    PointerDownEvent(timeStamp: time, pointer: id, device: 78, position: from),
  );
  final step = by / steps.toDouble();
  for (var i = 1; i <= steps; i++) {
    await wait(12);
    time += const Duration(milliseconds: 12);
    _send(
      PointerMoveEvent(
        timeStamp: time,
        pointer: id,
        device: 78,
        position: from + step * i.toDouble(),
        delta: step,
      ),
    );
  }
  _send(
    PointerUpEvent(
      timeStamp: time,
      pointer: id,
      device: 78,
      position: from + by,
    ),
  );
}

ScrollController _scroll() {
  final view = find(
    on((w) => w is NamaaPage)!,
    (w) =>
        w is SingleChildScrollView && w.controller != null ||
        w is CustomScrollView && w.controller != null,
  )!.widget;
  return view is SingleChildScrollView
      ? view.controller!
      : (view as CustomScrollView).controller!;
}

Future<void> run() async {
  final frames = <FrameTiming>[];
  void add(List<FrameTiming> timings) => frames.addAll(timings);
  SchedulerBinding.instance.addTimingsCallback(add);
  final parts = <(String, int, int)>[];
  var rate = 0.0;

  Future<void> part(
    String name,
    Future<void> Function(int i) once, {
    int times = 4,
    Element? Function()? show,
  }) async {
    missed = 0;
    final shown = show?.call();
    if (show != null && shown == null) missed++;
    if (shown != null) {
      await Scrollable.ensureVisible(shown, alignment: 0.4);
    }
    await wait(350);
    final from = Timeline.now;
    for (var i = 0; i < times; i++) {
      await once(i);
      final now = PlatformDispatcher.instance.views.first.display.refreshRate;
      if (now > rate) rate = now;
    }
    parts.add((missed > 0 ? '$name MISSED $missed' : name, from, Timeline.now));
  }

  final s = app.currentState!;
  BuildContext c() => page.currentContext!;
  Future<void> back() async {
    unawaited(Navigator.of(c(), rootNavigator: true).maybePop());
    await wait(450);
  }

  void leave() => FocusManager.instance.primaryFocus?.unfocus();
  const away = Offset(700, 5);
  final view = PlatformDispatcher.instance.views.first;
  final size = view.physicalSize / view.devicePixelRatio;

  Future<void> scrolls(int i) async {
    if (mobile) {
      await swipe(
        Offset(size.width / 2, size.height * (i.isEven ? 0.7 : 0.35)),
        Offset(0, i.isEven ? -260 : 260),
      );
      await wait(1200);
    } else {
      unawaited(
        _scroll().animateTo(
          i.isEven ? 900 : 0,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOut,
        ),
      );
      await wait(950);
    }
  }

  /// Nothing of ours is on the screen, so what is late here is the device.
  Future<void> plain(String name) async {
    final list = ScrollController();
    final route = PageRouteBuilder<void>(
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (_, _, _) => _Plain(list),
    );
    unawaited(Navigator.of(c(), rootNavigator: true).push(route));
    await wait(600);
    await part(name, (i) async {
      unawaited(
        list.animateTo(
          i.isEven ? 900 : 0,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOut,
        ),
      );
      await wait(950);
    });
    Navigator.of(c(), rootNavigator: true).pop();
    await wait(400);
    list.dispose();
  }

  s.set(() => s.place = 0);
  await wait(400);
  await plain('plain Flutter');
  _scroll().jumpTo(0);
  hover(away);
  await part('idle', (_) => wait(1500), times: 2);
  await part('first scroll', scrolls);
  await part('scroll', scrolls);
  _scroll().jumpTo(0);
  await part('button press', (_) async {
    await tap(text('زرار'));
    await wait(250);
  }, show: () => text('زرار'));
  await part('button busy, done', (_) async {
    s.own(() => s.status = NamaaButtonStatus.busy);
    await wait(700);
    s.own(() => s.status = NamaaButtonStatus.done);
    await wait(500);
    s.own(() => s.status = NamaaButtonStatus.idle);
    await wait(300);
  }, times: 2);
  if (!mobile) {
    await part('tip', (_) async {
      hover(at(on((w) => w is NamaaIconButton && w.label == 'نجمة')!));
      await wait(700);
      hover(away);
      await wait(250);
    });
  }
  for (final (name, label) in [('switch', 'مفتاح'), ('check', 'علامة')]) {
    await part(name, (_) async {
      await tap(text(label));
      await wait(350);
    }, show: () => text(label));
  }
  await part('radio', (i) async {
    await tap(text(i.isEven ? 'تاني' : 'أول'));
    await wait(350);
  }, show: () => text('أول'));
  await part('tabs and content', (i) async {
    await tap(text(i.isEven ? 'تبويب 2' : 'تبويب 1'));
    await wait(450);
  }, show: () => text('تبويب 1'));
  await part('tag', (_) async {
    s.own(() => s.tagged = !s.tagged);
    await wait(350);
  }, show: () => text('تصنيف'));
  await part('card choice', (_) async {
    await tap(text('كارت 1'));
    await wait(350);
  }, show: () => text('كارت 1'));
  await part('card loading', (_) async {
    s.own(() => s.loading = !s.loading);
    await wait(900);
  }, times: 2);
  await part('progress', (i) async {
    s.own(() => s.part = i.isEven ? .9 : .2);
    await wait(700);
  }, show: () => on((w) => w is NamaaProgressLine));
  await part('typing', (i) async {
    s.words.text = '';
    for (var k = 0; k < 14; k++) {
      s.words.text += 'ك';
      await wait(35);
    }
  }, show: () => on((w) => w is NamaaField));
  await part('one choice', (_) async {
    await tap(on((w) => w is NamaaSelect<int>));
    await wait(600);
    await tap(topText('خيار 2'));
    await wait(800);
  }, show: () => on((w) => w is NamaaSelect<int>));
  await part('many choices', (_) async {
    await tap(on((w) => w is NamaaMultiSelect<int>));
    await wait(600);
    await tap(topText('خيار 3'));
    await wait(900);
    if (mobile) {
      await back();
    } else {
      leave();
      await wait(450);
    }
  }, show: () => on((w) => w is NamaaMultiSelect<int>));
  await part('date', (_) async {
    await tap(on((w) => w is NamaaDateField));
    await wait(600);
    if (mobile) {
      await back();
    } else {
      hover(away);
      leave();
      await wait(450);
    }
  }, show: () => on((w) => w is NamaaDateField));
  await part('time', (_) async {
    await tap(on((w) => w is NamaaTimeField));
    await wait(600);
    if (mobile) {
      final wheel = top((w) => w is ListWheelScrollView);
      if (wheel == null) missed++;
      if (wheel != null) await swipe(at(wheel), const Offset(0, -90));
      await wait(700);
      await back();
    } else {
      leave();
      await wait(450);
    }
  }, show: () => on((w) => w is NamaaTimeField));
  _scroll().jumpTo(0);
  await part('search', (i) async {
    if (!mobile) await tap(on((w) => w is NamaaSearchField));
    await wait(200);
    s.own(() => s.found = true);
    await wait(400);
    for (var k = 0; k < 6; k++) {
      s.own(() => s.hits = 6 - k % 4);
      await wait(60);
    }
    s.own(() => s.found = false);
    leave();
    await wait(300);
  });
  await part('row done', (_) async {
    s.own(() => s.done = !s.done);
    await wait(500);
  }, show: () => text('سطر 1'));
  if (mobile) {
    await part('row swipe', (i) async {
      await swipe(at(text('سطر 3')!), Offset(i.isEven ? 150 : -150, 0));
      await wait(500);
    }, show: () => text('سطر 3'));
  } else {
    await part('hover rows', (i) async {
      for (var r = 0; r < 5; r++) {
        hover(at(text('سطر $r')!));
        await wait(90);
      }
    }, show: () => text('سطر 2'));
  }
  await part(
    'row delete',
    (_) async {
      if (mobile) {
        await swipe(at(text('سطر 0')!), const Offset(150, 0));
        await wait(400);
      } else {
        hover(at(text('سطر 0')!));
        await wait(200);
      }
      await tap(
        find(
          on((w) => w is NamaaRow && w.title == 'سطر 0')!,
          (w) => mobile
              ? _says(w, 'حذف')
              : w is Semantics && w.properties.label == 'حذف',
        ),
      );
      await wait(1600);
      s.set(() => s.gone = 0);
      await wait(300);
    },
    times: 2,
    show: () => text('سطر 1'),
  );
  await part('dialog', (_) async {
    unawaited(
      showNamaaDialog(
        c(),
        title: 'تحذفها؟',
        description: 'هتختفي',
        confirmLabel: 'احذف',
        cancelLabel: 'لأ',
        deletes: true,
      ),
    );
    await wait(600);
    await back();
  });
  await part('sheet', (_) async {
    unawaited(
      showNamaaSheet<void>(
        c(),
        title: 'لوحة',
        builder: (_) => const Text('كلام'),
      ),
    );
    await wait(700);
    await back();
  });
  await part('command menu', (_) async {
    await tap(
      text('سطر 2'),
      buttons: mobile ? kPrimaryButton : kSecondaryButton,
      hold: mobile ? 700 : 60,
    );
    await wait(500);
    await back();
  }, show: () => text('سطر 2'));
  await part('toasts', (i) async {
    NamaaToasts.show(
      c(),
      NamaaToast(
        'رسالة $i',
        kind: i.isEven ? NamaaToastKind.success : NamaaToastKind.error,
        onUndo: () {},
      ),
    );
    await wait(600);
  });
  await wait(4500);
  if (mobile) {
    Element? plus() => find(
      on((w) => w is NamaaDock)!,
      (w) => w is NamaaPressable && (w.label == 'ضيف' || w.label == 'اقفل'),
    );
    await part('dock panel', (_) async {
      await tap(plus());
      await wait(700);
      await tap(plus());
      await wait(600);
    });
  } else {
    await part('sidebar fold', (_) async {
      await tap(
        find(on((w) => w is NamaaSidebar)!, (w) => w is NamaaIconButton),
      );
      await wait(550);
    });
  }
  await part('change place', (i) async {
    await tap(text(i.isEven ? 'مكان 1' : 'مكان 2'));
    await wait(700);
  });
  await part('long list', scrolls);
  s.set(() => s.place = 0);
  await wait(500);
  await part('theme change', (_) async {
    NamaaThemeChange.run(c(), () => s.set(() => s.dark = !s.dark));
    await wait(900);
  });
  s.set(() => s.look = _look);
  await wait(500);
  await part('custom look, scroll', scrolls);
  await plain('plain Flutter again');
  s.set(() => s.look = const NamaaStyle());
  await wait(1300);
  SchedulerBinding.instance.removeTimingsCallback(add);

  if (rate == 0) rate = 60;
  final room = 1000000 / rate;
  say(
    '== ${size.width.round()}x${size.height.round()} '
    'x${view.devicePixelRatio.toStringAsFixed(1)} @${rate.round()}',
  );
  for (final (name, from, end) in parts) {
    final mine = [
      for (final t in frames)
        if (t.timestampInMicroseconds(FramePhase.buildStart) >= from &&
            t.timestampInMicroseconds(FramePhase.buildStart) < end)
          t,
    ];
    String q(Duration Function(FrameTiming) of) {
      if (mine.isEmpty) return '-';
      final all = [for (final t in mine) of(t).inMicroseconds]..sort();
      String p(double part) =>
          (all[((all.length - 1) * part).round()] / 1000).toStringAsFixed(1);
      return '${p(.5)}/${p(.95)}/${p(1)}';
    }

    final late = mine
        .where(
          (t) =>
              t.buildDuration.inMicroseconds > room ||
              t.rasterDuration.inMicroseconds > room,
        )
        .length;
    final count = 'late $late/${mine.length}'.padRight(14);
    say(
      '${name.padRight(20)} $count '
      'build ${q((t) => t.buildDuration).padRight(16)} '
      'draw ${q((t) => t.rasterDuration)}',
    );
  }
}

class _Plain extends StatelessWidget {
  const _Plain(this.list);

  final ScrollController list;

  @override
  Widget build(BuildContext context) => Material(
    child: ListView.builder(
      controller: list,
      itemExtent: 56,
      itemCount: 100,
      itemBuilder: (_, i) => ColoredBox(
        color: i.isEven ? Colors.white : Colors.black12,
        child: Center(child: Text('$i')),
      ),
    ),
  );
}

final _look = NamaaStyle(
  color: const Color(0xFF0E5A43),
  accent: const Color(0xFFFFC94D),
  corners: BorderRadius.circular(10),
);

class CheckApp extends StatefulWidget {
  const CheckApp({super.key});

  @override
  State<CheckApp> createState() => CheckAppState();
}

class CheckAppState extends State<CheckApp> {
  bool dark = false;
  bool loading = false;
  bool found = false;
  bool done = false;
  bool on1 = false;
  bool check = false;
  bool chosen = false;
  bool tagged = false;
  int radio = 0;
  int tab = 0;
  int place = 0;
  int hits = 6;
  int gone = 0;
  int? option;
  Set<int> many = {};
  double part = .2;
  DateTime? day;
  TimeOfDay? time;
  NamaaStyle look = const NamaaStyle();
  NamaaButtonStatus status = NamaaButtonStatus.idle;
  final words = TextEditingController();
  final _tick = ValueNotifier(0);

  void set(VoidCallback change) => setState(change);

  /// Changes one component, as a real screen would.
  void own(VoidCallback change) {
    change();
    _tick.value++;
  }

  Widget _part(Widget Function() build) =>
      ListenableBuilder(listenable: _tick, builder: (_, _) => build());

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: namaaTheme(Brightness.light),
    darkTheme: namaaTheme(Brightness.dark),
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    themeAnimationStyle: AnimationStyle.noAnimation,
    locale: const Locale('ar'),
    supportedLocales: NamaaStrings.supportedLocales,
    localizationsDelegates: namaaLocalizations,
    builder: (context, child) =>
        NamaaThemeChange(child: NamaaToasts(child: child!)),
    home: Scaffold(
      body: NamaaShell(
        groups: [
          NamaaPlaceGroup(
            places: [
              for (var i = 0; i < 4; i++)
                NamaaPlace(
                  id: i,
                  label: 'مكان $i',
                  icon: PhosphorIconsLight.house,
                  activeIcon: PhosphorIconsFill.house,
                  badge: i == 3 ? 5 : 0,
                ),
            ],
          ),
        ],
        current: place,
        onPlace: (i) => setState(() => place = i as int),
        adds: [
          for (final name in ['مهمة', 'فلوس', 'ملاحظة'])
            NamaaAddAction(
              label: name,
              icon: PhosphorIconsLight.star,
              onAdd: () {},
            ),
        ],
        child: KeyedSubtree(key: page, child: place == 0 ? _parts() : _long()),
      ),
    ),
  );

  Widget _long() => NamaaPage(
    key: ValueKey(place),
    title: 'صفحة $place',
    lists: [
      NamaaRowGroup.long(
        title: 'مجموعة',
        count: 1000,
        builder: (_, i) => NamaaRow(
          title: 'سطر طويل $i',
          description: 'وصف صغير',
          done: i == 1,
          onDone: (_) {},
          onTap: () {},
        ),
      ),
    ],
    child: const Text('كلام'),
  );

  List<Widget> _beside(List<Widget> children) => mobile
      ? children
      : [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [for (final child in children) Expanded(child: child)],
          ),
        ];

  Widget _parts() => NamaaPage(
    title: 'الكومبوننتس',
    search: _part(
      () => NamaaSearchField(
        hint: 'دوّر',
        onChanged: (_) {},
        results: [
          if (found)
            for (var i = 0; i < hits; i++)
              NamaaSearchResult(label: 'نتيجة $i', onChosen: () {}),
        ],
      ),
    ),
    actions: [
      NamaaPageAction(
        icon: PhosphorIconsLight.bell,
        label: 'تنبيه',
        onPressed: () {},
      ),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            NamaaButton(label: 'زرار', style: look, onPressed: () {}),
            _part(
              () => NamaaButton(
                label: 'يحفظ',
                work: NamaaWork.save,
                status: status,
                onPressed: () {},
              ),
            ),
            NamaaIconButton(
              icon: const NamaaIcon(PhosphorIconsLight.star),
              label: 'نجمة',
              onPressed: () {},
            ),
            NamaaMoreButton(
              commands: [NamaaCommand(label: 'تعديل', onRun: () {})],
            ),
            _part(() => NamaaProgressRing(value: part, small: true)),
          ],
        ),
        ..._beside([
          _part(
            () => NamaaSelect<int>(
              label: 'التصنيف',
              placeholder: 'اختار',
              options: _options,
              value: option,
              onChanged: (v) => own(() => option = v),
            ),
          ),
          _part(
            () => NamaaMultiSelect<int>(
              label: 'أكتر من واحد',
              placeholder: 'اختار',
              options: _options,
              values: many,
              onChanged: (v) => own(() => many = v),
            ),
          ),
          _part(
            () => NamaaDateField(
              label: 'التاريخ',
              placeholder: 'اليوم',
              value: day,
              onChanged: (v) => own(() => day = v),
            ),
          ),
        ]),
        ..._beside([
          _part(
            () => NamaaTimeField(
              label: 'الوقت',
              placeholder: 'الساعة',
              value: time,
              onChanged: (v) => own(() => time = v),
            ),
          ),
          NamaaField(label: 'اسم', controller: words),
        ]),
        ..._beside([
          _part(
            () => NamaaToggle(
              label: 'مفتاح',
              value: on1,
              onChanged: (v) => own(() => on1 = v),
            ),
          ),
          _part(
            () => NamaaToggle(
              kind: NamaaToggleKind.check,
              label: 'علامة',
              value: check,
              onChanged: (v) => own(() => check = v),
            ),
          ),
        ]),
        _part(
          () => NamaaRadioGroup<int>(
            options: const [
              NamaaRadioOption(value: 0, label: 'أول'),
              NamaaRadioOption(value: 1, label: 'تاني'),
            ],
            value: radio,
            onChanged: (v) => own(() => radio = v),
          ),
        ),
        _part(
          () => NamaaTabs(
            tabs: const [
              NamaaTab('تبويب 1'),
              NamaaTab('تبويب 2'),
              NamaaTab('تبويب 3'),
            ],
            selected: tab,
            onChanged: (i) => own(() => tab = i),
          ),
        ),
        _part(
          () => NamaaTabContent(
            selected: tab,
            child: Text('محتوى $tab', key: ValueKey(tab)),
          ),
        ),
        _part(
          () => NamaaTags(
            children: [
              NamaaTag('تصنيف', selected: tagged),
              const NamaaTag('كلام'),
            ],
          ),
        ),
        _part(() => NamaaProgressLine(label: 'مية', value: part)),
        _part(() => NamaaProgressBar(value: part)),
        NamaaCards(
          children: [
            _part(
              () => NamaaCard(
                title: 'كارت 1',
                description: 'وصف',
                style: look,
                selected: chosen,
                onTap: () => own(() => chosen = !chosen),
              ),
            ),
            _part(
              () => NamaaCard(
                title: 'كارت 2',
                description: 'وصف',
                loading: loading,
              ),
            ),
          ],
        ),
        NamaaRowGroup(
          title: 'مجموعة',
          style: look,
          children: [
            for (var i = 0; i < 20; i++)
              NamaaCommandMenu(
                key: ValueKey(i == 0 ? 'first $gone' : i),
                commands: [
                  NamaaCommand(label: 'تعديل', onRun: () {}),
                  NamaaCommand(label: 'حذف', deletes: true, onRun: () {}),
                ],
                child: _part(
                  () => NamaaRow(
                    title: 'سطر $i',
                    description: 'وصف صغير',
                    done: i == 1 && done,
                    onDone: (_) {},
                    onTap: () {},
                    actions: [
                      NamaaRowAction.edit(onPressed: () {}),
                      NamaaRowAction.delete(onPressed: () => own(() => gone++)),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const NamaaEmptyState(
          icon: NamaaIcon(PhosphorIconsLight.star),
          title: 'فاضي',
          description: 'مفيش حاجة',
        ),
      ],
    ),
  );
}

const _options = [
  NamaaOption(value: 1, label: 'خيار 1'),
  NamaaOption(value: 2, label: 'خيار 2'),
  NamaaOption(value: 3, label: 'خيار 3'),
  NamaaOption(value: 4, label: 'خيار 4'),
];

class _Results extends StatelessWidget {
  const _Results();

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: namaaTheme(Brightness.light),
    home: Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'القياس خلص. صوّر الشاشة وابعتها.',
                textDirection: TextDirection.rtl,
              ),
              for (final line in lines)
                Text(
                  line,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 9, height: 1.35),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
