import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/app_icon.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_date_text.dart';

/// Words of the trial app in both languages. The real app takes its words from
/// the ARB files.
@immutable
class Words {
  const Words(this.ar, this.en);

  /// What the user wrote is the same in both languages.
  const Words.same(String text) : ar = text, en = text;

  final String ar;
  final String en;

  String of(BuildContext context) => tr(context, ar, en);
}

String tr(BuildContext context, String ar, String en) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

enum Area {
  work(Words('الشغل', 'Work'), NamaaActionIcons.briefcase),
  home(Words('البيت', 'Home'), NamaaActionIcons.house),
  study(Words('الدراسة', 'Study'), NamaaActionIcons.graduationCap),
  family(Words('العيلة', 'Family'), NamaaActionIcons.usersThree),
  health(Words('الصحة', 'Health'), NamaaActionIcons.heartbeat);

  const Area(this.words, this.motion);

  final Words words;
  final NamaaActionIcons motion;
}

enum Repeat {
  never(Words('مرة واحدة', 'Once'), NamaaActionIcons.one),
  daily(Words('كل يوم', 'Every day'), NamaaActionIcons.sun),
  weekly(Words('كل أسبوع', 'Every week'), NamaaActionIcons.calendarDots),
  monthly(Words('كل شهر', 'Every month'), NamaaActionIcons.moon);

  const Repeat(this.words, this.motion);

  final Words words;
  final NamaaActionIcons motion;
}

enum RemindBy { notice, email }

@immutable
class Task {
  const Task({
    this.id = 0,
    this.title = const Words.same(''),
    this.day,
    this.time,
    this.areas = const {},
    this.repeat = Repeat.never,
    this.remind = false,
    this.remindBy = RemindBy.notice,
    this.note = '',
    this.pinned = false,
    this.done = false,
  });

  /// 0 before the task is saved.
  final int id;
  final Words title;

  /// Null only before the task is saved.
  final DateTime? day;
  final TimeOfDay? time;
  final Set<Area> areas;
  final Repeat repeat;
  final bool remind;
  final RemindBy remindBy;
  final String note;
  final bool pinned;
  final bool done;

  Task copyWith({int? id, bool? remind, bool? pinned, bool? done}) => Task(
    id: id ?? this.id,
    title: title,
    day: day,
    time: time,
    areas: areas,
    repeat: repeat,
    remind: remind ?? this.remind,
    remindBy: remindBy,
    note: note,
    pinned: pinned ?? this.pinned,
    done: done ?? this.done,
  );
}

/// The tasks of the trial app. They live in memory only: each start begins
/// with the same examples.
class TrialData extends ChangeNotifier {
  TrialData({DateTime? today}) : today = namaaDay(today ?? DateTime.now()) {
    reset();
  }

  final DateTime today;
  List<Task> tasks = [];

  /// Plays a lost connection, to show the error screen.
  bool offline = false;

  /// The task that was saved last, until its row has been shown.
  int? fresh;

  int _lastId = 0;

  /// Where a task was before it was marked. It stays in its place for a moment,
  /// so the eye sees the line cross it.
  final Map<int, bool> _was = {};
  Timer? _moving;

  static const Duration _stay = Duration(milliseconds: 700);

  @override
  void dispose() {
    _moving?.cancel();
    super.dispose();
  }

  void change(VoidCallback change) {
    change();
    notifyListeners();
  }

  Task? find(int id) => tasks.where((task) => task.id == id).firstOrNull;

  /// Adds [task], or puts it in place of the one with the same id.
  void save(Task task) => change(() {
    final at = tasks.indexWhere((old) => old.id == task.id);
    final saved = at < 0 ? task.copyWith(id: ++_lastId) : task;
    at < 0 ? tasks.add(saved) : tasks[at] = saved;
    fresh = saved.id;
  });

  void update(Task task) => change(() {
    final at = tasks.indexWhere((old) => old.id == task.id);
    if (at >= 0) tasks[at] = task;
  });

  /// Removes [gone] and gives back how to return them.
  VoidCallback remove(Iterable<Task> gone) {
    final ids = {for (final task in gone) task.id};
    final before = tasks;
    change(
      () => tasks = [
        for (final task in before)
          if (!ids.contains(task.id)) task,
      ],
    );
    return () => change(
      () => tasks = [
        ...tasks,
        for (final task in before)
          if (ids.contains(task.id) && find(task.id) == null) task,
      ],
    );
  }

  /// Marks [task], and moves it to its new place after a moment.
  void mark(Task task, bool done, {required bool still}) {
    if (!still) {
      _was.putIfAbsent(task.id, () => task.done);
      _moving?.cancel();
      _moving = Timer(_stay, () => change(_was.clear));
    }
    update(task.copyWith(done: done));
  }

  /// Where [task] shows now.
  bool countsAsDone(Task task) => _was[task.id] ?? task.done;

  bool isToday(Task task) => DateUtils.isSameDay(task.day, today);

  bool isLate(Task task) => !task.done && task.day!.isBefore(today);

  List<Task> get todays => tasks.where(isToday).toList();

  int get leftToday => todays.where((task) => !task.done).length;

  /// By day, then by time. A task with no time is last in its day.
  List<Task> get sorted {
    int minutes(Task task) =>
        task.time == null ? 24 * 60 : task.time!.hour * 60 + task.time!.minute;
    return [...tasks]..sort((a, b) {
      final days = a.day!.compareTo(b.day!);
      return days != 0 ? days : minutes(a).compareTo(minutes(b));
    });
  }

  void reset() => change(() {
    DateTime day(int days) => namaaAddDays(today, days);
    TimeOfDay at(int hour, [int minute = 0]) =>
        TimeOfDay(hour: hour, minute: minute);
    tasks = [
      for (final task in [
        Task(
          title: const Words('مراجعة العرض', 'Review the slides'),
          day: today,
          time: at(16, 30),
          areas: const {Area.work},
          pinned: true,
        ),
        Task(
          title: const Words('مكالمة الدكتور', 'Call the doctor'),
          day: today,
          time: at(18, 15),
          areas: const {Area.health},
          remind: true,
        ),
        Task(
          title: const Words('ورد القرآن', 'Quran reading'),
          day: today,
          time: at(20),
          repeat: Repeat.daily,
          remind: true,
        ),
        Task(
          title: const Words('تمرين الرجل', 'Leg workout'),
          day: today,
          time: at(21, 30),
          areas: const {Area.health},
        ),
        Task(
          title: const Words('تسليم التقرير', 'Hand in the report'),
          day: day(1),
          time: at(12),
          areas: const {Area.work},
        ),
        Task(
          title: const Words('زيارة العيلة', 'Family visit'),
          day: day(2),
          time: at(17),
          areas: const {Area.family},
        ),
        Task(
          title: const Words('مذاكرة الفصل التالت', 'Study chapter three'),
          day: day(2),
          time: at(21),
          areas: const {Area.study},
        ),
        Task(
          title: const Words('دفع الإيجار', 'Pay the rent'),
          day: day(3),
          areas: const {Area.home},
          repeat: Repeat.monthly,
        ),
        Task(
          title: const Words('شراء طلبات البيت', 'Buy the groceries'),
          day: day(4),
          time: at(11),
          areas: const {Area.home},
        ),
      ])
        task.copyWith(id: ++_lastId),
    ];
  });
}

/// The settings of the trial app.
@immutable
class TrialLook {
  const TrialLook({
    this.mode = ThemeMode.system,
    this.english = false,
    this.textSize = 1,
    this.reduceMotion = false,
    this.solidGlass = false,
    this.haptics = true,
    this.icon = AppIconColor.original,
  });

  final ThemeMode mode;
  final bool english;
  final double textSize;
  final bool reduceMotion;
  final bool solidGlass;
  final bool haptics;
  final AppIconColor icon;

  TrialLook copyWith({
    ThemeMode? mode,
    bool? english,
    double? textSize,
    bool? reduceMotion,
    bool? solidGlass,
    bool? haptics,
    AppIconColor? icon,
  }) => TrialLook(
    mode: mode ?? this.mode,
    english: english ?? this.english,
    textSize: textSize ?? this.textSize,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    solidGlass: solidGlass ?? this.solidGlass,
    haptics: haptics ?? this.haptics,
    icon: icon ?? this.icon,
  );
}

/// Moves inside the trial app.
abstract interface class TrialNav {
  void go(String place);

  /// The page of one task, on mobile only.
  void openTask(Task task);

  /// A task to change, or what a new one starts with.
  void openForm([Task start]);

  /// Shows [page] above the place, with a back button.
  void open(Widget page);

  /// Closes what is on top.
  void back();

  /// The task that is open in the form.
  int? get editing;

  /// Asked before something unsaved goes away.
  set guard(Future<bool> Function()? guard);
}

class TrialScope extends InheritedNotifier<TrialData> {
  const TrialScope({
    super.key,
    required TrialData data,
    required this.look,
    required this.setLook,
    required this._nav,
    required super.child,
  }) : super(notifier: data);

  final TrialLook look;
  final ValueChanged<TrialLook> setLook;
  final TrialNav _nav;

  static TrialScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TrialScope>()!;

  static TrialData data(BuildContext context) => of(context).notifier!;

  static TrialNav nav(BuildContext context) => of(context)._nav;

  @override
  bool updateShouldNotify(TrialScope oldWidget) =>
      look != oldWidget.look || super.updateShouldNotify(oldWidget);
}
