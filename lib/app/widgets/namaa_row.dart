import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_card.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_nudge.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_strike.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/app/widgets/namaa_tip.dart';
import 'package:namaa/app/widgets/namaa_toggle.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// Something to do with a row: a swipe shows it on mobile, the mouse on
/// desktop.
@immutable
class NamaaRowAction {
  const NamaaRowAction.edit({required this.onPressed, this.label})
    : icon = NamaaActionIcons.pencil,
      deletes = false;

  /// The trash shuts and the row folds, then [onPressed] runs. There is no
  /// question before it, so offer to undo it after. It runs even when the row
  /// has left the screen by then, so check a context before using it.
  const NamaaRowAction.delete({required this.onPressed, this.label})
    : icon = NamaaActionIcons.trash,
      deletes = true;

  final NamaaActionIcons icon;

  /// "Edit" or "Delete" when null.
  final String? label;
  final VoidCallback onPressed;
  final bool deletes;
}

/// A line in a list. Give each row a key, so its state stays with it.
class NamaaRow extends StatefulWidget {
  const NamaaRow({
    super.key,
    required this.title,
    this.description,
    this.warning,
    this.icon,
    this.onTap,
    this.value,
    this.selected,
    this.toggled,
    this.onToggled,
    this.done,
    this.onDone,
    this.lastLeft = false,
    this.marks = const [],
    this.current = false,
    this.enabled = true,
    this.loading = false,
    this.error,
    this.actions = const [],
    this.style = const NamaaStyle(),
  }) : assert(
         (value != null ? 1 : 0) +
                 (selected != null ? 1 : 0) +
                 (toggled != null ? 1 : 0) +
                 (done != null ? 1 : 0) <=
             1,
         'A row ends with one thing only.',
       ),
       assert((done == null) == (onDone == null), 'One needs the other.'),
       assert(done == null || icon == null, 'The check box is there.'),
       assert(
         done != null || identical(marks, const <IconData>[]),
         'Marks are for tasks.',
       );

  final String title;
  final String? description;

  /// The start of [description], in the color of a problem.
  final String? warning;
  final Widget? icon;

  /// Alone it leads somewhere, and the row ends with an arrow.
  final VoidCallback? onTap;

  /// Words at the end of the row.
  final String? value;

  /// The row is a choice, with a check mark when it is chosen.
  final bool? selected;

  /// The row is a switch.
  final bool? toggled;
  final ValueChanged<bool>? onToggled;

  /// The row can be finished: a check box of its own is at the start, and a
  /// line crosses the title when it is done.
  final bool? done;
  final ValueChanged<bool>? onDone;

  /// Finishing it leaves nothing to do, which feels different.
  final bool lastLeft;

  /// Small icons at the end of a row that can be finished.
  final List<IconData> marks;

  /// The row that is open beside the list.
  final bool current;
  final bool enabled;
  final bool loading;

  /// Takes the place of [description], and says how to fix the problem.
  final String? error;
  final List<NamaaRowAction> actions;

  /// Its accent is the color of what is chosen, on or done. What it leaves out
  /// comes from the style of the group.
  final NamaaStyle style;

  @override
  State<NamaaRow> createState() => _NamaaRowState();
}

class _NamaaRowState extends State<NamaaRow> with TickerProviderStateMixin {
  /// How far the row is moved toward the start of the line.
  late final AnimationController _swipe = AnimationController.unbounded(
    vsync: this,
  );

  /// The height that is left while the row goes.
  late final AnimationController _fold = AnimationController(
    vsync: this,
    duration: NamaaMotion.baseEnter,
    value: 1,
  );
  _GroupState? _group;
  double _finger = 0;
  bool _passed = false;
  bool _deleting = false;

  /// The words go toward the trash while its lid is open.
  late final AnimationController _going = AnimationController(
    vsync: this,
    duration: NamaaActionIcons.trash.duration,
  );

  /// The place in [NamaaRow.actions] of the one whose icon is moving.
  int? _running;
  bool _hovered = false;
  bool _focusInside = false;
  int _presses = 0;

  double get _room =>
      widget.actions.length * (NamaaMobile.swipeAction + NamaaSize.rowGap);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final group = context.findAncestorStateOfType<_GroupState>();
    if (group != _group) {
      _group?.opened.removeListener(_otherOpened);
      _group = group?..opened.addListener(_otherOpened);
    }
  }

  @override
  void dispose() {
    _group?.opened.removeListener(_otherOpened);
    _swipe.dispose();
    _fold.dispose();
    _going.dispose();
    super.dispose();
  }

  void _otherOpened() {
    if (_group!.opened.value != this && _swipe.value > 0) _settle(0);
  }

  void _settle(double to) {
    _finger = to;
    _swipe.animateTo(
      to,
      duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
      curve: NamaaMotion.easeEnter,
    );
  }

  void _drag(double delta) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    _finger = (_finger + (rtl ? delta : -delta)).clamp(0.0, double.infinity);
    // Past the end the row follows a fifth of the way.
    _swipe.value = _finger > _room ? _room + (_finger - _room) / 5 : _finger;
    final passed = _finger > _room / 2;
    if (passed != _passed) {
      _passed = passed;
      NamaaHaptics.tick(context);
    }
  }

  void _release() {
    _passed = false;
    final opens = _finger > _room / 2;
    if (opens) _group?.opened.value = this;
    _settle(opens ? _room : 0);
  }

  Future<void> _run(NamaaRowAction action) async {
    if (_running != null || !widget.enabled) return;
    final still = MediaQuery.disableAnimationsOf(context);
    setState(() => _running = widget.actions.indexOf(action));
    if (!action.deletes) {
      if (!still) await Future<void>.delayed(NamaaTiming.actionOpen);
      if (!mounted) return;
      setState(() => _running = null);
      _settle(0);
      action.onPressed();
      return;
    }
    setState(() => _deleting = true);
    if (!still) {
      _going.forward(from: 0);
      await Future<void>.delayed(NamaaTiming.trashShut);
    }
    if (mounted) {
      NamaaHaptics.medium(context);
      if (!still) {
        try {
          await _fold.reverse().orCancel;
        } on TickerCanceled {
          // The user left the page. What they deleted still goes.
        }
      }
    }
    action.onPressed();
    if (!mounted) return;
    // The row comes back whole if its owner kept it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _fold.value = 1;
      _swipe.value = 0;
      _going.value = 0;
      setState(() {
        _deleting = false;
        _running = null;
      });
    });
  }

  void _tap() {
    if (_swipe.value > 0) {
      _settle(0);
      return;
    }
    if (widget.toggled != null) {
      NamaaHaptics.light(context);
      widget.onToggled!(!widget.toggled!);
      return;
    }
    setState(() => _presses++);
    widget.onTap!();
  }

  void _finish() {
    if (!widget.done!) {
      widget.lastLeft
          ? NamaaHaptics.success(context)
          : NamaaHaptics.light(context);
    }
    widget.onDone!(!widget.done!);
  }

  /// Presses apart from the rest of the row.
  Widget _checkBox(BuildContext context, bool mobile) => NamaaPressable(
    enabled: widget.enabled,
    onTap: _deleting ? null : _finish,
    label: NamaaStrings.of(context).markDone,
    button: false,
    checked: widget.done,
    scale: 1,
    minTouch: false,
    showRing: false,
    builder: (context, state) => CustomPaint(
      foregroundPainter: state.ringed
          ? _BoxRing(
              NamaaColors.of(context).text,
              mobile ? NamaaMobile.check : NamaaDesktop.check,
              mobile ? NamaaRadius.mobileCheck : NamaaRadius.desktopCheck,
            )
          : null,
      child: SizedBox.square(
        dimension: mobile ? NamaaMobile.touch : NamaaDesktop.round,
        child: Center(
          child: NamaaToggleMark(
            kind: NamaaToggleKind.check,
            value: widget.done!,
            state: state,
          ),
        ),
      ),
    ),
  );

  bool get _canTap =>
      !_deleting &&
      !widget.loading &&
      (widget.onTap != null ||
          (widget.toggled != null && widget.onToggled != null));

  NamaaStyle _style(BuildContext context) =>
      widget.style.or(_RowPlace.of(context).style);

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    Widget row = _canTap || !widget.enabled || _swipe.value > 0
        ? NamaaPressable(
            enabled: widget.enabled,
            onTap: _canTap ? _tap : null,
            scale: 1,
            minTouch: false,
            button: widget.toggled == null,
            toggled: widget.toggled,
            selected: widget.selected,
            showRing: false,
            builder: _face,
          )
        : Builder(
            builder: (context) => _face(context, const NamaaPressState()),
          );
    if (widget.actions.isNotEmpty) {
      row = mobile ? _mobileActions(row) : _desktopActions(row);
    }
    return AnimatedBuilder(
      animation: _fold,
      // A row that moves draws itself again, not the whole page.
      child: RepaintBoundary(
        child: NamaaColorScope.part(
          context,
          colors: _style(context)
              .filled(NamaaColors.of(context), enabled: widget.enabled),
          child: row,
        ),
      ),
      builder: (context, child) => _fold.value == 1
          ? child!
          : ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: NamaaMotion.easeEnter.flipped
                    .transform(_fold.value)
                    .clamp(0.0, 1.0),
                child: Opacity(opacity: _fold.value, child: child),
              ),
            ),
    );
  }

  Widget _mobileActions(Widget row) {
    final actions = AnimatedBuilder(
      animation: _swipe,
      builder: (context, _) {
        final shown = _swipe.value > 0;
        return Visibility(
          visible: shown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: NamaaSize.rowGap,
            children: [
              for (final (i, action) in widget.actions.indexed)
                _SwipeButton(
                  action: action,
                  shown: _swipe.value > NamaaSpace.s2,
                  playing: _running == i,
                  onPressed: () => _run(action),
                ),
            ],
          ),
        );
      },
    );
    return GestureDetector(
      excludeFromSemantics: true,
      onHorizontalDragStart: widget.enabled ? (_) => _swipe.stop() : null,
      onHorizontalDragUpdate: widget.enabled ? (d) => _drag(d.delta.dx) : null,
      onHorizontalDragEnd: widget.enabled ? (_) => _release() : null,
      onHorizontalDragCancel: widget.enabled ? _release : null,
      child: Semantics(
        customSemanticsActions: {
          if (widget.enabled)
            for (final action in widget.actions)
              CustomSemanticsAction(label: _name(context, action)): () =>
                  _run(action),
        },
        child: TapRegion(
          onTapOutside: (_) {
            if (_swipe.value > 0 && !_deleting) _settle(0);
          },
          child: Stack(
            children: [
              Positioned.fill(child: actions),
              AnimatedBuilder(
                animation: _swipe,
                child: row,
                builder: (context, child) => Transform.translate(
                  offset: Offset(
                    Directionality.of(context) == TextDirection.rtl
                        ? _swipe.value
                        : -_swipe.value,
                    0,
                  ),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _desktopActions(Widget row) {
    final shown = widget.enabled && (_hovered || _focusInside || _deleting);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (inside) => setState(
          () => _focusInside = inside && NamaaKeyboardMode.active.value,
        ),
        child: Stack(
          children: [
            row,
            PositionedDirectional(
              top: 0,
              bottom: 0,
              end: NamaaSpace.s2,
              child: IgnorePointer(
                ignoring: !shown,
                child: ExcludeFocus(
                  excluding: !widget.enabled,
                  child: AnimatedOpacity(
                    opacity: shown ? 1 : 0,
                    duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
                    child: Row(
                      spacing: NamaaSize.rowGap,
                      children: [
                        for (final (i, action) in widget.actions.indexed)
                          _HoverButton(
                            action: action,
                            playing: _running == i,
                            onPressed: () => _run(action),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _face(BuildContext context, NamaaPressState state) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = NamaaColors.of(context);
    final style = _style(context);
    final chosen = widget.selected ?? false;
    final text = !state.enabled
        ? colors.text3
        : chosen
        ? colors.onPrimary
        : colors.text;
    final note = !state.enabled
        ? colors.text3
        : chosen
        ? colors.onPrimary2
        : colors.text2;
    final noteStyle = mobile ? NamaaText.small : NamaaText.note;
    final circle = mobile ? NamaaMobile.rowCircle : NamaaDesktop.rowCircle;
    final hovered = state.hovered || (_hovered && !mobile);
    final place = _RowPlace.of(context);
    final titleStyle = style
        .words(
          mobile
              ? NamaaText.label.copyWith(fontWeight: FontWeight.w400)
              : NamaaText.small,
        )
        .copyWith(color: text);
    final box = widget.done != null;
    final content = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight:
            style.height ??
            (mobile
                ? NamaaMobile.listRow
                : box
                ? NamaaDesktop.taskRow
                : NamaaDesktop.listRow),
      ),
      child: Padding(
        padding:
            style.padding ??
            EdgeInsetsDirectional.fromSTEB(
              box
                  ? (mobile ? NamaaSpace.s1 : NamaaSpace.s2)
                  : mobile || widget.icon == null
                  ? NamaaSpace.s3
                  : NamaaSpace.s2,
              mobile ? 12 : NamaaSpace.s2,
              mobile && !box ? NamaaSpace.s4 : NamaaSpace.s3,
              mobile ? 12 : NamaaSpace.s2,
            ),
        child: Row(
          spacing: box
              ? NamaaSpace.s1
              : mobile
              ? NamaaSpace.s3
              : 12,
          children: [
            if (box) _checkBox(context, mobile),
            if (widget.icon != null)
              SizedBox.square(
                dimension: circle,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: state.enabled ? colors.card : null,
                  ),
                  child: IconTheme.merge(
                    data: IconThemeData(
                      size:
                          style.iconSize ??
                          (mobile ? NamaaIconSize.md : NamaaIconSize.sm),
                      color: state.enabled ? colors.text : colors.text3,
                    ),
                    child: Center(child: widget.icon),
                  ),
                ),
              ),
            Expanded(
              child: _Going(
                motion: _going,
                child: widget.loading
                    ? NamaaLoadingWords(style: noteStyle)
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (box)
                            NamaaStrike(
                              widget.title,
                              done: widget.done!,
                              style: titleStyle,
                            )
                          else
                            Text(widget.title, style: titleStyle),
                          if (widget.error != null)
                            NamaaProblemWords(widget.error!, style: noteStyle)
                          else if (widget.description != null ||
                              widget.warning != null)
                            Text.rich(
                              TextSpan(
                                children: [
                                  if (widget.warning != null)
                                    TextSpan(
                                      text: widget.warning,
                                      style: TextStyle(color: colors.danger),
                                    ),
                                  TextSpan(text: widget.description),
                                ],
                              ),
                              style: noteStyle.copyWith(color: note),
                            ),
                        ],
                      ),
              ),
            ),
            if (!widget.loading)
              AnimatedOpacity(
                opacity:
                    !mobile &&
                        widget.actions.isNotEmpty &&
                        (_hovered || _focusInside)
                    ? 0
                    : 1,
                duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
                child: _end(context, state, note),
              ),
          ],
        ),
      ),
    );
    return AnimatedBuilder(
      animation: _swipe,
      child: content,
      builder: (context, content) {
        final corners =
            style.corners ?? place.corners(swiped: _swipe.value > 0);
        return CustomPaint(
          foregroundPainter: state.ringed || widget.current
              ? _RowRing(
                  colors.text,
                  corners.resolve(Directionality.of(context)),
                )
              : null,
          child: NamaaSurface(
            corners: corners,
            color: !state.enabled
                ? null
                : chosen
                ? (state.pressed
                      ? colors.primaryPress
                      : hovered && _canTap
                      ? colors.primaryHover
                      : colors.primary)
                : state.pressed
                ? colors.softPress
                : hovered && (_canTap || widget.actions.isNotEmpty)
                ? colors.softHover
                : colors.fill,
            line: !state.enabled
                ? colors.line
                : widget.error != null
                ? colors.danger
                : style.line,
            lineWidth: widget.error != null && state.enabled
                ? NamaaLine.active
                : style.lineWidth ?? NamaaLine.border,
            dashed: !state.enabled,
            child: content!,
          ),
        );
      },
    );
  }

  Widget _end(BuildContext context, NamaaPressState state, Color color) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = NamaaColors.of(context);
    if (widget.toggled != null) {
      return NamaaToggleMark(
        kind: NamaaToggleKind.toggle,
        value: widget.toggled!,
        state: state,
      );
    }
    if (widget.selected != null) {
      return NamaaCheckMark(
        shown: widget.selected!,
        size: mobile ? NamaaIconSize.md : NamaaIconSize.sm,
        color: state.enabled ? colors.onPrimary : colors.text3,
      );
    }
    if (widget.value != null) {
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 160),
        child: Text(
          widget.value!,
          style: (mobile ? NamaaText.small : NamaaText.note).copyWith(
            color: color,
          ),
        ),
      );
    }
    if (widget.done != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: NamaaSpace.s2,
        children: [
          for (final mark in widget.marks)
            NamaaIcon(mark, size: NamaaIconSize.xs, color: color),
        ],
      );
    }
    if (widget.onTap != null) {
      return NamaaNudgeArrow(
        play: _presses,
        size: mobile ? NamaaIconSize.sm : NamaaIconSize.xs,
        color: color,
      );
    }
    return const SizedBox.shrink();
  }
}

String _name(BuildContext context, NamaaRowAction action) {
  final strings = NamaaStrings.of(context);
  return action.label ?? (action.deletes ? strings.delete : strings.edit);
}

/// The words of a row on their way to the trash: they move, shrink and fade
/// between three and seven tenths of the time.
class _Going extends StatelessWidget {
  const _Going({required this.motion, required this.child});

  final Animation<double> motion;
  final Widget child;

  static const double _far = 28;
  static const double _small = 0.94;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: motion,
    child: child,
    builder: (context, child) {
      final t = const Interval(
        0.3,
        0.72,
      ).transform(Curves.easeInOut.transform(motion.value));
      final toEnd = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
      return Opacity(
        opacity: 1 - t,
        child: Transform.translate(
          offset: Offset(toEnd * _far * t, 0),
          child: Transform.scale(scale: 1 - (1 - _small) * t, child: child),
        ),
      );
    },
  );
}

class _SwipeButton extends StatelessWidget {
  const _SwipeButton({
    required this.action,
    required this.shown,
    required this.playing,
    required this.onPressed,
  });

  final NamaaRowAction action;
  final bool shown;
  final bool playing;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final color = action.deletes ? colors.danger : colors.text;
    final duration = NamaaMotion.of(context, NamaaMotion.fastEnter);
    return AnimatedOpacity(
      opacity: shown ? 1 : 0,
      duration: duration,
      child: AnimatedScale(
        scale: shown ? 1 : NamaaPress.small,
        duration: duration,
        curve: NamaaMotion.easeEnter,
        child: NamaaPressable(
          onTap: onPressed,
          minTouch: false,
          canFocus: false,
          radius: NamaaRadius.sm,
          builder: (context, state) => NamaaSurface(
            color: state.pick(normal: colors.fill, press: colors.softPress),
            corners: BorderRadius.circular(NamaaRadius.sm),
            child: SizedBox(
              width: NamaaMobile.swipeAction,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: NamaaSpace.s1,
                    children: [
                      NamaaActionIcon(action.icon, play: playing, color: color),
                      Text(
                        _name(context, action),
                        style: NamaaText.caption.copyWith(color: color),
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

class _HoverButton extends StatelessWidget {
  const _HoverButton({
    required this.action,
    required this.playing,
    required this.onPressed,
  });

  final NamaaRowAction action;
  final bool playing;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final name = _name(context, action);
    return NamaaPressable(
      onTap: onPressed,
      label: name,
      scale: NamaaPress.small,
      ringGap: 1,
      builder: (context, state) => NamaaTip(
        text: name,
        visible: state.hovered || state.ringed,
        child: NamaaSurface(
          color: state.pick(
            normal: colors.card.withValues(alpha: 0),
            hover: colors.card,
            press: colors.softPress,
          ),
          child: SizedBox.square(
            dimension: NamaaDesktop.buttonSmall,
            child: Center(
              child: NamaaActionIcon(
                action.icon,
                play: playing,
                size: NamaaIconSize.xs,
                color:
                    action.deletes && (state.hovered || state.ringed || playing)
                    ? colors.danger
                    : colors.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rows that belong together, with a name above them.
class NamaaRowGroup extends StatefulWidget {
  const NamaaRowGroup({
    super.key,
    this.title,
    required this.children,
    this.style = const NamaaStyle(),
  }) : count = null,
       builder = null;

  /// For a group that can be long. It goes in the lists of a [NamaaPage], and
  /// builds only the rows near the screen.
  const NamaaRowGroup.long({
    super.key,
    this.title,
    required int this.count,
    required IndexedWidgetBuilder this.builder,
    this.style = const NamaaStyle(),
  }) : children = const [];

  final String? title;
  final List<Widget> children;
  final int? count;
  final IndexedWidgetBuilder? builder;

  /// For every row in it. What a row's own style gives comes first.
  final NamaaStyle style;

  @override
  State<NamaaRowGroup> createState() => _GroupState();
}

class _GroupState extends State<NamaaRowGroup> {
  /// The row whose actions a swipe has shown. One at a time.
  final ValueNotifier<Object?> opened = ValueNotifier(null);

  @override
  void dispose() {
    opened.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final head = widget.title == null ? 0 : 1;
    final builder = widget.builder;
    if (builder != null) {
      return SliverList.builder(
        itemCount: head + widget.count!,
        itemBuilder: (context, i) => i < head
            ? _title(context)
            : _place(i - head, widget.count!, builder(context, i - head)),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (head == 1) _title(context),
        for (final (i, child) in widget.children.indexed)
          _place(i, widget.children.length, child),
      ],
    );
  }

  Widget _title(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: NamaaSpace.s4, bottom: NamaaSpace.s2),
    child: Semantics(
      header: true,
      child: Text(
        widget.title!,
        style: NamaaText.caption.copyWith(color: NamaaColors.of(context).text2),
      ),
    ),
  );

  Widget _place(int i, int count, Widget row) => Padding(
    key: row.key == null ? null : ValueKey(row.key),
    padding: EdgeInsets.only(bottom: i < count - 1 ? NamaaSize.rowGap : 0),
    child: _RowPlace(
      first: i == 0,
      last: i == count - 1,
      style: widget.style,
      child: row,
    ),
  );
}

/// Where a row is in its group, which decides the corners, and the style of the
/// group.
class _RowPlace extends InheritedWidget {
  const _RowPlace({
    this.first = true,
    this.last = true,
    this.style = const NamaaStyle(),
    required super.child,
  });

  final bool first;
  final bool last;
  final NamaaStyle style;

  static _RowPlace of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RowPlace>() ??
      const _RowPlace(child: SizedBox.shrink());

  BorderRadiusDirectional corners({required bool swiped}) {
    const outer = Radius.circular(NamaaRadius.md);
    const inner = Radius.circular(NamaaRadius.sm);
    return BorderRadiusDirectional.only(
      topStart: first && !swiped ? outer : inner,
      bottomStart: last && !swiped ? outer : inner,
      topEnd: first || swiped ? outer : inner,
      bottomEnd: last || swiped ? outer : inner,
    );
  }

  @override
  bool updateShouldNotify(_RowPlace old) =>
      old.first != first || old.last != last || old.style != style;
}

/// The keyboard ring around the check box, which is smaller than its touch
/// area.
class _BoxRing extends CustomPainter {
  _BoxRing(this.color, this.box, this.radius);

  final Color color;
  final double box;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: box,
        height: box,
      ),
      Radius.circular(radius),
    ).inflate(NamaaLine.focus * 1.5),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = NamaaLine.focus,
  );

  @override
  bool shouldRepaint(_BoxRing old) => old.color != color || old.box != box;
}

class _RowRing extends CustomPainter {
  _RowRing(this.color, this.corners);

  final Color color;
  final BorderRadius corners;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
    corners
        .toRRect(Offset.zero & size)
        .scaleRadii()
        .deflate(NamaaLine.focus / 2),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = NamaaLine.focus,
  );

  @override
  bool shouldRepaint(_RowRing old) =>
      old.color != color || old.corners != corners;
}
