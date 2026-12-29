import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_calendar.dart';
import 'package:namaa/app/widgets/namaa_date_text.dart';
import 'package:namaa/app/widgets/namaa_picker_box.dart';
import 'package:namaa/app/widgets/namaa_sheet.dart';
import 'package:namaa/app/widgets/namaa_typed_picker.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// Chooses a day: from a calendar panel on mobile, by typing or from two
/// months on desktop. Inside a [Form] it validates with the other fields.
class NamaaDateField extends StatefulWidget {
  const NamaaDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.allowPast = false,
    this.required = false,
    this.placeholder,
    this.help,
    this.error,
    this.today,
    this.style = const NamaaStyle(),
    this.menuStyle = const NamaaStyle(),
  });

  final String label;
  final DateTime? value;

  /// Null disables the field.
  final ValueChanged<DateTime?>? onChanged;

  /// For expenses and birth dates. A day typed without a year then means the
  /// nearest past one.
  final bool allowPast;
  final bool required;

  /// What the mobile field says before a choice.
  final String? placeholder;
  final String? help;
  final String? error;

  /// The clock decides when null.
  final DateTime? today;

  /// The same as in [NamaaPickerBox]. Its accent is also the chosen day.
  final NamaaStyle style;

  /// The calendar panel, or its sheet on mobile.
  final NamaaStyle menuStyle;

  @override
  State<NamaaDateField> createState() => _NamaaDateFieldState();
}

enum _TypedProblem { unclear, past }

class _NamaaDateFieldState extends State<NamaaDateField> {
  final GlobalKey<FormFieldState<DateTime>> _form = GlobalKey();
  final GlobalKey<NamaaCalendarState> _calendar = GlobalKey();
  late final TextEditingController _text = TextEditingController(
    text: _write(widget.value),
  );
  _TypedProblem? _problem;
  bool _open = false;

  DateTime get _today => namaaDay(widget.today ?? DateTime.now());

  static String _write(DateTime? date) =>
      date == null ? '' : namaaDateText(date);

  @override
  void didUpdateWidget(NamaaDateField old) {
    super.didUpdateWidget(old);
    if (old.value == widget.value) return;
    final text = _write(widget.value);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_text.text != text) _text.text = text;
      if (_problem != null) setState(() => _problem = null);
      _recheck();
    });
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _recheck() {
    final field = _form.currentState;
    if (field?.hasError ?? false) field!.validate();
  }

  void _set(DateTime? date) {
    _problem = null;
    _text.text = _write(date);
    if (date != widget.value) widget.onChanged!(date);
    WidgetsBinding.instance.addPostFrameCallback((_) => _recheck());
  }

  void _read() {
    if (widget.onChanged == null) return;
    if (_text.text.trim().isEmpty) {
      if (widget.value != null || _problem != null) _set(null);
      _askForDay();
      return;
    }
    if (_text.text == _write(widget.value)) return;
    final date = namaaParseDate(
      _text.text,
      today: _today,
      past: widget.allowPast,
    );
    if (date == null) {
      _problem = _TypedProblem.unclear;
    } else if (!widget.allowPast && date.isBefore(_today)) {
      _problem = _TypedProblem.past;
    } else {
      _set(date);
      return;
    }
    _form.currentState?.validate();
  }

  /// The user left the field empty.
  void _askForDay() {
    if (!widget.required) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _form.currentState?.validate();
    });
  }

  String? _validate(NamaaStrings strings) => switch (_problem) {
    _TypedProblem.unclear => strings.dateUnclear,
    _TypedProblem.past => strings.datePast,
    null => widget.required && widget.value == null ? strings.dateEmpty : null,
  };

  @override
  Widget build(BuildContext context) => FormField<DateTime>(
    key: _form,
    enabled: widget.onChanged != null,
    validator: (_) => _validate(NamaaStrings.of(context)),
    builder: (field) {
      final error = widget.error ?? field.errorText;
      return NamaaDevice.isMobile(context)
          ? _mobile(context, error)
          : _desktop(context, error);
    },
  );

  Widget _mobile(BuildContext context, String? error) => NamaaPickerBox(
    label: widget.label,
    value: widget.value == null ? null : namaaLongDate(context, widget.value!),
    placeholder: widget.placeholder,
    icon: NamaaCalendarIcon(day: widget.value?.day),
    open: _open,
    onTap: _openSheet,
    enabled: widget.onChanged != null,
    help: widget.help,
    error: error,
    style: widget.style,
  );

  Future<void> _openSheet() async {
    if (_open) return;
    final chosen = ValueNotifier(widget.value);
    final strings = NamaaStrings.of(context);
    final today = _today;
    void pick(DateTime day) {
      chosen.value = day;
      _set(day);
    }

    setState(() => _open = true);
    await showNamaaSheet<void>(
      context,
      title: widget.label,
      style: widget.menuStyle
          .openedBy(widget.style)
          .or(
            const NamaaStyle(
              padding: EdgeInsets.symmetric(horizontal: NamaaSpace.s2),
            ),
          ),
      builder: (context) => ValueListenableBuilder(
        valueListenable: chosen,
        builder: (context, value, _) => NamaaCalendar(
          selected: value,
          today: today,
          allowPast: widget.allowPast,
          onPick: pick,
        ),
      ),
      footer: (context) => Row(
        spacing: NamaaSpace.s2,
        children: [
          Expanded(
            child: Wrap(
              children: [
                NamaaButton(
                  label: strings.today,
                  kind: NamaaButtonKind.text,
                  small: true,
                  onPressed: () => pick(today),
                ),
                NamaaButton(
                  label: strings.tomorrow,
                  kind: NamaaButtonKind.text,
                  small: true,
                  onPressed: () => pick(namaaAddDays(today, 1)),
                ),
              ],
            ),
          ),
          NamaaButton(
            label: strings.done,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
    if (!mounted) return;
    setState(() => _open = false);
    if (chosen.value == null) _askForDay();
  }

  Widget _desktop(BuildContext context, String? error) {
    final strings = NamaaStrings.of(context);
    final colors = widget.style.holding(
      NamaaColors.of(context),
      enabled: widget.onChanged != null,
    );
    final value = widget.value;
    return NamaaTypedPicker(
      label: widget.label,
      controller: _text,
      placeholder: namaaDateText(_today),
      help: widget.help,
      error: error,
      enabled: widget.onChanged != null,
      icon: NamaaCalendarIcon(day: value?.day),
      openLabel: strings.chooseDate,
      style: widget.style,
      menuStyle: widget.menuStyle,
      beside: value == null
          ? null
          : Text(
              namaaWeekdayName(context, value.weekday),
              style: NamaaText.small.copyWith(color: colors.text2),
            ),
      onTyped: (_) {
        if (_problem == null) return;
        _problem = null;
        _recheck();
      },
      onRead: _read,
      onArrow: (step) {
        if (step < 0) _calendar.currentState?.focusDay();
      },
      menu: (context, close) {
        final today = _today;
        void pick(DateTime day) {
          _set(day);
          close();
        }

        final wide =
            MediaQuery.sizeOf(context).width >= NamaaDesktop.narrowBelow;
        final quick = [
          for (final (label, day) in [
            (strings.today, today),
            (strings.tomorrow, namaaAddDays(today, 1)),
            (strings.nextSaturday, namaaNextSaturday(today)),
            (strings.inAWeek, namaaAddDays(today, 7)),
            (strings.inAMonth, namaaAddMonths(today, 1)),
          ])
            NamaaButton(
              label: label,
              kind: NamaaButtonKind.text,
              onPressed: () => pick(day),
            ),
        ];
        final calendar = Padding(
          padding: const EdgeInsets.all(NamaaSpace.s3),
          child: NamaaCalendar(
            key: _calendar,
            selected: value,
            today: today,
            allowPast: widget.allowPast,
            twoMonths: wide,
            onPick: pick,
          ),
        );
        if (!wide) {
          return SizedBox(
            width: NamaaDesktop.month + NamaaSpace.s3 * 2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: Wrap(children: quick),
                ),
                calendar,
              ],
            ),
          );
        }
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: NamaaSpace.s2,
                vertical: NamaaSpace.s3,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: NamaaSpace.s1,
                children: quick,
              ),
            ),
            // The months are taller than the choices, so their edge is the
            // whole line.
            DecoratedBox(
              decoration: BoxDecoration(
                border: BorderDirectional(
                  start: BorderSide(color: colors.border),
                ),
              ),
              child: calendar,
            ),
          ],
        );
      },
    );
  }
}
