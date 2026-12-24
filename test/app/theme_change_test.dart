import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_theme.dart';
import 'package:namaa/app/widgets/namaa_theme_change.dart';

final _page = GlobalKey();

class _App extends StatefulWidget {
  const _App({this.still = false, this.mode = ThemeMode.system});

  final bool still;
  final ThemeMode mode;

  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  late ThemeMode mode = widget.mode;

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: namaaTheme(Brightness.light),
    darkTheme: namaaTheme(Brightness.dark),
    themeMode: mode,
    themeAnimationStyle: AnimationStyle.noAnimation,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: widget.still),
      child: NamaaThemeChange(child: child!),
    ),
    home: Scaffold(
      body: Center(child: SizedBox(key: _page, width: 40, height: 40)),
    ),
  );
}

/// The old colors lie above the page while the new ones spread.
int _covers(WidgetTester tester) => find
    .descendant(
      of: find.byType(NamaaThemeChange),
      matching: find.byWidgetPredicate(
        (w) => w is CustomPaint && '${w.painter}'.contains('_OldColors'),
      ),
    )
    .evaluate()
    .length;

void main() {
  void change(WidgetTester tester, ThemeMode mode) => NamaaThemeChange.run(
    _page.currentContext!,
    () => tester
        .state<_AppState>(find.byType(_App))
        // The state of this test's own app.
        // ignore: invalid_use_of_protected_member
        .setState(() => tester.state<_AppState>(find.byType(_App)).mode = mode),
  );

  Brightness brightness() => Theme.of(_page.currentContext!).brightness;

  testWidgets('the new colors are ready at once and spread for 640 ms', (
    tester,
  ) async {
    await tester.pumpWidget(const _App(mode: ThemeMode.light));
    change(tester, ThemeMode.dark);
    await tester.pump();
    expect(brightness(), Brightness.dark);
    expect(_covers(tester), 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(_covers(tester), 1);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump();
    expect(_covers(tester), 0);
  });

  testWidgets('reduce motion changes them with no spread', (tester) async {
    await tester.pumpWidget(const _App(still: true, mode: ThemeMode.light));
    change(tester, ThemeMode.dark);
    await tester.pump();
    expect(brightness(), Brightness.dark);
    expect(_covers(tester), 0);
  });

  testWidgets('follows the device, unless the app has its own', (tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpWidget(const _App());
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pump();
    expect(brightness(), Brightness.dark);
    expect(_covers(tester), 1);
    await tester.pumpAndSettle();
    expect(_covers(tester), 0);

    change(tester, ThemeMode.dark);
    await tester.pumpAndSettle();
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pump();
    await tester.pump();
    expect(_covers(tester), 0);
  });
}
