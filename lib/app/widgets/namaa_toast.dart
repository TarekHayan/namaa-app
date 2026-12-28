import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_sheet.dart';
import 'package:namaa/l10n/namaa_strings.dart';

enum NamaaToastKind { info, success, error }

/// A quick message that says what happened, without stopping the user.
@immutable
class NamaaToast {
  const NamaaToast(
    this.text, {
    this.kind = NamaaToastKind.info,
    this.icon,
    this.onUndo,
    this.style = const NamaaStyle(),
  });

  final String text;
  final NamaaToastKind kind;
  final Widget? icon;

  /// Adds the button that takes the action back.
  final VoidCallback? onUndo;

  /// Its accent is the icon, but the icon of an error stays red.
  final NamaaStyle style;

  Duration get time => kind == NamaaToastKind.error || onUndo != null
      ? NamaaTiming.toastLong
      : NamaaTiming.toast;
}

/// Shows the toasts above [child]. One around the whole app is enough.
class NamaaToasts extends StatefulWidget {
  const NamaaToasts({super.key, required this.child});

  final Widget child;

  static void show(BuildContext context, NamaaToast toast) =>
      of(context).show(toast);

  static NamaaToastsState of(BuildContext context) =>
      context.findAncestorStateOfType<NamaaToastsState>()!;

  static NamaaToastsState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<NamaaToastsState>();

  @override
  State<NamaaToasts> createState() => NamaaToastsState();
}

class _Entry {
  _Entry(this.toast);

  final NamaaToast toast;
  final GlobalKey<_ToastCardState> key = GlobalKey();
  bool leaving = false;
  double height = 0;
}

class NamaaToastsState extends State<NamaaToasts> {
  /// The newest is last.
  final List<_Entry> _entries = [];
  bool _open = false;
  bool _hidden = false;

  static const int _most = 3;

  void show(NamaaToast toast) {
    setState(() => _entries.add(_Entry(toast)));
    switch (toast.kind) {
      case NamaaToastKind.success:
        NamaaHaptics.success(context);
      case NamaaToastKind.error:
        NamaaHaptics.error(context);
      case NamaaToastKind.info:
    }
    final staying = _entries.where((e) => !e.leaving).toList();
    if (staying.length > _most) _leave(staying.first);
    // The places above the new toast need its height.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(_measure);
    });
  }

  void _measure() {
    for (final entry in _entries) {
      entry.height = entry.key.currentContext?.size?.height ?? entry.height;
    }
  }

  /// Hides the toasts and holds their time while something covers their place.
  set hidden(bool value) {
    if (value != _hidden) setState(() => _hidden = value);
  }

  void _leave(_Entry entry) {
    if (entry.leaving || !mounted) return;
    setState(() => entry.leaving = true);
  }

  void _gone(_Entry entry) {
    if (!mounted) return;
    setState(() {
      _entries.remove(entry);
      if (_entries.isEmpty) _open = false;
    });
  }

  void _setOpen(bool open) {
    if (open != _open) setState(() => _open = open);
  }

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final bottom = !mobile
        ? NamaaSpace.s4
        : keyboard > 0
        ? keyboard + NamaaSpace.s2
        : (namaaSystemBar(context) > 0
                  ? NamaaMobile.dockBottomButtons
                  : NamaaMobile.dockBottom) +
              NamaaMobile.dock +
              NamaaSpace.s2;
    final staying = _entries.where((e) => !e.leaving).toList();
    final cards = <Widget>[];
    var lift = 0.0;
    for (final (i, entry) in staying.reversed.indexed) {
      cards.add(
        _ToastCard(
          key: entry.key,
          toast: entry.toast,
          lift: _open ? lift : NamaaSpace.s2 * i,
          scale: _open ? 1 : 1 - 0.05 * i,
          front: i == 0 || _open,
          held: _open || _hidden,
          leaving: false,
          onLeave: () => _leave(entry),
          onGone: () => _gone(entry),
        ),
      );
      lift += entry.height + NamaaSpace.s2;
    }
    for (final entry in _entries.where((e) => e.leaving)) {
      cards.add(
        _ToastCard(
          key: entry.key,
          toast: entry.toast,
          lift: null,
          scale: null,
          front: true,
          held: true,
          leaving: true,
          onLeave: () {},
          onGone: () => _gone(entry),
        ),
      );
    }
    return Stack(
      children: [
        widget.child,
        if (_entries.isNotEmpty)
          PositionedDirectional(
            start: mobile ? NamaaSpace.s3 : null,
            end: mobile ? NamaaSpace.s3 : NamaaSpace.s4,
            width: mobile ? null : NamaaDesktop.toast,
            top: 0,
            bottom: bottom,
            child: IgnorePointer(
              ignoring: _hidden,
              child: ExcludeFocus(
                excluding: _hidden,
                child: AnimatedOpacity(
                  opacity: _hidden ? 0 : 1,
                  duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
                  child: Focus(
                    canRequestFocus: false,
                    skipTraversal: true,
                    onFocusChange: mobile ? null : _setOpen,
                    child: MouseRegion(
                      opaque: false,
                      hitTestBehavior: HitTestBehavior.deferToChild,
                      onEnter: mobile ? null : (_) => _setOpen(true),
                      onExit: mobile ? null : (_) => _setOpen(false),
                      child: Material(
                        type: MaterialType.transparency,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.bottomCenter,
                          children: [
                            // Keeps the mouse inside between two toasts.
                            if (_open)
                              Listener(
                                behavior: HitTestBehavior.opaque,
                                child: SizedBox(
                                  width: double.infinity,
                                  height: lift,
                                ),
                              ),
                            ...cards.reversed,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ToastCard extends StatefulWidget {
  const _ToastCard({
    super.key,
    required this.toast,
    required this.lift,
    required this.scale,
    required this.front,
    required this.held,
    required this.leaving,
    required this.onLeave,
    required this.onGone,
  });

  final NamaaToast toast;

  /// How far above the bottom. Null keeps the last place.
  final double? lift;
  final double? scale;

  /// Its words show, and it takes presses.
  final bool front;

  /// Its time does not run.
  final bool held;
  final bool leaving;
  final VoidCallback onLeave;
  final VoidCallback onGone;

  @override
  State<_ToastCard> createState() => _ToastCardState();
}

class _ToastCardState extends State<_ToastCard> with TickerProviderStateMixin {
  late final AnimationController _show = AnimationController(
    vsync: this,
    duration: NamaaMotion.baseEnter,
    reverseDuration: NamaaMotion.baseExit,
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _show,
    curve: NamaaMotion.easeEnter,
    reverseCurve: NamaaMotion.easeExit.flipped,
  );

  /// The time that is spent. Reducing motion does not change it.
  late final AnimationController _life = AnimationController(
    vsync: this,
    duration: widget.toast.time,
    animationBehavior: AnimationBehavior.preserve,
  );
  double _lift = 0;
  double _scale = 1;
  double _pull = 0;
  bool _pulling = false;

  @override
  void initState() {
    super.initState();
    _keepPlace();
    _life.addStatusListener((status) {
      if (status.isCompleted) widget.onLeave();
    });
    if (!widget.held) _life.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _show
      ..duration = NamaaMotion.of(context, NamaaMotion.baseEnter)
      ..reverseDuration = NamaaMotion.of(context, NamaaMotion.baseExit);
    if (_show.isDismissed && !widget.leaving) _show.forward();
  }

  void _keepPlace() {
    _lift = widget.lift ?? _lift;
    _scale = widget.scale ?? _scale;
  }

  @override
  void didUpdateWidget(_ToastCard old) {
    super.didUpdateWidget(old);
    _keepPlace();
    if (widget.held != old.held) {
      widget.held ? _life.stop() : _life.forward();
    }
    if (widget.leaving && !old.leaving) {
      _show.reverse().whenComplete(widget.onGone);
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _show.dispose();
    _life.dispose();
    super.dispose();
  }

  void _drop() {
    if (_pull > NamaaMobile.toastSwipe) {
      widget.onLeave();
      return;
    }
    setState(() {
      _pull = 0;
      _pulling = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    Widget card = NamaaGlass(
      radius: NamaaRadius.md,
      style: widget.toast.style,
      reveal: _curve,
      child: Builder(builder: _content),
    );
    if (mobile) {
      card = GestureDetector(
        excludeFromSemantics: true,
        onVerticalDragUpdate: (d) => setState(() {
          _pulling = true;
          _pull = math.max(0, _pull + d.delta.dy);
        }),
        onVerticalDragEnd: (_) => _drop(),
        onVerticalDragCancel: _drop,
        child: card,
      );
    }
    return IgnorePointer(
      ignoring: !widget.front || widget.leaving,
      child: ExcludeFocus(
        excluding: !widget.front || widget.leaving,
        child: ExcludeSemantics(
          excluding: !widget.front,
          child: AnimatedContainer(
            duration: _pulling
                ? Duration.zero
                : NamaaMotion.of(context, NamaaMotion.baseEnter),
            curve: NamaaMotion.easeEnter,
            transformAlignment: Alignment.center,
            transform: Matrix4.translationValues(0, _pull - _lift, 0)
              ..scaleByDouble(_scale, _scale, 1, 1),
            child: AnimatedBuilder(
              animation: _curve,
              builder: (context, child) => Transform.translate(
                offset: Offset(
                  0,
                  (1 - _curve.value) *
                      (widget.leaving ? 12 : NamaaMobile.sheetRise),
                ),
                child: child,
              ),
              child: card,
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = NamaaColors.of(context);
    final toast = widget.toast;
    final style = toast.style;
    final (icon, color) = switch (toast.kind) {
      NamaaToastKind.info => (toast.icon, style.accent ?? colors.text),
      NamaaToastKind.success => (
        toast.icon ??
            const NamaaActionIcon(NamaaActionIcons.check, playOnShow: true),
        style.accent ?? colors.success,
      ),
      NamaaToastKind.error => (
        toast.icon ??
            const NamaaActionIcon(NamaaActionIcons.warning, playOnShow: true),
        colors.danger,
      ),
    };
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: double.infinity,
        minHeight:
            style.height ??
            (mobile ? NamaaMobile.toast : NamaaDesktop.toastHeight),
      ),
      child: AnimatedOpacity(
        opacity: widget.front ? 1 : 0,
        duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
        child: Padding(
          padding:
              style.padding ??
              const EdgeInsetsDirectional.fromSTEB(
                20,
                NamaaSpace.s2,
                NamaaSpace.s2,
                NamaaSpace.s2,
              ),
          child: Row(
            spacing: 12,
            children: [
              if (icon != null)
                IconTheme.merge(
                  data: IconThemeData(
                    size: style.iconSize ?? NamaaIconSize.sm,
                    color: color,
                  ),
                  child: icon,
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(0, 4, 12, 4),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      toast.text,
                      style: style
                          .words(NamaaText.labelSmall)
                          .copyWith(color: colors.text),
                    ),
                  ),
                ),
              ),
              if (toast.onUndo != null)
                _UndoButton(
                  life: _life,
                  onPressed: () {
                    widget.onLeave();
                    toast.onUndo!();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UndoButton extends StatelessWidget {
  const _UndoButton({required this.life, required this.onPressed});

  final Animation<double> life;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => NamaaButton(
    label: NamaaStrings.of(context).undo,
    kind: NamaaButtonKind.secondary,
    small: true,
    style: NamaaStyle(
      height: NamaaDevice.isMobile(context) ? null : NamaaDesktop.toastButton,
    ),
    onPressed: onPressed,
    icon: SizedBox.square(
      dimension: NamaaIconSize.sm,
      child: CustomPaint(
        painter: _TimeRing(life, NamaaColors.of(context)),
        child: const Center(
          child: NamaaActionIcon(
            NamaaActionIcons.undo,
            playOnShow: true,
            size: 11,
          ),
        ),
      ),
    ),
  );
}

/// The circle around the undo arrow that empties as the time goes.
class _TimeRing extends CustomPainter {
  _TimeRing(this.life, this.colors) : super(repaint: life);

  final Animation<double> life;
  final NamaaColors colors;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawArc(
    (Offset.zero & size).deflate(0.75),
    -math.pi / 2,
    -2 * math.pi * (1 - life.value),
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = colors.text,
  );

  @override
  bool shouldRepaint(_TimeRing old) => old.life != life || old.colors != colors;
}
