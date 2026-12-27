import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_calendar.dart';
import 'package:namaa/app/widgets/namaa_date_text.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_picker_box.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_sheet.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/app/widgets/namaa_typed_picker.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// Chooses a time of 12 hours: with wheels on mobile, by typing or from a grid
/// on desktop. Inside a [Form] it validates with the other fields.
class NamaaTimeField extends StatefulWidget {
  const NamaaTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.placeholder,
    this.help,
    this.error,
    this.now,
    this.style = const NamaaStyle(),
    this.menuStyle = const NamaaStyle(),
  });

  final String label;
  final TimeOfDay? value;

  /// Null disables the field.
  final ValueChanged<TimeOfDay?>? onChanged;
  final String? placeholder;
  final String? help;
  final String? error;

  /// The clock decides when null.
  final TimeOfDay? now;

  /// The same as in [NamaaPickerBox]. Its accent is also the chosen time.
  final NamaaStyle style;

  /// The panel with the numbers, or its sheet on mobile.
  final NamaaStyle menuStyle;

  @override
  State<NamaaTimeField> createState() => _NamaaTimeFieldState();
}

int _minutes(TimeOfDay time) => time.hour * 60 + time.minute;

TimeOfDay _fromMinutes(int minutes) {
  final inDay = minutes % (24 * 60);
  return TimeOfDay(hour: inDay ~/ 60, minute: inDay % 60);
}

TimeOfDay _withHalf(TimeOfDay time, DayPeriod half) => TimeOfDay(
  hour: time.hour % 12 + (half == DayPeriod.pm ? 12 : 0),
  minute: time.minute,
);

class _NamaaTimeFieldState extends State<NamaaTimeField> {
  final GlobalKey<FormFieldState<TimeOfDay>> _form = GlobalKey();
  late final TextEditingController _text = TextEditingController(
    text: _write(widget.value),
  );

  /// What the desktop menu shows, before it is chosen too.
  late final ValueNotifier<TimeOfDay> _shown = ValueNotifier(_start());
  bool _unclear = false;
  bool _open = false;

  static String _write(TimeOfDay? time) =>
      time == null ? '' : namaaTimeText(time);

  TimeOfDay get _now => widget.now ?? TimeOfDay.now();

  /// The next five minutes, so the grid has something chosen.
  TimeOfDay _start() =>
      widget.value ?? _fromMinutes(((_minutes(_now) + 1) / 5).ceil() * 5);

  @override
  void didUpdateWidget(NamaaTimeField old) {
    super.didUpdateWidget(old);
    if (old.value == widget.value) return;
    final value = widget.value;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_text.text != _write(value)) _text.text = _write(value);
      if (value != null) _shown.value = value;
      _unclear = false;
      _recheck();
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _shown.dispose();
    super.dispose();
  }

  void _recheck() {
    final field = _form.currentState;
    if (field?.hasError ?? false) field!.validate();
  }

  void _set(TimeOfDay? time) {
    _unclear = false;
    _text.text = _write(time);
    if (time != null) _shown.value = time;
    if (time != widget.value) widget.onChanged!(time);
    _recheck();
  }

  TimeOfDay? _understand() {
    final typed = namaaParseTime(_text.text);
    if (typed == null) return null;
    final value = widget.value;
    // The same time typed again keeps the half that the user chose.
    if (value != null &&
        !typed.halfWasTyped &&
        namaaTimeText(value) == namaaTimeText(typed.time)) {
      return value;
    }
    return typed.time;
  }

  void _read() {
    if (widget.onChanged == null) return;
    if (_text.text.trim().isEmpty) {
      if (widget.value != null || _unclear) _set(null);
      return;
    }
    final time = _understand();
    if (time != null) {
      if (time != widget.value || _text.text != _write(time)) _set(time);
      return;
    }
    _unclear = true;
    _form.currentState?.validate();
  }

  @override
  Widget build(BuildContext context) => FormField<TimeOfDay>(
    key: _form,
    enabled: widget.onChanged != null,
    validator: (_) => _unclear ? NamaaStrings.of(context).timeUnclear : null,
    builder: (field) {
      final error = widget.error ?? field.errorText;
      return NamaaDevice.isMobile(context)
          ? _mobile(context, error)
          : _desktop(context, error);
    },
  );

  Widget _mobile(BuildContext context, String? error) {
    final strings = NamaaStrings.of(context);
    final value = widget.value;
    final half = value?.period == DayPeriod.am ? strings.am : strings.pm;
    return NamaaPickerBox(
      label: widget.label,
      value: value == null ? null : '${namaaTimeText(value)} $half',
      placeholder: widget.placeholder,
      icon: NamaaClockIcon(time: value),
      open: _open,
      onTap: _openSheet,
      enabled: widget.onChanged != null,
      help: widget.help,
      error: error,
      style: widget.style,
    );
  }

  Future<void> _openSheet() async {
    if (_open) return;
    final strings = NamaaStrings.of(context);
    var chosen = widget.value ?? _now;
    setState(() => _open = true);
    await showNamaaSheet<void>(
      context,
      title: widget.label,
      builder: (context) =>
          _TimeWheels(start: chosen, onChanged: (time) => chosen = time),
      footer: (context) => NamaaButton(
        label: strings.done,
        expand: true,
        onPressed: () {
          _set(chosen);
          Navigator.of(context).pop();
        },
      ),
      style: widget.menuStyle.openedBy(widget.style),
    );
    if (mounted) setState(() => _open = false);
  }

  Widget _desktop(BuildContext context, String? error) {
    final strings = NamaaStrings.of(context);
    final value = widget.value;
    return NamaaTypedPicker(
      label: widget.label,
      controller: _text,
      placeholder: widget.placeholder ?? '4:52',
      help: widget.help,
      error: error,
      enabled: widget.onChanged != null,
      icon: NamaaClockIcon(time: value),
      openLabel: strings.chooseTime,
      style: widget.style,
      menuStyle: widget.menuStyle,
      beside: value == null || widget.onChanged == null
          ? null
          : _HalfBadge(
              half: value.period,
              onTap: () => _set(
                _withHalf(
                  value,
                  value.period == DayPeriod.am ? DayPeriod.pm : DayPeriod.am,
                ),
              ),
            ),
      onTyped: (_) {
        if (_unclear) {
          _unclear = false;
          _recheck();
        }
        final time = _understand();
        if (time != null) _shown.value = time;
      },
      onRead: _read,
      onArrow: (step) {
        final now = _minutes(_shown.value);
        // To the next or the previous five minutes.
        _set(
          _fromMinutes(
            widget.value == null
                ? now
                : step > 0
                ? (now ~/ 5) * 5 + 5
                : (now / 5).ceil() * 5 - 5,
          ),
        );
      },
      menu: (context, close) => ValueListenableBuilder(
        valueListenable: _shown,
        builder: (context, time, _) => _TimeGrid(
          time: time,
          now: () => _now,
          onChanged: _set,
          onDone: () {
            _set(_shown.value);
            close();
          },
        ),
      ),
    );
  }
}

/// The small switch beside a typed time.
class _HalfBadge extends StatelessWidget {
  const _HalfBadge({required this.half, required this.onTap});

  final DayPeriod half;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final strings = NamaaStrings.of(context);
    final am = half == DayPeriod.am;
    return NamaaPressable(
      onTap: onTap,
      label: am ? strings.morning : strings.evening,
      builder: (context, state) => ExcludeSemantics(
        child: NamaaSurface(
          color: state.pick(
            normal: colors.fill.withValues(alpha: 0),
            hover: colors.fill,
            press: colors.softHover,
          ),
          line: colors.line,
          child: Container(
            constraints: const BoxConstraints(minHeight: NamaaSpace.s4),
            padding: const EdgeInsets.symmetric(horizontal: NamaaSpace.s2),
            child: _HalfWords(
              half: half,
              play: half,
              chosen: true,
              color: colors.text,
              iconSize: NamaaIconSize.xs,
              style: NamaaText.small,
            ),
          ),
        ),
      ),
    );
  }
}

class _HalfWords extends StatelessWidget {
  const _HalfWords({
    required this.half,
    required this.play,
    required this.chosen,
    required this.color,
    required this.iconSize,
    required this.style,
  });

  final DayPeriod half;

  /// Moves the sun or the moon, as in [NamaaActionIcon.play].
  final Object play;
  final bool chosen;
  final Color color;
  final double iconSize;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final strings = NamaaStrings.of(context);
    final am = half == DayPeriod.am;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 6,
      children: [
        NamaaActionIcon(
          am ? NamaaActionIcons.sun : NamaaActionIcons.moon,
          play: play,
          active: chosen && !am,
          size: iconSize,
          color: color,
        ),
        Text(am ? strings.am : strings.pm, style: style.copyWith(color: color)),
      ],
    );
  }
}

/// Morning or evening: two buttons on mobile, one switch on desktop.
class _HalfPicker extends StatelessWidget {
  const _HalfPicker({required this.half, required this.onChanged});

  final DayPeriod half;
  final ValueChanged<DayPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = NamaaColors.of(context);
    final strings = NamaaStrings.of(context);
    final choices = [
      for (final choice in DayPeriod.values)
        NamaaPressable(
          onTap: () {
            if (choice == half) return;
            NamaaHaptics.tick(context);
            onChanged(choice);
          },
          label: choice == DayPeriod.am ? strings.morning : strings.evening,
          button: false,
          checked: choice == half,
          exclusive: true,
          builder: (context, state) {
            final chosen = choice == half;
            return ExcludeSemantics(
              child: NamaaSurface(
                color: chosen
                    ? colors.primary
                    : mobile
                    ? state.pick(normal: colors.fill, press: colors.softPress)
                    : state.pick(
                        normal: colors.fill.withValues(alpha: 0),
                        hover: colors.fill,
                        press: colors.softHover,
                      ),
                child: Container(
                  constraints: mobile
                      ? const BoxConstraints(
                          minWidth: 84,
                          minHeight: NamaaMobile.button,
                        )
                      : const BoxConstraints(
                          minWidth: 52,
                          minHeight: NamaaDesktop.buttonSmall,
                        ),
                  padding: EdgeInsets.symmetric(
                    horizontal: mobile ? NamaaSpace.s3 : 10,
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: _HalfWords(
                      half: choice,
                      play: chosen,
                      chosen: chosen,
                      color: chosen ? colors.onPrimary : colors.text,
                      iconSize: mobile ? NamaaIconSize.sm : NamaaIconSize.xs,
                      style: mobile ? NamaaText.label : NamaaText.labelSmall,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
    ];
    if (mobile) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        spacing: NamaaSpace.s2,
        children: choices,
      );
    }
    return NamaaSurface(
      line: colors.line,
      child: Padding(
        padding: const EdgeInsets.all(NamaaSpace.s1),
        child: Row(mainAxisSize: MainAxisSize.min, children: choices),
      ),
    );
  }
}

class _TimeWheels extends StatefulWidget {
  const _TimeWheels({required this.start, required this.onChanged});

  final TimeOfDay start;
  final ValueChanged<TimeOfDay> onChanged;

  @override
  State<_TimeWheels> createState() => _TimeWheelsState();
}

class _TimeWheelsState extends State<_TimeWheels> {
  late int _hour = widget.start.hour % 12;
  late int _minute = widget.start.minute;
  late DayPeriod _half = widget.start.period;

  void _changed() => widget.onChanged(
    TimeOfDay(hour: _hour + (_half == DayPeriod.pm ? 12 : 0), minute: _minute),
  );

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final strings = NamaaStrings.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final row = scaler.scale(28).clamp(NamaaMobile.wheelRow, double.infinity);
    final width = 56 + scaler.scale(16);
    return Padding(
      padding: const EdgeInsets.all(NamaaSpace.s2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: NamaaSpace.s3,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: 0,
                right: 0,
                height: row,
                child: const NamaaLens(),
              ),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Wheel(
                      label: strings.hour,
                      width: width,
                      row: row,
                      start: (_hour + 11) % 12,
                      values: [for (var i = 1; i <= 12; i++) '$i'],
                      onChanged: (i) {
                        _hour = (i + 1) % 12;
                        _changed();
                      },
                    ),
                    Text(
                      ':',
                      style: NamaaText.title3.copyWith(color: colors.text),
                    ),
                    _Wheel(
                      label: strings.minute,
                      width: width,
                      row: row,
                      start: _minute,
                      values: [
                        for (var i = 0; i < 60; i++) '$i'.padLeft(2, '0'),
                      ],
                      onChanged: (i) {
                        _minute = i;
                        _changed();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          _HalfPicker(
            half: _half,
            onChanged: (half) => setState(() {
              _half = half;
              _changed();
            }),
          ),
        ],
      ),
    );
  }
}

class _Wheel extends StatefulWidget {
  const _Wheel({
    required this.label,
    required this.width,
    required this.row,
    required this.start,
    required this.values,
    required this.onChanged,
  });

  final String label;
  final double width;
  final double row;
  final int start;
  final List<String> values;
  final ValueChanged<int> onChanged;

  @override
  State<_Wheel> createState() => _WheelState();
}

class _WheelState extends State<_Wheel> {
  static const int _rows = 5;
  late final FixedExtentScrollController _scroll = FixedExtentScrollController(
    initialItem: widget.start,
  );
  late int _index = widget.start;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _go(int index) {
    if (index < 0 || index >= widget.values.length) return;
    final duration = NamaaMotion.of(context, NamaaMotion.baseEnter);
    if (duration == Duration.zero) {
      _scroll.jumpToItem(index);
    } else {
      _scroll.animateToItem(
        index,
        duration: duration,
        curve: NamaaMotion.easeEnter,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final last = widget.values.length - 1;
    return Semantics(
      container: true,
      label: widget.label,
      value: widget.values[_index],
      increasedValue: _index < last ? widget.values[_index + 1] : null,
      decreasedValue: _index > 0 ? widget.values[_index - 1] : null,
      onIncrease: _index < last ? () => _go(_index + 1) : null,
      onDecrease: _index > 0 ? () => _go(_index - 1) : null,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) => _go(
            _index + (details.localPosition.dy ~/ widget.row) - _rows ~/ 2,
          ),
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.4, 0.6, 1],
              colors: [
                Color(0x33000000),
                Color(0xFF000000),
                Color(0xFF000000),
                Color(0x33000000),
              ],
            ).createShader,
            child: SizedBox(
              width: widget.width,
              height: widget.row * _rows,
              child: ListWheelScrollView.useDelegate(
                controller: _scroll,
                itemExtent: widget.row,
                physics: const FixedExtentScrollPhysics(),
                // Flat: the design has no curve.
                diameterRatio: 100,
                perspective: 0.0001,
                onSelectedItemChanged: (index) {
                  NamaaHaptics.tick(context);
                  setState(() => _index = index);
                  widget.onChanged(index);
                },
                childDelegate: ListWheelChildBuilderDelegate(
                  childCount: widget.values.length,
                  builder: (context, i) => Center(
                    child: AnimatedDefaultTextStyle(
                      duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
                      curve: NamaaMotion.easeEnter,
                      style: NamaaText.title3.copyWith(
                        height: 1.2,
                        fontSize:
                            NamaaText.title3.fontSize! *
                            (i == _index ? 1.3 : 1),
                        color: i == _index ? colors.text : colors.text2,
                      ),
                      child: Text(widget.values[i]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeGrid extends StatelessWidget {
  const _TimeGrid({
    required this.time,
    required this.now,
    required this.onChanged,
    required this.onDone,
  });

  final TimeOfDay time;
  final TimeOfDay Function() now;
  final ValueChanged<TimeOfDay> onChanged;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final strings = NamaaStrings.of(context);
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final line = BoxDecoration(
      border: Border(top: BorderSide(color: colors.border)),
    );
    void turnHour(int step) => onChanged(
      TimeOfDay(
        hour: (time.hour % 12 + step) % 12 + (time.hour >= 12 ? 12 : 0),
        minute: time.minute,
      ),
    );
    void turnMinute(int step) => onChanged(_fromMinutes(_minutes(time) + step));
    return SizedBox(
      width: NamaaDesktop.timeWidth * 8 + NamaaSpace.s4 + NamaaSpace.s3 * 2,
      child: Padding(
        padding: const EdgeInsets.all(NamaaSpace.s3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, NamaaSpace.s2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _BigNumber(
                          label: strings.hour,
                          text: '$hour',
                          next: '${hour % 12 + 1}',
                          previous: '${(hour + 10) % 12 + 1}',
                          page: 3,
                          onTurn: turnHour,
                          onDone: onDone,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Text(
                            ':',
                            textScaler: _bigScaler(context),
                            style: NamaaText.number.copyWith(
                              color: colors.text,
                            ),
                          ),
                        ),
                        _BigNumber(
                          label: strings.minute,
                          text: '${time.minute}'.padLeft(2, '0'),
                          next: '${(time.minute + 1) % 60}',
                          previous: '${(time.minute - 1) % 60}',
                          page: 10,
                          onTurn: turnMinute,
                          onDone: onDone,
                        ),
                      ],
                    ),
                  ),
                  _HalfPicker(
                    half: time.period,
                    onChanged: (half) => onChanged(_withHalf(time, half)),
                  ),
                ],
              ),
            ),
            DecoratedBox(
              decoration: line,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: NamaaSpace.s2),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    spacing: NamaaSpace.s4,
                    children: [
                      _NumberGrid(
                        label: strings.hour,
                        values: [for (var i = 1; i <= 12; i++) i],
                        pad: 1,
                        chosen: hour,
                        onPick: (value) => onChanged(
                          TimeOfDay(
                            hour: value % 12 + (time.hour >= 12 ? 12 : 0),
                            minute: time.minute,
                          ),
                        ),
                      ),
                      _NumberGrid(
                        label: strings.minute,
                        values: [for (var i = 0; i < 60; i += 5) i],
                        pad: 2,
                        chosen: time.minute,
                        onPick: (value) => onChanged(
                          TimeOfDay(hour: time.hour, minute: value),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            DecoratedBox(
              decoration: line,
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: NamaaSpace.s1,
                        children: [
                          NamaaButton(
                            label: strings.now,
                            kind: NamaaButtonKind.text,
                            small: true,
                            onPressed: () => onChanged(now()),
                          ),
                          NamaaButton(
                            label: strings.inAnHour,
                            kind: NamaaButtonKind.text,
                            small: true,
                            onPressed: () =>
                                onChanged(_fromMinutes(_minutes(now()) + 60)),
                          ),
                        ],
                      ),
                    ),
                    NamaaButton(
                      label: strings.done,
                      small: true,
                      onPressed: onDone,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The big time never grows past 72.
TextScaler _bigScaler(BuildContext context) =>
    MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: 72 / NamaaText.number.fontSize!);

/// A big hour or minute that turns with the arrows and the mouse wheel.
class _BigNumber extends StatelessWidget {
  const _BigNumber({
    required this.label,
    required this.text,
    required this.next,
    required this.previous,
    required this.page,
    required this.onTurn,
    required this.onDone,
  });

  final String label;
  final String text;

  /// What a screen reader says one step up and one step down will be.
  final String next;
  final String previous;

  /// What the page keys add.
  final int page;
  final ValueChanged<int> onTurn;
  final VoidCallback onDone;

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.enter) {
      onDone();
      return KeyEventResult.handled;
    }
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => 1,
      LogicalKeyboardKey.arrowDown => -1,
      LogicalKeyboardKey.pageUp => page,
      LogicalKeyboardKey.pageDown => -page,
      _ => 0,
    };
    if (step == 0) return KeyEventResult.ignored;
    onTurn(step);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final scaler = _bigScaler(context);
    final cell =
        scaler.scale(NamaaText.number.fontSize!) * NamaaText.digitCellLight;
    return Listener(
      onPointerSignal: (event) {
        if (event is! PointerScrollEvent) return;
        GestureBinding.instance.pointerSignalResolver.register(
          event,
          (_) => onTurn(event.scrollDelta.dy > 0 ? 1 : -1),
        );
      },
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _onKey,
        child: Semantics(
          label: label,
          value: text,
          increasedValue: next,
          decreasedValue: previous,
          onIncrease: () => onTurn(1),
          onDecrease: () => onTurn(-1),
          child: NamaaPressable(
            onTap: () {},
            button: false,
            scale: 1,
            cursor: SystemMouseCursors.resizeUpDown,
            radius: NamaaRadius.sm,
            ringGap: -NamaaLine.focus,
            builder: (context, state) => ExcludeSemantics(
              child: NamaaSurface(
                color: state.hovered
                    ? colors.fill
                    : colors.fill.withValues(alpha: 0),
                corners: BorderRadius.circular(NamaaRadius.sm),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: NamaaSpace.s1,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final digit in text.characters)
                        SizedBox(
                          width: cell,
                          child: Text(
                            digit,
                            textAlign: TextAlign.center,
                            textScaler: scaler,
                            style: NamaaText.number.copyWith(
                              color: colors.text,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NumberGrid extends StatefulWidget {
  const _NumberGrid({
    required this.label,
    required this.values,
    required this.pad,
    required this.chosen,
    required this.onPick,
  });

  final String label;
  final List<int> values;
  final int pad;
  final int chosen;
  final ValueChanged<int> onPick;

  @override
  State<_NumberGrid> createState() => _NumberGridState();
}

class _NumberGridState extends State<_NumberGrid> {
  late final List<FocusNode> _nodes = [
    for (final _ in widget.values) FocusNode(),
  ];

  @override
  void dispose() {
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => 1,
      LogicalKeyboardKey.arrowLeft => -1,
      LogicalKeyboardKey.arrowDown => 4,
      LogicalKeyboardKey.arrowUp => -4,
      _ => 0,
    };
    final from = _nodes.indexWhere((node) => node.hasFocus);
    if (step == 0 || from < 0) return KeyEventResult.ignored;
    final next = (from + step) % widget.values.length;
    _nodes[next].requestFocus();
    widget.onPick(widget.values[next]);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final entry = widget.values.indexOf(widget.chosen).clamp(0, 11);
    for (final (i, node) in _nodes.indexed) {
      node.skipTraversal = i != entry;
    }
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.label,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _onKey,
        child: SizedBox(
          width: NamaaDesktop.timeWidth * 4,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: NamaaSpace.s1),
                child: ExcludeSemantics(
                  child: Text(
                    widget.label,
                    style: NamaaText.note.copyWith(color: colors.text2),
                  ),
                ),
              ),
              for (var row = 0; row < 3; row++)
                Row(
                  children: [
                    for (var i = row * 4; i < row * 4 + 4; i++)
                      SizedBox(
                        width: NamaaDesktop.timeWidth,
                        height: NamaaDesktop.timeHeight,
                        child: MediaQuery.withClampedTextScaling(
                          maxScaleFactor: 18 / 14,
                          child: _cell(i),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(int i) {
    final value = widget.values[i];
    final text = '$value'.padLeft(widget.pad, '0');
    return NamaaPressable(
      onTap: () => widget.onPick(value),
      focusNode: _nodes[i],
      label: text,
      button: false,
      checked: value == widget.chosen,
      exclusive: true,
      scale: 1,
      showRing: false,
      builder: (context, state) => NamaaDayFace(
        text: text,
        chosen: value == widget.chosen,
        fills: true,
        state: state,
      ),
    );
  }
}
