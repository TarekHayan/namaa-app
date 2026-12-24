import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/app_icon.dart';
import 'package:namaa/app/namaa_localizations.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_theme.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_place.dart';
import 'package:namaa/app/widgets/namaa_shell.dart';
import 'package:namaa/app/widgets/namaa_theme_change.dart';
import 'package:namaa/app/widgets/namaa_toast.dart';
import 'package:namaa/app/widgets/namaa_window.dart';
import 'package:namaa/dev/trial/trial_data.dart';
import 'package:namaa/dev/trial/trial_form.dart';
import 'package:namaa/dev/trial/trial_frames.dart';
import 'package:namaa/dev/trial/trial_parts.dart';
import 'package:namaa/dev/trial/trial_settings.dart';
import 'package:namaa/dev/trial/trial_tasks.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// A small app to try the shared elements by hand on every device:
/// `flutter run -t lib/dev/trial/trial_app.dart`.
///
/// It follows the working page "نماء: نسخة تجربة" that the owner liked in
/// Claude Design. Its screens are not approved designs and nothing is saved.
/// The app itself never imports it.
///
/// The device picks the design: each is tried on its own device.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NamaaWindow.start();
  runApp(TrialApp(look: TrialLook(icon: await currentAppIcon())));
}

class TrialApp extends StatefulWidget {
  const TrialApp({
    super.key,
    this.platform,
    this.look = const TrialLook(),
    this.today,
  });

  /// For tests: the design of another device.
  final TargetPlatform? platform;
  final TrialLook look;
  final DateTime? today;

  @override
  State<TrialApp> createState() => TrialAppState();
}

class TrialAppState extends State<TrialApp> implements TrialNav {
  late final TrialData data = TrialData(today: widget.today);
  late TrialLook _look = widget.look;
  final TextEditingController _search = TextEditingController();
  String _place = 'today';

  /// The icon that the device shows now, and in which mode. Phones pick the
  /// mode by themselves.
  late (AppIconColor, bool)? _icon = iconBelongsToDevice
      ? (_look.icon, false)
      : null;

  /// What is open above the place, the lowest first.
  int? _task;
  Widget? _page;
  TaskForm? _form;

  @override
  Future<bool> Function()? guard;

  @override
  int? get editing => _form?.start.id;

  @override
  void dispose() {
    data.dispose();
    _search.dispose();
    super.dispose();
  }

  /// Changes what is on the screen, if nothing unsaved keeps it.
  Future<void> _move(VoidCallback change) async {
    final leaves = await guard?.call() ?? true;
    if (!leaves || !mounted) return;
    setState(() {
      guard = null;
      _form = null;
      change();
    });
  }

  @override
  Future<void> go(String place) => _move(() {
    _place = place;
    _task = null;
    _page = null;
    _search.clear();
  });

  @override
  Future<void> openTask(Task task) => _move(() => _task = task.id);

  @override
  Future<void> openForm([Task start = const Task()]) =>
      _move(() => _form = TaskForm(key: UniqueKey(), start: start));

  @override
  Future<void> open(Widget page) =>
      _move(() => _page = KeyedSubtree(key: UniqueKey(), child: page));

  @override
  Future<void> back() {
    final inForm = _form != null;
    return _move(() {
      if (inForm) return;
      _page != null ? _page = null : _task = null;
    });
  }

  void _showIcon(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final icon = (_look.icon, dark && !iconBelongsToDevice);
    if (icon == _icon) return;
    _icon = icon;
    setAppIcon(icon.$1, dark: icon.$2);
  }

  ThemeData _theme(Brightness brightness) =>
      namaaTheme(brightness).copyWith(platform: widget.platform);

  @override
  Widget build(BuildContext context) => TrialScope(
    data: data,
    look: _look,
    setLook: (look) => setState(() => _look = look),
    nav: this,
    child: MaterialApp(
      title: 'Namaa',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: _look.mode,
      themeAnimationStyle: AnimationStyle.noAnimation,
      locale: Locale(_look.english ? 'en' : 'ar'),
      supportedLocales: NamaaStrings.supportedLocales,
      localizationsDelegates: namaaLocalizations,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: _look.textSize == 1
                ? null
                : TextScaler.linear(_look.textSize),
            disableAnimations: _look.reduceMotion || media.disableAnimations,
          ),
          child: NamaaEffects(
            solidGlass: _look.solidGlass,
            haptics: _look.haptics,
            child: TrialFrames(
              child: NamaaThemeChange(child: NamaaToasts(child: child!)),
            ),
          ),
        );
      },
      home: PopScope(
        canPop: _form == null && _page == null && _task == null,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) back();
        },
        child: Scaffold(body: Builder(builder: _shell)),
      ),
    ),
  );

  Widget _shell(BuildContext context) {
    _showIcon(context);
    final mobile = NamaaDevice.isMobile(context);
    final tasks = TrialScope.data(context);
    final main = [
      NamaaPlace(
        id: 'today',
        label: tr(context, 'النهارده', 'Today'),
        icon: PhosphorIconsLight.house,
        activeIcon: PhosphorIconsFill.house,
        motion: NamaaActionIcons.house,
        badge: tasks.leftToday,
      ),
      NamaaPlace(
        id: 'tasks',
        label: tr(context, 'المهام', 'Tasks'),
        icon: PhosphorIconsLight.listChecks,
        activeIcon: PhosphorIconsFill.listChecks,
      ),
    ];
    final lists = [
      NamaaPlace(
        id: 'pinned',
        label: tr(context, 'المثبّت', 'Pinned'),
        icon: PhosphorIconsLight.pushPin,
        activeIcon: PhosphorIconsFill.pushPin,
      ),
      NamaaPlace(
        id: 'done',
        label: tr(context, 'اللي خلص', 'Completed'),
        icon: PhosphorIconsLight.checkCircle,
        activeIcon: PhosphorIconsFill.checkCircle,
      ),
    ];
    final settings = NamaaPlace(
      id: 'settings',
      label: NamaaStrings.of(context).settings,
      icon: PhosphorIconsLight.gear,
      activeIcon: PhosphorIconsFill.gear,
    );
    final task = mobile && _task != null ? tasks.find(_task!) : null;
    return NamaaShell(
      current: _place,
      onPlace: (id) => go(id as String),
      hidesDock: _form != null || _page != null,
      groups: mobile
          // The first four are in the bar, the others in the panel.
          ? [
              NamaaPlaceGroup(
                places: [
                  ...main,
                  NamaaPlace(
                    id: 'search',
                    label: tr(context, 'البحث', 'Search'),
                    icon: PhosphorIconsLight.magnifyingGlass,
                    activeIcon: PhosphorIconsFill.magnifyingGlass,
                    motion: NamaaActionIcons.search,
                  ),
                  settings,
                  ...lists,
                ],
              ),
            ]
          : [
              NamaaPlaceGroup(places: main),
              NamaaPlaceGroup(
                title: tr(context, 'قوايم', 'Lists'),
                places: lists,
              ),
            ],
      last: mobile ? null : settings,
      adds: [
        NamaaAddAction(
          label: tr(context, 'مهمة', 'Task'),
          icon: PhosphorIconsLight.note,
          onAdd: openForm,
        ),
        NamaaAddAction(
          label: tr(context, 'موعد', 'Appointment'),
          icon: PhosphorIconsLight.calendarBlank,
          onAdd: () => openForm(Task(day: tasks.today, remind: true)),
        ),
        NamaaAddAction(
          label: tr(context, 'متكررة', 'Repeating'),
          icon: PhosphorIconsLight.repeat,
          onAdd: () => openForm(Task(day: tasks.today, repeat: Repeat.daily)),
        ),
      ],
      child: _SamePlace(
        onPressed: () {
          if (_form != null || _page != null || _task != null) go(_place);
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            // It stays below on mobile, so going back finds it as it was.
            if (mobile || _page == null)
              _Below(
                key: const ValueKey('place'),
                covered:
                    _page != null || mobile && (task != null || _form != null),
                child: _placePage(mobile),
              ),
            if (_page != null) TrialEntering(deeper: true, child: _page!),
            if (task != null)
              _Below(
                key: ValueKey(task.id),
                covered: _form != null,
                child: TrialEntering(deeper: true, child: TaskPage(task)),
              ),
            if (mobile && _form != null)
              TrialEntering(key: _form!.key, deeper: true, child: _form!),
          ],
        ),
      ),
    );
  }

  Widget _placePage(bool mobile) => TrialEntering(
    key: ValueKey(_place),
    child: _place == 'settings'
        ? TrialSettings(search: _search, aside: mobile ? null : _form)
        : TaskPlace(
            place: _place,
            search: _search,
            aside: mobile ? null : _form,
          ),
  );
}

/// A page that waits, out of sight, under another one.
class _Below extends StatelessWidget {
  const _Below({super.key, required this.covered, required this.child});

  final bool covered;
  final Widget child;

  @override
  Widget build(BuildContext context) => Offstage(
    offstage: covered,
    child: TickerMode(
      enabled: !covered,
      child: ExcludeFocus(excluding: covered, child: child),
    ),
  );
}

/// Hears a press on the place where the user already is.
class _SamePlace extends StatefulWidget {
  const _SamePlace({required this.onPressed, required this.child});

  final VoidCallback onPressed;
  final Widget child;

  @override
  State<_SamePlace> createState() => _SamePlaceState();
}

class _SamePlaceState extends State<_SamePlace> {
  Listenable? _pressed;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pressed?.removeListener(_run);
    _pressed = NamaaShell.samePlaceOf(context)?..addListener(_run);
  }

  @override
  void dispose() {
    _pressed?.removeListener(_run);
    super.dispose();
  }

  void _run() => widget.onPressed();

  @override
  Widget build(BuildContext context) => widget.child;
}
