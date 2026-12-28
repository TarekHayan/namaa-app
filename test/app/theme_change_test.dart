import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/namaa_localizations.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_theme.dart';
import 'package:namaa/app/widgets/namaa_page.dart';
import 'package:namaa/app/widgets/namaa_shell.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/app/widgets/namaa_theme_change.dart';

final _page = GlobalKey();
final _card = GlobalKey();

class _App extends StatefulWidget {
  const _App({
    super.key,
    this.still = false,
    this.mode = ThemeMode.system,
    this.page,
  });

  final bool still;
  final Widget? page;
  final ThemeMode mode;

  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  late ThemeMode mode = widget.mode;

  @override
  Widget build(BuildContext context) => MaterialApp(
    localizationsDelegates: namaaLocalizations,
    theme: namaaTheme(Brightness.light),
    darkTheme: namaaTheme(Brightness.dark),
    themeMode: mode,
    themeAnimationStyle: AnimationStyle.noAnimation,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: widget.still),
      child: NamaaThemeChange(child: child!),
    ),
    home: Scaffold(
      body:
          widget.page ??
          Center(
            child: Column(
              children: [
                SizedBox(key: _page, width: 40, height: 40),
                Builder(
                  builder: (context) => NamaaSurface(
                    key: _card,
                    color: NamaaColors.of(context).card,
                    child: const SizedBox.square(dimension: 40),
                  ),
                ),
              ],
            ),
          ),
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
    // A card does not fade inside the circle.
    expect(find.byKey(_card), paints..rrect(color: NamaaColors.dark.card));
    expect(_covers(tester), 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(_covers(tester), 1);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump();
    expect(_covers(tester), 0);
  });

  testWidgets('no words are built again while they spread', (tester) async {
    final app = GlobalKey<_AppState>();
    await tester.pumpWidget(
      _App(
        key: app,
        mode: ThemeMode.light,
        page: NamaaShell(
          groups: const [],
          current: 0,
          onPlace: (_) {},
          child: NamaaPage(
            title: 'Page',
            child: Text('Words', key: _page),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    change(tester, ThemeMode.dark);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    final built = <Widget>[];
    debugOnRebuildDirtyWidget = (element, _) => built.add(element.widget);
    await tester.pump(const Duration(milliseconds: 16));
    debugOnRebuildDirtyWidget = null;
    expect(built.whereType<Text>(), isEmpty);
    await tester.pumpAndSettle();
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
