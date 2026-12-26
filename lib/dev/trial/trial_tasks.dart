import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_card.dart';
import 'package:namaa/app/widgets/namaa_command_menu.dart';
import 'package:namaa/app/widgets/namaa_dialog.dart';
import 'package:namaa/app/widgets/namaa_empty_state.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_loader.dart';
import 'package:namaa/app/widgets/namaa_page.dart';
import 'package:namaa/app/widgets/namaa_progress.dart';
import 'package:namaa/app/widgets/namaa_row.dart';
import 'package:namaa/app/widgets/namaa_search_field.dart';
import 'package:namaa/app/widgets/namaa_shortcut.dart';
import 'package:namaa/app/widgets/namaa_tabs.dart';
import 'package:namaa/app/widgets/namaa_tag.dart';
import 'package:namaa/app/widgets/namaa_toast.dart';
import 'package:namaa/dev/trial/trial_data.dart';
import 'package:namaa/dev/trial/trial_parts.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// Tasks under one title. [days] says the day of each.
typedef TaskGroup = ({String? title, List<Task> tasks, bool days});

void _mark(BuildContext context, Task task, bool done) {
  final data = TrialScope.data(context);
  data.mark(task, done, still: isStill(context));
  if (done && data.isToday(task) && data.leftToday == 0) {
    NamaaHaptics.success(context);
  }
}

List<NamaaCommand> _commands(BuildContext context, Task task) {
  final data = TrialScope.data(context);
  final nav = TrialScope.nav(context);
  return [
    NamaaCommand(
      label: tr(context, 'تعديل', 'Edit'),
      motion: NamaaActionIcons.pencil,
      shortcut: const NamaaShortcut(LogicalKeyboardKey.keyE),
      onRun: () => nav.openForm(task),
    ),
    NamaaCommand(
      label: task.pinned
          ? tr(context, 'شيل التثبيت', 'Unpin')
          : tr(context, 'ثبّت فوق', 'Pin to top'),
      icon: task.pinned
          ? PhosphorIconsLight.pushPinSlash
          : PhosphorIconsLight.pushPin,
      onRun: () {
        data.update(task.copyWith(pinned: !task.pinned));
        NamaaToasts.show(
          context,
          NamaaToast(
            task.pinned
                ? tr(context, 'اتشالت من المثبّت', 'Unpinned')
                : tr(context, 'اتثبّتت فوق', 'Pinned'),
            icon: NamaaIcon(
              task.pinned
                  ? PhosphorIconsLight.pushPinSlash
                  : PhosphorIconsLight.pushPin,
            ),
          ),
        );
      },
    ),
    NamaaCommand(
      label: tr(context, 'انسخ الاسم', 'Copy the name'),
      icon: PhosphorIconsLight.copySimple,
      onRun: () => copyWords(context, task.title.of(context)),
    ),
    NamaaCommand(
      label: tr(context, 'حذف', 'Delete'),
      motion: NamaaActionIcons.trash,
      shortcut: const NamaaShortcut(LogicalKeyboardKey.delete, command: false),
      deletes: true,
      onRun: () => _askDelete(context, task),
    ),
  ];
}

Future<void> _askDelete(BuildContext context, Task task) async {
  final yes = await showNamaaDialog(
    context,
    title: tr(context, 'تحذف المهمة؟', 'Delete the task?'),
    description: tr(
      context,
      'هتتحذف، وقدامك 6 ثواني ترجّعها.',
      'It goes, and you have 6 seconds to undo it.',
    ),
    confirmLabel: tr(context, 'احذف', 'Delete'),
    cancelLabel: tr(context, 'لأ، سيبها', 'No, keep it'),
    deletes: true,
  );
  if (yes && context.mounted) _delete(context, [task]);
}

void _delete(BuildContext context, List<Task> tasks) {
  final nav = TrialScope.nav(context);
  removeWithUndo(context, tasks);
  if (tasks.any((task) => task.id == nav.editing)) {
    nav
      ..guard = null
      ..back();
  }
}

/// A task that is finished from its check box, and has its commands.
class TaskRow extends StatelessWidget {
  const TaskRow(this.task, {super.key, this.day = false});

  final Task task;

  /// Whether to say its day, where no title says it.
  final bool day;

  @override
  Widget build(BuildContext context) {
    final data = TrialScope.data(context);
    final nav = TrialScope.nav(context);
    final late = day && data.isLate(task);
    final words = [
      if (day && !late) dayName(context, task.day!),
      if (task.time != null) timeName(context, task.time!),
      if (task.repeat != Repeat.never) task.repeat.words.of(context),
      for (final area in Area.values)
        if (task.areas.contains(area)) area.words.of(context),
    ];
    if (words.isEmpty && !late) {
      words.add(tr(context, 'من غير وقت', 'No time'));
    }
    return NamaaCommandMenu(
      commands: _commands(context, task),
      child: NamaaRow(
        title: task.title.of(context),
        warning: late
            ? dayName(context, task.day!) +
                  (words.isEmpty ? '' : comma(context))
            : null,
        description: words.join(comma(context)),
        done: task.done,
        onDone: (done) => data.mark(task, done, still: isStill(context)),
        lastLeft: data.isToday(task) && data.leftToday == 1,
        marks: [
          if (task.pinned) PhosphorIconsLight.pushPin,
          if (task.remind) PhosphorIconsLight.bell,
        ],
        current: nav.editing == task.id,
        onTap: () => NamaaDevice.isMobile(context)
            ? nav.openTask(task)
            : nav.openForm(task),
        actions: [
          NamaaRowAction.edit(onPressed: () => nav.openForm(task)),
          NamaaRowAction.delete(
            onPressed: () => context.mounted
                ? _delete(context, [task])
                : data.remove([task]),
          ),
        ],
      ),
    );
  }
}

/// The rows of a place. A row that changes its place glides to it.
class TaskList extends StatefulWidget {
  const TaskList(this.groups, {super.key});

  final List<TaskGroup> groups;

  @override
  State<TaskList> createState() => _TaskListState();
}

class _TaskListState extends State<TaskList> {
  final Map<int, GlobalKey> _keys = {};

  @override
  Widget build(BuildContext context) {
    final data = TrialScope.data(context);
    final fresh = data.fresh;
    if (fresh != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final row = _keys[fresh]?.currentContext;
        if (row == null || !row.mounted) return;
        data.fresh = null;
        Scrollable.ensureVisible(
          row,
          alignment: 0.5,
          duration: NamaaMotion.of(row, NamaaMotion.baseEnter),
          curve: NamaaMotion.easeEnter,
        );
      });
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in widget.groups)
          NamaaRowGroup(
            key: ValueKey(group.title),
            title: group.title,
            children: [
              for (final task in group.tasks)
                _Glide(
                  key: _keys[task.id] ??= GlobalKey(),
                  list: context,
                  child: TaskRow(task, day: group.days),
                ),
            ],
          ),
      ],
    );
  }
}

/// Moves [child] from where it was in [list] to where it is now.
class _Glide extends StatefulWidget {
  const _Glide({super.key, required this.list, required this.child});

  final BuildContext list;
  final Widget child;

  @override
  State<_Glide> createState() => _GlideState();
}

class _GlideState extends State<_Glide> with SingleTickerProviderStateMixin {
  late final AnimationController _move = AnimationController(
    vsync: this,
    duration: NamaaMotion.baseEnter,
    value: 1,
  );
  double? _was;
  double _from = 0;

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  void _measure() {
    if (!mounted || !widget.list.mounted) return;
    final box = context.findRenderObject()! as RenderBox;
    final list = widget.list.findRenderObject()!;
    if (!box.hasSize || !box.attached) return;
    final now = box.localToGlobal(Offset.zero, ancestor: list).dy;
    final was = _was;
    _was = now;
    if (was == null || (was - now).abs() < 1 || isStill(context)) return;
    setState(() => _from = was - now);
    _move.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    return AnimatedBuilder(
      animation: _move,
      child: widget.child,
      builder: (context, child) => Transform.translate(
        offset: Offset(
          0,
          _from * (1 - NamaaMotion.easeEnter.transform(_move.value)),
        ),
        child: child,
      ),
    );
  }
}

/// Today, all the tasks, the pinned ones, the done ones, or the search.
class TaskPlace extends StatefulWidget {
  const TaskPlace({
    super.key,
    required this.place,
    required this.search,
    this.aside,
  });

  final String place;
  final TextEditingController search;

  /// The form, on desktop.
  final Widget? aside;

  @override
  State<TaskPlace> createState() => _TaskPlaceState();
}

class _TaskPlaceState extends State<TaskPlace> {
  int _tab = 0;
  NamaaRetryStatus _retry = NamaaRetryStatus.idle;

  bool get _searches =>
      widget.place == 'search' || widget.search.text.trim().isNotEmpty;

  List<TaskGroup> _groups(BuildContext context, TrialData data) {
    final all = data.sorted;
    if (_searches) {
      return searchTasks(context, widget.search.text);
    }
    bool isPinned(Task task) => task.pinned && !data.countsAsDone(task);
    final groups = <TaskGroup>[
      ...switch (widget.place) {
        'today' => [
          (
            title: tr(context, 'متأخرة', 'Overdue'),
            tasks: [
              for (final task in all)
                if (task.day!.isBefore(data.today) && !data.countsAsDone(task))
                  task,
            ],
            days: true,
          ),
          (
            title: tr(context, 'المثبّت', 'Pinned'),
            tasks: [
              for (final task in all)
                if (data.isToday(task) && isPinned(task)) task,
            ],
            days: false,
          ),
          (
            title: tr(context, 'النهارده', 'Today'),
            tasks: [
              for (final task in all)
                if (data.isToday(task) && !isPinned(task)) task,
            ],
            days: false,
          ),
          (
            title: tr(context, 'بكرة', 'Tomorrow'),
            tasks: [
              for (final task in all)
                if (DateUtils.isSameDay(
                      task.day,
                      DateUtils.addDaysToDate(data.today, 1),
                    ) &&
                    !data.countsAsDone(task))
                  task,
            ],
            days: false,
          ),
        ],
        'pinned' => [
          (
            title: null,
            tasks: all.where((task) => task.pinned).toList(),
            days: true,
          ),
        ],
        'done' => [
          (
            title: null,
            tasks: all.reversed.where(data.countsAsDone).toList(),
            days: true,
          ),
        ],
        _ => () {
          final shown = [
            for (final task in all)
              if (_tab == 0 || data.countsAsDone(task) == (_tab == 2)) task,
          ];
          return <TaskGroup>[
            for (final day in {for (final task in shown) task.day!})
              (
                title: dayName(context, day),
                tasks: shown.where((task) => task.day == day).toList(),
                days: false,
              ),
          ];
        }(),
      },
    ];
    return groups.where((group) => group.tasks.isNotEmpty).toList();
  }

  void _finishAll(List<TaskGroup> groups) {
    final data = TrialScope.data(context);
    final toasts = NamaaToasts.of(context);
    final before = [
      for (final group in groups)
        for (final task in group.tasks)
          if (!task.done &&
              (widget.place != 'today' || !task.day!.isAfter(data.today)))
            task,
    ];
    if (before.isEmpty) return _nothing();
    data.change(() {
      for (final task in before) {
        data.tasks[data.tasks.indexOf(task)] = task.copyWith(done: true);
      }
    });
    NamaaHaptics.success(context);
    toasts.show(
      NamaaToast(
        tr(context, 'كله خلص', 'All done'),
        icon: const NamaaIcon(PhosphorIconsLight.checks),
        onUndo: () => data.change(() {
          for (final task in before) {
            final now = data.find(task.id);
            if (now != null) {
              data.tasks[data.tasks.indexOf(now)] = now.copyWith(done: false);
            }
          }
        }),
      ),
    );
  }

  Future<void> _clearDone() async {
    final data = TrialScope.data(context);
    final done = data.tasks.where((task) => task.done).toList();
    if (done.isEmpty) return _nothing();
    final yes = await showNamaaDialog(
      context,
      title: tr(context, 'تمسح كل اللي خلص؟', 'Clear everything done?'),
      description: tr(
        context,
        'المهام اللي خلصت هتتمسح، وقدامك 6 ثواني ترجّعها.',
        'The done tasks go, and you have 6 seconds to undo it.',
      ),
      confirmLabel: tr(context, 'امسح', 'Clear'),
      cancelLabel: tr(context, 'لأ، سيبها', 'No, keep them'),
      deletes: true,
    );
    if (yes && mounted) _delete(context, done);
  }

  void _nothing() => NamaaToasts.show(
    context,
    NamaaToast(tr(context, 'مفيش حاجة هنا تتعلّم', 'Nothing to do here')),
  );

  Future<void> _tryAgain() async {
    final data = TrialScope.data(context);
    setState(() => _retry = NamaaRetryStatus.trying);
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    setState(() => _retry = NamaaRetryStatus.solved);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    _retry = NamaaRetryStatus.idle;
    data.change(() => data.offline = false);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.search,
    builder: (context, _) => _build(context),
  );

  Widget _build(BuildContext context) {
    final data = TrialScope.data(context);
    final mobile = NamaaDevice.isMobile(context);
    final groups = _groups(context, data);
    final asks = widget.search.text.trim().isNotEmpty;
    return NamaaPage(
      title: _searches
          ? tr(context, 'البحث', 'Search')
          : switch (widget.place) {
              'today' => tr(context, 'النهارده', 'Today'),
              'pinned' => tr(context, 'المثبّت', 'Pinned'),
              'done' => tr(context, 'اللي خلص', 'Completed'),
              _ => tr(context, 'المهام', 'Tasks'),
            },
      reading: true,
      commands: _searches
          ? const []
          : [
              NamaaCommand(
                label: tr(context, 'علّم الكل خلص', 'Mark all done'),
                icon: PhosphorIconsLight.checks,
                onRun: () => _finishAll(groups),
              ),
              NamaaCommand(
                label: tr(context, 'امسح اللي خلص', 'Clear completed'),
                motion: NamaaActionIcons.trash,
                deletes: true,
                onRun: _clearDone,
              ),
            ],
      search: !mobile || widget.place == 'search'
          ? TaskSearch(widget.search, nothing: asks && groups.isEmpty)
          : null,
      aside: widget.aside,
      child: data.offline && !_searches && widget.place == 'tasks'
          ? NamaaErrorState(
              title: tr(context, 'مفيش نت', 'No connection'),
              description: tr(
                context,
                'مهامك محفوظة. جرّب تاني لما النت يرجع.',
                'Your tasks are safe. Try again when you are online.',
              ),
              status: _retry,
              onRetry: _tryAgain,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.place == 'today' &&
                    !_searches &&
                    data.todays.isNotEmpty)
                  const _Progress(),
                if (widget.place == 'tasks' && !_searches) _tabs(data),
                if (groups.isNotEmpty)
                  TaskList(groups)
                else if (!_searches || asks)
                  _empty(context),
              ],
            ),
    );
  }

  Widget _tabs(TrialData data) {
    final done = data.tasks.where((task) => task.done).length;
    return NamaaTabs(
      tabs: [
        NamaaTab(tr(context, 'الكل', 'All'), count: data.tasks.length),
        NamaaTab(
          tr(context, 'شغالة', 'Active'),
          count: data.tasks.length - done,
        ),
        NamaaTab(tr(context, 'خلصت', 'Done'), count: done),
      ],
      selected: _tab,
      onChanged: (tab) => setState(() => _tab = tab),
    );
  }

  Widget _empty(BuildContext context) {
    void add() => TrialScope.nav(context).openForm();
    final addLabel = tr(context, 'ضيف مهمة', 'Add a task');
    if (_searches) {
      return NamaaEmptyState(
        icon: const NamaaIcon(PhosphorIconsLight.magnifyingGlass),
        title: tr(context, 'مفيش مهمة بالاسم ده', 'No task by this name'),
        description: tr(context, 'جرّب كلمة تانية', 'Try another word'),
      );
    }
    if (widget.place == 'done' || widget.place == 'tasks' && _tab == 2) {
      return NamaaEmptyState(
        icon: const NamaaIcon(PhosphorIconsLight.checkCircle),
        title: tr(context, 'لسه مخلصتش حاجة', 'Nothing done yet'),
        description: tr(
          context,
          'علّم على أي مهمة وهتلاقيها هنا',
          'Mark any task and you find it here',
        ),
      );
    }
    if (widget.place == 'pinned') {
      return NamaaEmptyState(
        icon: const NamaaIcon(PhosphorIconsLight.pushPin),
        title: tr(context, 'مفيش حاجة مثبّتة', 'Nothing pinned'),
        description: NamaaDevice.isMobile(context)
            ? tr(
                context,
                'دوس مطوّل على مهمة واختار "ثبّت فوق"',
                'Press and hold a task, then choose "Pin to top"',
              )
            : tr(
                context,
                'كليك يمين على مهمة واختار "ثبّت فوق"',
                'Right click a task, then choose "Pin to top"',
              ),
      );
    }
    return NamaaEmptyState(
      icon: const NamaaIcon(PhosphorIconsLight.listChecks),
      title: widget.place == 'today'
          ? tr(context, 'مفيش مهام النهارده', 'No tasks today')
          : tr(context, 'مفيش حاجة هنا', 'Nothing here'),
      description: widget.place == 'today'
          ? tr(
              context,
              'ضيف أول حاجة عايز تخلصها',
              'Add the first thing you want done',
            )
          : tr(
              context,
              'أول ما تضيف مهمة هتظهر هنا',
              'A task shows here once you add it',
            ),
      actionLabel: addLabel,
      onAction: add,
    );
  }
}

/// The tasks whose name has [query] in it, in one group.
List<TaskGroup> searchTasks(BuildContext context, String query) {
  final words = plainWords(query);
  final found = [
    if (words.isNotEmpty)
      for (final task in TrialScope.data(context).sorted)
        if (plainWords(task.title.of(context)).contains(words)) task,
  ];
  return [if (found.isNotEmpty) (title: null, tasks: found, days: true)];
}

/// The glass looks around while the user types, and shakes after that if there
/// is nothing.
class TaskSearch extends StatefulWidget {
  const TaskSearch(this.controller, {super.key, this.nothing = false});

  final TextEditingController controller;
  final bool nothing;

  @override
  State<TaskSearch> createState() => _TaskSearchState();
}

class _TaskSearchState extends State<TaskSearch> {
  static const Duration _look = Duration(milliseconds: 700);
  late String _text = widget.controller.text;
  Timer? _looking;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_typed);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_typed);
    _looking?.cancel();
    super.dispose();
  }

  void _typed() {
    if (widget.controller.text == _text) return;
    _text = widget.controller.text;
    _looking?.cancel();
    setState(() {
      _looking = Timer(_look, () => setState(() => _looking = null));
    });
  }

  @override
  Widget build(BuildContext context) => NamaaSearchField(
    hint: tr(context, 'دوّر في مهامك', 'Search your tasks'),
    controller: widget.controller,
    searching: _looking != null,
    nothingFound: widget.nothing && _looking == null,
    onChanged: (_) {},
  );
}

/// How much of today is done. The plant grows once when all of it is.
class _Progress extends StatelessWidget {
  const _Progress();

  /// Smaller than a ring that stands alone.
  static const double _ring = 88;

  @override
  Widget build(BuildContext context) {
    final data = TrialScope.data(context);
    final colors = NamaaColors.of(context);
    final all = data.todays.length;
    final left = data.leftToday;
    final style = NamaaText.title3.copyWith(color: colors.text);
    return NamaaCard(
      child: Row(
        spacing: NamaaSpace.s4,
        children: [
          SizedBox.square(
            dimension: _ring,
            child: FittedBox(
              child: NamaaProgressRing(
                value: (all - left) / all,
                label: tr(context, 'تقدم النهارده', 'Progress of today'),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: left == 0 ? NamaaSpace.s2 : NamaaSpace.s1,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: left == 0
                      ? [
                          const NamaaLoader(
                            size: 32,
                            mode: NamaaLoaderMode.once,
                          ),
                          Text(
                            tr(context, 'خلصت كله', 'All done'),
                            style: style,
                          ),
                        ]
                      : [
                          if (tr(context, 'ar', 'en') == 'ar')
                            Text('لسه', style: style),
                          NamaaRollingNumber(left, style: style),
                          if (tr(context, 'ar', 'en') == 'en')
                            Text('left', style: style),
                        ],
                ),
                Text(
                  tr(
                    context,
                    'خلصت ${all - left} من $all',
                    '${all - left} of $all done',
                  ),
                  style: NamaaText.small.copyWith(color: colors.text2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Everything about one task, on mobile.
class TaskPage extends StatelessWidget {
  const TaskPage(this.task, {super.key});

  final Task task;

  @override
  Widget build(BuildContext context) {
    final data = TrialScope.data(context);
    final nav = TrialScope.nav(context);
    final colors = NamaaColors.of(context);
    return NamaaPage(
      title: task.title.of(context),
      done: task.done,
      onBack: nav.back,
      commands: _commands(context, task),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: NamaaSpace.s3,
        children: [
          Wrap(
            spacing: NamaaSpace.s2,
            runSpacing: NamaaSpace.s2,
            children: [
              if (task.done)
                NamaaTag(
                  tr(context, 'خلصت', 'Done'),
                  icon: const NamaaIcon(PhosphorIconsLight.checkCircle),
                  tone: NamaaTone.success,
                )
              else if (data.isLate(task))
                NamaaTag(
                  tr(context, 'متأخرة', 'Overdue'),
                  icon: const NamaaIcon(PhosphorIconsLight.warningCircle),
                  tone: NamaaTone.danger,
                ),
              if (task.pinned)
                NamaaTag(
                  tr(context, 'مثبّتة', 'Pinned'),
                  icon: const NamaaIcon(PhosphorIconsLight.pushPin),
                ),
              for (final area in Area.values)
                if (task.areas.contains(area)) NamaaTag(area.words.of(context)),
            ],
          ),
          NamaaRowGroup(
            children: [
              NamaaRow(
                title: tr(context, 'التاريخ', 'Date'),
                icon: const NamaaIcon(PhosphorIconsLight.calendarBlank),
                value: dayName(context, task.day!),
              ),
              NamaaRow(
                title: tr(context, 'الوقت', 'Time'),
                icon: const NamaaIcon(PhosphorIconsLight.clock),
                value: task.time == null
                    ? tr(context, 'من غير', 'None')
                    : timeName(context, task.time!),
              ),
              NamaaRow(
                title: tr(context, 'التكرار', 'Repeat'),
                icon: const NamaaIcon(PhosphorIconsLight.repeat),
                value: task.repeat.words.of(context),
              ),
              NamaaRow(
                title: tr(context, 'فكّرني بيها', 'Remind me'),
                icon: NamaaActionIcon(NamaaActionIcons.bell, play: task.remind),
                toggled: task.remind,
                onToggled: (on) => data.update(task.copyWith(remind: on)),
              ),
            ],
          ),
          if (task.note.isNotEmpty)
            NamaaCard(
              child: Text(
                task.note,
                style: NamaaText.body.copyWith(color: colors.text),
              ),
            ),
          Column(
            spacing: NamaaSpace.s2,
            children: [
              NamaaButton(
                label: task.done
                    ? tr(context, 'لسه مخلصتش', 'Not done yet')
                    : tr(context, 'خلصتها', 'Mark done'),
                kind: task.done
                    ? NamaaButtonKind.secondary
                    : NamaaButtonKind.primary,
                expand: true,
                onPressed: () => _mark(context, task, !task.done),
              ),
              NamaaButton(
                label: tr(context, 'تعديل', 'Edit'),
                kind: NamaaButtonKind.secondary,
                icon: const NamaaIcon(PhosphorIconsLight.pencilSimple),
                expand: true,
                onPressed: () => nav.openForm(task),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
