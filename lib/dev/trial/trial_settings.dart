import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/app_icon.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_dialog.dart';
import 'package:namaa/app/widgets/namaa_empty_state.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_page.dart';
import 'package:namaa/app/widgets/namaa_row.dart';
import 'package:namaa/app/widgets/namaa_theme_change.dart';
import 'package:namaa/app/widgets/namaa_toast.dart';
import 'package:namaa/dev/trial/trial_data.dart';
import 'package:namaa/dev/trial/trial_frames.dart';
import 'package:namaa/dev/trial/trial_parts.dart';
import 'package:namaa/dev/trial/trial_tasks.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

class TrialSettings extends StatelessWidget {
  const TrialSettings({super.key, required this.search, this.aside});

  final TextEditingController search;

  /// The form, on desktop.
  final Widget? aside;

  Future<void> _reset(BuildContext context) async {
    final yes = await showNamaaDialog(
      context,
      title: tr(context, 'ترجّع المهام زي الأول؟', 'Reset the tasks?'),
      description: tr(
        context,
        'المهام اللي ضفتها هتتمسح، وترجع الأمثلة.',
        'The tasks you added go, and the examples come back.',
      ),
      confirmLabel: tr(context, 'رجّعها', 'Reset'),
      cancelLabel: tr(context, 'لأ', 'No'),
    );
    if (!yes || !context.mounted) return;
    TrialScope.data(context).reset();
    NamaaToasts.show(
      context,
      NamaaToast(
        tr(context, 'المهام رجعت زي الأول', 'Tasks were reset'),
        icon: const NamaaIcon(PhosphorIconsLight.clockCounterClockwise),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: search,
    builder: (context, _) {
      final mobile = NamaaDevice.isMobile(context);
      final asks = !mobile && search.text.trim().isNotEmpty;
      final found = asks
          ? searchTasks(context, search.text)
          : const <TaskGroup>[];
      return NamaaPage(
        title: asks
            ? tr(context, 'البحث', 'Search')
            : NamaaStrings.of(context).settings,
        reading: true,
        search: mobile
            ? null
            : TaskSearch(search, nothing: asks && found.isEmpty),
        aside: aside,
        child: !asks
            ? _settings(context)
            : found.isNotEmpty
            ? TaskList(found)
            : NamaaEmptyState(
                icon: const NamaaIcon(PhosphorIconsLight.magnifyingGlass),
                title: tr(
                  context,
                  'مفيش مهمة بالاسم ده',
                  'No task by this name',
                ),
                description: tr(context, 'جرّب كلمة تانية', 'Try another word'),
              ),
      );
    },
  );

  Widget _settings(BuildContext context) {
    final scope = TrialScope.of(context);
    final look = scope.look;
    final set = scope.setLook;
    final data = TrialScope.data(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NamaaRowGroup(
          children: [
            NamaaRow(
              title: tr(context, 'الحساب', 'Account'),
              description: tr(
                context,
                'الاسم والبريد وكلمة السر',
                'Name, email and password',
              ),
              icon: const NamaaIcon(PhosphorIconsLight.user),
              onTap: () => TrialScope.nav(context).open(const AccountEditor()),
            ),
          ],
        ),
        NamaaRowGroup(
          title: tr(context, 'الشكل', 'Appearance'),
          children: [
            for (final (mode, motion, words) in const [
              (ThemeMode.system, null, Words('زي الجهاز', 'System')),
              (ThemeMode.light, NamaaActionIcons.sun, Words('فاتح', 'Light')),
              (ThemeMode.dark, NamaaActionIcons.moon, Words('غامق', 'Dark')),
            ])
              Builder(
                builder: (row) => NamaaRow(
                  title: words.of(context),
                  icon: motion == null
                      ? const NamaaIcon(PhosphorIconsLight.circleHalf)
                      : NamaaActionIcon(
                          motion,
                          play: look.mode == mode,
                          active: look.mode == mode,
                        ),
                  selected: look.mode == mode,
                  onTap: () => NamaaThemeChange.run(
                    row,
                    () => set(look.copyWith(mode: mode)),
                  ),
                ),
              ),
          ],
        ),
        NamaaRowGroup(
          title: tr(context, 'لون الأيقونة', 'Icon color'),
          children: [
            for (final icon in AppIconColor.values)
              NamaaRow(
                title: _iconName(context, icon),
                icon: ClipOval(
                  child: Image.asset(
                    icon.image(dark: dark),
                    excludeFromSemantics: true,
                  ),
                ),
                selected: look.icon == icon,
                onTap: () => set(look.copyWith(icon: icon)),
              ),
          ],
        ),
        NamaaRowGroup(
          title: tr(context, 'اللغة', 'Language'),
          children: [
            for (final english in const [false, true])
              NamaaRow(
                title: english ? 'English' : 'العربية',
                icon: const NamaaIcon(PhosphorIconsLight.translate),
                selected: look.english == english,
                onTap: () => set(look.copyWith(english: english)),
              ),
          ],
        ),
        NamaaRowGroup(
          title: tr(context, 'حجم الخط', 'Text size'),
          children: [
            for (final (size, words) in const [
              (1.0, Words('عادي', 'Normal')),
              (1.3, Words('كبير', 'Big')),
              (2.0, Words('أكبر', 'Bigger')),
            ])
              NamaaRow(
                title: words.of(context),
                icon: const NamaaIcon(PhosphorIconsLight.textAa),
                selected: look.textSize == size,
                onTap: () => set(look.copyWith(textSize: size)),
              ),
          ],
        ),
        NamaaRowGroup(
          title: tr(context, 'الراحة', 'Comfort'),
          children: [
            NamaaRow(
              title: tr(context, 'تقليل الحركة', 'Reduce motion'),
              icon: const NamaaIcon(PhosphorIconsLight.wind),
              toggled: look.reduceMotion,
              onToggled: (v) => set(look.copyWith(reduceMotion: v)),
            ),
            NamaaRow(
              title: tr(context, 'زجاج مش شفاف', 'Solid glass'),
              icon: const NamaaIcon(PhosphorIconsLight.dropHalf),
              toggled: look.solidGlass,
              onToggled: (v) => set(look.copyWith(solidGlass: v)),
            ),
            if (NamaaDevice.isMobile(context))
              NamaaRow(
                title: tr(context, 'الهزات', 'Vibration'),
                icon: const NamaaIcon(PhosphorIconsLight.vibrate),
                toggled: look.haptics,
                onToggled: (v) => set(look.copyWith(haptics: v)),
              ),
          ],
        ),
        NamaaRowGroup(
          title: tr(context, 'التجربة', 'The trial'),
          children: [
            const _Smoothness(),
            NamaaRow(
              title: tr(context, 'النت مقطوع', 'No connection'),
              description: tr(context, 'افتح المهام بعدها', 'Then open Tasks'),
              icon: const NamaaIcon(PhosphorIconsLight.cloudSlash),
              toggled: data.offline,
              onToggled: (v) => data.change(() => data.offline = v),
            ),
            NamaaRow(
              title: tr(context, 'امسح كل المهام', 'Clear all tasks'),
              description: tr(
                context,
                'عشان تشوف الشاشات وهي فاضية',
                'To see the empty screens',
              ),
              icon: const NamaaIcon(PhosphorIconsLight.trash),
              onTap: () => removeWithUndo(context, data.tasks),
            ),
            NamaaRow(
              title: tr(context, 'رجّع المهام زي الأول', 'Reset the tasks'),
              icon: const NamaaIcon(PhosphorIconsLight.clockCounterClockwise),
              onTap: () => _reset(context),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: NamaaSpace.s4),
          child: Text(
            tr(
              context,
              'نسخة تجربة لتركيب العناصر مع بعض، مش شكل الشاشات النهائي. '
                  'أسماء الأماكن مؤقتة، والمهام بترجع زي الأول كل ما تفتحها.',
              'A trial of the elements together, not the final screens. The '
                  'names of places are temporary, and the tasks start over '
                  'each time you open it.',
            ),
            style: NamaaText.small.copyWith(
              color: NamaaColors.of(context).text2,
            ),
          ),
        ),
      ],
    );
  }

  static String _iconName(BuildContext context, AppIconColor icon) =>
      switch (icon) {
        AppIconColor.original => tr(context, 'الأصلي', 'Original'),
        AppIconColor.green => tr(context, 'أخضر', 'Green'),
        AppIconColor.blue => tr(context, 'أزرق', 'Blue'),
        AppIconColor.turquoise => tr(context, 'فيروزي', 'Turquoise'),
        AppIconColor.sunset => tr(context, 'غروب', 'Sunset'),
        AppIconColor.burgundy => tr(context, 'خمري', 'Burgundy'),
        AppIconColor.sand => tr(context, 'رملي', 'Sand'),
      };
}

/// Tells how the last scrolls went, and starts over.
class _Smoothness extends StatefulWidget {
  const _Smoothness();

  @override
  State<_Smoothness> createState() => _SmoothnessState();
}

class _SmoothnessState extends State<_Smoothness> {
  FrameSummary? _last;

  void _read() {
    final rate = View.of(context).display.refreshRate;
    setState(() => _last = TrialFrames.log.read(rate > 0 ? rate : 60));
    TrialFrames.log.clear();
  }

  @override
  Widget build(BuildContext context) => NamaaRow(
    title: tr(context, 'قياس السكرول', 'Measure the scroll'),
    description:
        _last?.of(context) ??
        tr(
          context,
          'اعمل سكرول كام مرة، وبعدها دوس هنا',
          'Scroll a few times, then press here',
        ),
    icon: const NamaaIcon(PhosphorIconsLight.gauge),
    onTap: _read,
  );
}

class AccountEditor extends StatefulWidget {
  const AccountEditor({super.key});

  @override
  State<AccountEditor> createState() => _AccountEditorState();
}

class _AccountEditorState extends State<AccountEditor> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  NamaaFieldStatus _checked = NamaaFieldStatus.none;
  int _checks = 0;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool _isEmail(String text) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text.trim());

  /// Plays asking a server. Nothing leaves the device.
  Future<void> _check(String text) async {
    final check = ++_checks;
    setState(() => _checked = NamaaFieldStatus.none);
    if (!_isEmail(text)) return;
    setState(() => _checked = NamaaFieldStatus.checking);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (mounted && check == _checks) {
      setState(() => _checked = NamaaFieldStatus.ok);
    }
  }

  @override
  Widget build(BuildContext context) => TrialEditor(
    title: tr(context, 'الحساب', 'Account'),
    saveLabel: tr(context, 'حفظ الحساب', 'Save account'),
    card: false,
    changed: () =>
        _name.text.isNotEmpty ||
        _email.text.isNotEmpty ||
        _password.text.isNotEmpty,
    onSave: () {},
    children: [
      NamaaField(
        label: tr(context, 'الاسم', 'Name'),
        controller: _name,
        validator: (text) => text.trim().isEmpty
            ? tr(
                context,
                'الاسم فاضي. اكتبه الأول',
                'The name is empty. Write it first',
              )
            : null,
      ),
      NamaaField(
        label: tr(context, 'البريد', 'Email'),
        kind: NamaaFieldKind.email,
        controller: _email,
        help: tr(
          context,
          'للتجربة بس، مش هيتبعت لأي حد',
          'Only for trying, it goes nowhere',
        ),
        status: _checked,
        statusText: _checked == NamaaFieldStatus.checking
            ? tr(context, 'بنتأكد منه', 'Checking it')
            : tr(context, 'البريد سليم', 'The email is good'),
        onChanged: _check,
        validator: (text) => _isEmail(text)
            ? null
            : tr(
                context,
                'البريد مش كامل. اكتبه كده: name@mail.com',
                'The email is not complete. Write it like name@mail.com',
              ),
      ),
      NamaaField(
        label: tr(context, 'كلمة السر', 'Password'),
        kind: NamaaFieldKind.password,
        controller: _password,
        validator: (text) => text.length < 8
            ? tr(
                context,
                'قصيرة. خليها 8 حروف أو أكتر',
                'Too short. Make it 8 letters or more',
              )
            : null,
      ),
      NamaaField(
        label: tr(context, 'رقم العضوية', 'Member number'),
        enabled: false,
        help: tr(
          context,
          'بيتحدد لوحده ومش بيتغير',
          'It is given to you and does not change',
        ),
      ),
    ],
  );
}
