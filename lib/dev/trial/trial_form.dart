import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_date_field.dart';
import 'package:namaa/app/widgets/namaa_date_text.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_select.dart';
import 'package:namaa/app/widgets/namaa_time_field.dart';
import 'package:namaa/app/widgets/namaa_toggle.dart';
import 'package:namaa/dev/trial/trial_data.dart';
import 'package:namaa/dev/trial/trial_parts.dart';

/// Writes a new task, or changes one that has an id.
class TaskForm extends StatefulWidget {
  const TaskForm({super.key, this.start = const Task()});

  final Task start;

  @override
  State<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<TaskForm> {
  final TextEditingController _title = TextEditingController();
  late final TextEditingController _note = TextEditingController(
    text: widget.start.note,
  );
  late DateTime? _day = widget.start.day;
  late TimeOfDay? _time = widget.start.time;
  late Set<Area> _areas = widget.start.areas;
  late Repeat _repeat = widget.start.repeat;
  late bool _remind = widget.start.remind;
  late RemindBy _remindBy = widget.start.remindBy;
  String? _titleWas;

  bool get _isNew => widget.start.id == 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_titleWas == null) {
      _title.text = _titleWas = widget.start.title.of(context);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  bool _changed() {
    final start = widget.start;
    return _title.text != _titleWas ||
        _note.text != start.note ||
        _day != start.day ||
        _time != start.time ||
        !setEquals(_areas, start.areas) ||
        _repeat != start.repeat ||
        _remind != start.remind ||
        _remindBy != start.remindBy;
  }

  void _save() {
    final start = widget.start;
    final title = _title.text.trim();
    TrialScope.data(context).save(
      Task(
        id: start.id,
        // An example keeps both of its languages until its name changes.
        title: title == _titleWas ? start.title : Words.same(title),
        day: _day,
        time: _time,
        areas: _areas,
        repeat: _repeat,
        remind: _remind,
        remindBy: _remindBy,
        note: _note.text.trim(),
        pinned: start.pinned,
        done: start.done,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = TrialScope.data(context);
    final start = widget.start;
    final onDay = _day ?? data.today;
    return TrialEditor(
      title: _isNew
          ? tr(context, 'مهمة جديدة', 'New task')
          : tr(context, 'تعديل المهمة', 'Edit task'),
      saveLabel: tr(context, 'حفظ المهمة', 'Save task'),
      changed: _changed,
      onSave: _save,
      children: [
        NamaaField(
          label: tr(context, 'اسم المهمة', 'Task name'),
          placeholder: tr(
            context,
            'مثلًا: مكالمة الدكتور',
            'Such as: call the doctor',
          ),
          controller: _title,
          autofocus: !NamaaDevice.isMobile(context),
          validator: (text) => text.trim().isEmpty
              ? tr(
                  context,
                  'اسم المهمة فاضي. اكتب كلمة أو اتنين',
                  'The name is empty. Write a word or two',
                )
              : null,
        ),
        NamaaDateField(
          label: tr(context, 'التاريخ', 'Date'),
          placeholder: tr(context, 'اختار التاريخ', 'Choose a date'),
          value: _day,
          today: data.today,
          // A late task keeps its day.
          allowPast: start.day?.isBefore(data.today) ?? false,
          required: true,
          onChanged: (day) => setState(() => _day = day),
        ),
        NamaaTimeField(
          label: tr(context, 'الوقت', 'Time'),
          placeholder: NamaaDevice.isMobile(context)
              ? tr(context, 'اختار الوقت', 'Choose a time')
              : null,
          value: _time,
          onChanged: (time) => setState(() => _time = time),
        ),
        NamaaSelect<Repeat>(
          label: tr(context, 'التكرار', 'Repeat'),
          options: [
            for (final repeat in Repeat.values)
              NamaaOption(
                value: repeat,
                label: repeat.words.of(context),
                motion: repeat.motion,
                note: switch (repeat) {
                  Repeat.weekly => namaaWeekdayName(context, onDay.weekday),
                  Repeat.monthly => tr(
                    context,
                    'يوم ${onDay.day}',
                    'Day ${onDay.day}',
                  ),
                  _ => null,
                },
              ),
          ],
          value: _repeat,
          onChanged: (repeat) => setState(() => _repeat = repeat),
        ),
        NamaaMultiSelect<Area>(
          label: tr(context, 'التصنيف', 'Category'),
          placeholder: tr(context, 'اختار التصنيف', 'Choose a category'),
          options: [
            for (final area in Area.values)
              NamaaOption(
                value: area,
                label: area.words.of(context),
                motion: area.motion,
              ),
          ],
          values: _areas,
          onChanged: (areas) => setState(() => _areas = areas),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NamaaToggleGroup(
              children: [
                NamaaToggle(
                  label: tr(context, 'فكّرني بيها', 'Remind me'),
                  icon: NamaaActionIcon(NamaaActionIcons.bell, play: _remind),
                  value: _remind,
                  onChanged: (on) => setState(() => _remind = on),
                ),
              ],
            ),
            _Reveal(
              open: _remind,
              child: Padding(
                padding: EdgeInsets.only(
                  top: NamaaDevice.isMobile(context) ? NamaaSpace.s2 : 0,
                ),
                child: NamaaRadioGroup<RemindBy>(
                  options: [
                    NamaaRadioOption(
                      value: RemindBy.notice,
                      label: tr(context, 'إشعار', 'Notification'),
                      icon: NamaaActionIcon(
                        NamaaActionIcons.phone,
                        play: _remindBy == RemindBy.notice,
                      ),
                    ),
                    NamaaRadioOption(
                      value: RemindBy.email,
                      label: tr(context, 'إيميل', 'Email'),
                      icon: NamaaActionIcon(
                        NamaaActionIcons.envelope,
                        play: _remindBy == RemindBy.email,
                      ),
                    ),
                  ],
                  value: _remindBy,
                  onChanged: (by) => setState(() => _remindBy = by),
                ),
              ),
            ),
          ],
        ),
        NamaaField(
          label: tr(context, 'ملاحظة', 'Note'),
          optional: true,
          placeholder: tr(context, 'أي تفاصيل', 'Any details'),
          kind: NamaaFieldKind.note,
          controller: _note,
        ),
      ],
    );
  }
}

/// Opens [child] below something that asks for it.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.open, required this.child});

  final bool open;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = NamaaMotion.of(
      context,
      open ? NamaaMotion.baseEnter : NamaaMotion.baseExit,
    );
    return ExcludeSemantics(
      excluding: !open,
      child: ExcludeFocus(
        excluding: !open,
        child: ClipRect(
          child: AnimatedAlign(
            alignment: Alignment.topCenter,
            heightFactor: open ? 1 : 0,
            duration: duration,
            curve: open ? NamaaMotion.easeEnter : NamaaMotion.easeExit,
            child: AnimatedOpacity(
              opacity: open ? 1 : 0,
              duration: duration,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
