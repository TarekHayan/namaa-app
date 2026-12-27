import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_date_text.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// The month grid. The week starts on Saturday.
///
/// It sits inside the date panel of each design and has no surface of its own.
class NamaaCalendar extends StatefulWidget {
  const NamaaCalendar({
    super.key,
    required this.selected,
    required this.today,
    required this.onPick,
    this.allowPast = false,
    this.twoMonths = false,
    this.style = const NamaaStyle(),
  });

  final DateTime? selected;
  final DateTime today;
  final ValueChanged<DateTime> onPick;
  final bool allowPast;
  final bool twoMonths;

  /// Its accent is the chosen day. Its corners, height and text are those of
  /// every day.
  final NamaaStyle style;

  @override
  State<NamaaCalendar> createState() => NamaaCalendarState();
}

class NamaaCalendarState extends State<NamaaCalendar> {
  late DateTime _reached = widget.selected ?? widget.today;
  late DateTime _month = DateTime(_reached.year, _reached.month);
  bool _choosingMonth = false;

  /// 1 after moving forward in time, -1 after moving back.
  int _direction = 0;
  final Map<DateTime, FocusNode> _nodes = {};

  bool _enabled(DateTime day) =>
      widget.allowPast || !day.isBefore(widget.today);

  bool get _canGoBack {
    if (widget.allowPast) return true;
    return _choosingMonth
        ? _month.year > widget.today.year
        : _month.isAfter(DateTime(widget.today.year, widget.today.month));
  }

  @override
  void didUpdateWidget(NamaaCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selected = widget.selected;
    if (selected != null && selected != oldWidget.selected) {
      _reached = selected;
      _choosingMonth = false;
      _showMonthOf(selected);
    }
  }

  @override
  void dispose() {
    for (final node in _nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  /// Moves the keyboard into the days.
  void focusDay() => _node(_reached).requestFocus();

  FocusNode _node(DateTime day) => _nodes.putIfAbsent(day, FocusNode.new);

  void _showMonthOf(DateTime day) {
    final shift = (day.year - _month.year) * 12 + day.month - _month.month;
    if (shift == 0 || (widget.twoMonths && shift == 1)) return;
    _direction = shift.sign;
    _month = DateTime(
      day.year,
      day.month - (widget.twoMonths && shift > 0 ? 1 : 0),
    );
  }

  void _go(int step) {
    if (step < 0 && !_canGoBack) return;
    setState(() {
      _direction = step;
      _month = _choosingMonth
          ? DateTime(_month.year + step, _month.month)
          : DateTime(_month.year, _month.month + step);
      if (!_choosingMonth) _reached = _firstEnabled(_month);
    });
  }

  DateTime _firstEnabled(DateTime month) =>
      _enabled(month) ? month : widget.today;

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent || _choosingMonth) return KeyEventResult.ignored;
    if (!_nodes.values.any((node) => node.hasFocus)) {
      return KeyEventResult.ignored;
    }
    final forward = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    var next = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => namaaAddDays(_reached, forward),
      LogicalKeyboardKey.arrowLeft => namaaAddDays(_reached, -forward),
      LogicalKeyboardKey.arrowDown => namaaAddDays(_reached, 7),
      LogicalKeyboardKey.arrowUp => namaaAddDays(_reached, -7),
      LogicalKeyboardKey.pageDown => namaaAddMonths(_reached, 1),
      LogicalKeyboardKey.pageUp => namaaAddMonths(_reached, -1),
      _ => null,
    };
    if (next == null) return KeyEventResult.ignored;
    if (!_enabled(next)) next = widget.today;
    setState(() {
      _reached = next!;
      _showMonthOf(next);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focusDay();
    });
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    Widget child;
    if (_choosingMonth) {
      child = _months(context, mobile);
    } else if (mobile) {
      child = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _header(context, _month, previous: true, next: true),
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            excludeFromSemantics: true,
            onHorizontalDragStart: (_) => _dragged = 0,
            onHorizontalDragUpdate: (d) => _dragged += d.delta.dx,
            onHorizontalDragEnd: (_) {
              if (_dragged.abs() <= NamaaSpace.s5) return;
              final rtl = Directionality.of(context) == TextDirection.rtl;
              _go((_dragged > 0) == rtl ? 1 : -1);
            },
            child: _grid(_month),
          ),
        ],
      );
    } else {
      final second = DateTime(_month.year, _month.month + 1);
      child = Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: NamaaSpace.s4,
        children: [
          SizedBox(
            width: NamaaDesktop.month,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _header(
                  context,
                  _month,
                  previous: true,
                  next: !widget.twoMonths,
                ),
                _grid(_month),
              ],
            ),
          ),
          if (widget.twoMonths)
            SizedBox(
              width: NamaaDesktop.month,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _header(context, second, next: true, title: false),
                  _grid(second),
                ],
              ),
            ),
        ],
      );
    }
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: NamaaColorScope.part(
        context,
        colors: widget.style.tinted(NamaaColors.of(context)),
        child: child,
      ),
    );
  }

  double _dragged = 0;

  Widget _header(
    BuildContext context,
    DateTime month, {
    bool previous = false,
    bool next = false,
    bool title = true,
  }) {
    final mobile = NamaaDevice.isMobile(context);
    final strings = NamaaStrings.of(context);
    final colors = widget.style.tinted(NamaaColors.of(context));
    final room = SizedBox.square(
      dimension: mobile ? NamaaMobile.touch : NamaaDesktop.button,
    );
    final text = _choosingMonth
        ? '${month.year}'
        : '${namaaMonthName(context, month.month)} ${month.year}';
    Widget arrow(int step, bool shown) => shown
        ? NamaaIconButton(
            kind: NamaaButtonKind.text,
            small: mobile,
            icon: NamaaIcon(
              step < 0
                  ? PhosphorIconsLight.caretLeft
                  : PhosphorIconsLight.caretRight,
              directional: true,
            ),
            label: _choosingMonth
                ? (step < 0 ? strings.previousYear : strings.nextYear)
                : (step < 0 ? strings.previousMonth : strings.nextMonth),
            onPressed: () => _go(step),
          )
        : room;
    return Padding(
      padding: EdgeInsets.only(bottom: mobile ? 0 : NamaaSpace.s1),
      child: Row(
        children: [
          arrow(-1, previous && _canGoBack),
          Expanded(
            child: Center(
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 20 / 14,
                child: title
                    ? NamaaButton(
                        label: text,
                        kind: NamaaButtonKind.text,
                        onPressed: () =>
                            setState(() => _choosingMonth = !_choosingMonth),
                      )
                    : Text(
                        text,
                        style: NamaaText.labelSmall.copyWith(
                          color: colors.text,
                        ),
                      ),
              ),
            ),
          ),
          arrow(1, next),
        ],
      ),
    );
  }

  Widget _months(BuildContext context, bool mobile) {
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _header(context, _month, previous: true, next: true),
        Padding(
          padding: const EdgeInsets.all(NamaaSpace.s2),
          child: Column(
            spacing: NamaaSpace.s2,
            children: [
              for (var row = 0; row < 4; row++)
                Row(
                  spacing: NamaaSpace.s2,
                  children: [
                    for (var i = row * 3 + 1; i <= row * 3 + 3; i++)
                      Expanded(child: _monthButton(context, i, mobile)),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
    return mobile ? body : SizedBox(width: NamaaDesktop.month, child: body);
  }

  Widget _monthButton(BuildContext context, int month, bool mobile) {
    final last = DateTime(_month.year, month + 1, 0);
    final chosen =
        widget.selected?.year == _month.year && widget.selected?.month == month;
    return Semantics(
      selected: chosen,
      child: NamaaButton(
        label: namaaMonthName(context, month, short: true),
        kind: chosen ? NamaaButtonKind.primary : NamaaButtonKind.secondary,
        small: true,
        expand: true,
        onPressed: _enabled(last)
            ? () => setState(() {
                _direction = 0;
                _month = DateTime(_month.year, month);
                _reached = _firstEnabled(_month);
                _choosingMonth = false;
              })
            : null,
      ),
    );
  }

  Widget _grid(DateTime month) => AnimatedSwitcher(
    duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
    reverseDuration: Duration.zero,
    switchInCurve: NamaaMotion.easeEnter,
    layoutBuilder: (current, _) => current!,
    transitionBuilder: (child, animation) {
      final rtl = Directionality.of(context) == TextDirection.rtl;
      return FadeTransition(
        opacity: animation,
        child: MatrixTransition(
          animation: animation,
          onTransform: (t) => Matrix4.translationValues(
            NamaaSpace.s4 * _direction * (rtl ? -1 : 1) * (1 - t),
            0,
            0,
          ),
          child: child,
        ),
      );
    },
    child: _MonthGrid(
      key: ValueKey(month),
      month: month,
      selected: widget.selected,
      today: widget.today,
      reached: _reached,
      enabled: _enabled,
      node: _node,
      style: widget.style,
      onPick: (day) {
        setState(() => _reached = day);
        widget.onPick(day);
      },
    ),
  );
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    super.key,
    required this.month,
    required this.selected,
    required this.today,
    required this.reached,
    required this.enabled,
    required this.node,
    required this.style,
    required this.onPick,
  });

  final DateTime month;
  final DateTime? selected;
  final DateTime today;
  final DateTime reached;
  final bool Function(DateTime day) enabled;
  final FocusNode Function(DateTime day) node;
  final NamaaStyle style;
  final ValueChanged<DateTime> onPick;

  static const _week = [6, 7, 1, 2, 3, 4, 5];

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = NamaaColors.of(context);
    final circle =
        style.height ?? (mobile ? NamaaMobile.day : NamaaDesktop.day);
    final cell = math.max(
      circle,
      mobile ? NamaaMobile.dayCell : NamaaDesktop.dayCell,
    );
    // Days before the first one, counting from Saturday.
    final lead = (month.weekday - DateTime.saturday) % 7;
    final count = DateTime(month.year, month.month + 1, 0).day;
    final rows = ((lead + count) / 7).ceil();
    final chosen =
        selected != null &&
            selected!.year == month.year &&
            selected!.month == month.month
        ? lead + selected!.day - 1
        : null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 16 / 12,
            child: Row(
              children: [
                for (final day in _week)
                  Expanded(
                    child: Text(
                      namaaWeekdayLetter(context, day),
                      textAlign: TextAlign.center,
                      style: NamaaText.note.copyWith(
                        height: 2,
                        color: colors.text2,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, box) {
            final width = box.maxWidth / 7;
            Offset place(int index) => Offset(
              width * (index % 7) + (width - circle) / 2,
              cell * (index ~/ 7) + (cell - circle) / 2,
            );
            return SizedBox(
              height: rows * cell,
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: mobile ? 22 / 16 : 18 / 14,
                child: Stack(
                  children: [
                    if (chosen != null)
                      _ChosenCircle(
                        place: place(chosen),
                        size: circle,
                        corners: style.cornersOr(circle),
                        color: colors.primary,
                      ),
                    for (var i = 1; i <= count; i++)
                      PositionedDirectional(
                        start: width * ((lead + i - 1) % 7),
                        top: cell * ((lead + i - 1) ~/ 7),
                        width: width,
                        height: cell,
                        child: _day(
                          context,
                          DateTime(month.year, month.month, i),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _day(BuildContext context, DateTime day) {
    final open = enabled(day);
    final focus = node(day)..skipTraversal = day != reached;
    return NamaaPressable(
      enabled: open,
      onTap: () => onPick(day),
      focusNode: focus,
      selected: day == selected,
      label: namaaLongDate(context, day),
      scale: 1,
      minTouch: false,
      showRing: false,
      builder: (context, state) => NamaaDayFace(
        text: '${day.day}',
        chosen: day == selected,
        today: day == today,
        state: state,
        style: style,
      ),
    );
  }
}

/// The number of a day, an hour or a minute, in a circle.
class NamaaDayFace extends StatelessWidget {
  const NamaaDayFace({
    super.key,
    required this.text,
    required this.chosen,
    required this.state,
    this.today = false,
    this.fills = false,
    this.style = const NamaaStyle(),
  });

  final String text;
  final bool chosen;
  final bool today;
  final NamaaPressState state;

  /// Draws the black circle too. In a month it slides on its own.
  final bool fills;

  /// The same as in [NamaaCalendar].
  final NamaaStyle style;

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = NamaaColors.of(context);
    final size = style.height ?? (mobile ? NamaaMobile.day : NamaaDesktop.day);
    final color = !state.enabled
        // The gray is chosen for the approved primary only.
        ? (chosen && colors.primary != colors.text
              ? colors.onPrimary2
              : colors.text3)
        : chosen
        ? colors.onPrimary
        : colors.text;
    final fill = chosen
        ? (fills ? colors.primary : null)
        : state.pick(normal: null, hover: colors.fill, press: colors.softPress);
    return ExcludeSemantics(
      child: Center(
        child: AnimatedScale(
          scale: state.pressed && !MediaQuery.disableAnimationsOf(context)
              ? NamaaPress.small
              : 1,
          duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
          curve: NamaaMotion.easeEnter,
          child: CustomPaint(
            foregroundPainter: state.ringed
                ? NamaaRingPainter(
                    color: colors.text,
                    radius: size,
                    corners: style.corners?.resolve(Directionality.of(context)),
                    gap: 1,
                  )
                : null,
            child: AnimatedContainer(
              duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
              width: size,
              height: size,
              decoration: BoxDecoration(
                borderRadius: style.cornersOr(size),
                color: fill ?? colors.text.withValues(alpha: 0),
                border: state.hovered && !chosen && !state.pressed
                    ? Border.all(color: colors.line)
                    : null,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    text,
                    textDirection: TextDirection.ltr,
                    style: style
                        .words(mobile ? NamaaText.label : NamaaText.labelSmall)
                        .copyWith(color: color),
                  ),
                  if (!state.enabled)
                    SizedBox(
                      width: NamaaIconSize.sm,
                      height: NamaaLine.border,
                      child: ColoredBox(color: color),
                    ),
                  if (today)
                    Positioned(
                      bottom: mobile ? 4 : 2,
                      child: SizedBox.square(
                        dimension: 4,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Slides between two days of a month, and grows when it first appears.
class _ChosenCircle extends StatelessWidget {
  const _ChosenCircle({
    required this.place,
    required this.size,
    required this.corners,
    required this.color,
  });

  final Offset place;
  final double size;
  final BorderRadiusGeometry corners;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final duration = NamaaMotion.of(context, NamaaMotion.baseEnter);
    return AnimatedPositionedDirectional(
      duration: duration,
      curve: NamaaMotion.easeEnter,
      start: place.dx,
      top: place.dy,
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.4, end: 1),
        duration: duration,
        curve: NamaaMotion.easeEnter,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: DecoratedBox(
          decoration: BoxDecoration(borderRadius: corners, color: color),
        ),
      ),
    );
  }
}
