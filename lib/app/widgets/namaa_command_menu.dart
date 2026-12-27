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
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_scroll.dart';
import 'package:namaa/app/widgets/namaa_shortcut.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// Something to do with an existing thing.
@immutable
class NamaaCommand {
  const NamaaCommand({
    required this.label,
    required this.onRun,
    this.icon,
    this.motion,
    this.shortcut,
    this.deletes = false,
  });

  final String label;

  /// Runs after the menu has closed. Null disables the command. A command that
  /// [deletes] asks the user first.
  final VoidCallback? onRun;

  /// A still icon, when there is no [motion].
  final IconData? icon;

  /// An icon that shows what the command means when it is chosen.
  final NamaaActionIcons? motion;

  /// Works while the thing has the keyboard, and shows on desktop.
  final NamaaShortcut? shortcut;

  /// Red, last, and after a line.
  final bool deletes;
}

/// Gives [child] its commands: a long press on mobile, a right click or
/// Shift F10 on desktop.
class NamaaCommandMenu extends StatefulWidget {
  const NamaaCommandMenu({
    super.key,
    required this.commands,
    this.style = const NamaaStyle(),
    required this.child,
  });

  final List<NamaaCommand> commands;

  /// The same as in [openNamaaMenu].
  final NamaaStyle style;
  final Widget child;

  @override
  State<NamaaCommandMenu> createState() => _NamaaCommandMenuState();
}

class _NamaaCommandMenuState extends State<NamaaCommandMenu> {
  bool _open = false;
  Offset _down = Offset.zero;
  bool _moved = false;

  Future<void> _show({Offset? point, bool keyboard = false}) async {
    if (_open || widget.commands.isEmpty) return;
    setState(() => _open = true);
    await openNamaaMenu(
      context,
      widget.commands,
      point: point,
      keyboard: keyboard,
      style: widget.style,
    );
    if (mounted) setState(() => _open = false);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.contextMenu ||
        (event.logicalKey == LogicalKeyboardKey.f10 &&
            HardwareKeyboard.instance.isShiftPressed)) {
      _show(keyboard: true);
      return KeyEventResult.handled;
    }
    return _runShortcut(context, widget.commands, event)
        ? KeyEventResult.handled
        : KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    if (!NamaaDevice.isMobile(context)) {
      return Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _onKey,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onSecondaryTapUp: (d) => _show(point: d.globalPosition),
          child: widget.child,
        ),
      );
    }
    return Listener(
      onPointerDown: (e) {
        _down = e.position;
        _moved = false;
      },
      onPointerMove: (e) {
        // A finger that moves this far wants to scroll.
        if ((e.position - _down).distance > NamaaSpace.s2) _moved = true;
      },
      child: RawGestureDetector(
        gestures: {
          LongPressGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
                () =>
                    LongPressGestureRecognizer(duration: NamaaTiming.longPress),
                (recognizer) => recognizer.onLongPress = () {
                  if (_moved) return;
                  NamaaHaptics.tick(context);
                  _show();
                },
              ),
        },
        child: AnimatedScale(
          scale: _open ? NamaaMobile.lifted : 1,
          duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
          curve: NamaaMotion.easeEnter,
          child: widget.child,
        ),
      ),
    );
  }
}

/// The three dots that open the same commands.
class NamaaMoreButton extends StatelessWidget {
  const NamaaMoreButton({
    super.key,
    required this.commands,
    this.kind = NamaaButtonKind.secondary,
    this.small = false,
    this.style = const NamaaStyle(),
    this.menuStyle = const NamaaStyle(),
  });

  final List<NamaaCommand> commands;
  final NamaaButtonKind kind;
  final bool small;

  /// The same as in [NamaaIconButton].
  final NamaaStyle style;

  /// The same as in [openNamaaMenu].
  final NamaaStyle menuStyle;

  @override
  Widget build(BuildContext context) => NamaaIconButton(
    icon: const NamaaIcon(PhosphorIconsLight.dotsThree),
    label: NamaaStrings.of(context).moreActions,
    kind: kind,
    small: small,
    style: style,
    onPressed: () => openNamaaMenu(
      context,
      commands,
      keyboard: NamaaKeyboardMode.active.value,
      style: menuStyle,
    ),
  );
}

bool _runShortcut(
  BuildContext context,
  List<NamaaCommand> commands,
  KeyEvent event,
) {
  for (final command in commands) {
    if (command.onRun != null &&
        (command.shortcut?.matches(context, event) ?? false)) {
      command.onRun!();
      return true;
    }
  }
  return false;
}

/// Opens [commands] below the widget of [context], or at [point].
Future<void> openNamaaMenu(
  BuildContext context,
  List<NamaaCommand> commands, {
  Offset? point,
  bool keyboard = false,

  /// The menu. Its height, text and icon size are those of each command.
  NamaaStyle style = const NamaaStyle(),
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final box = context.findRenderObject()! as RenderBox;
  final screen = navigator.context.findRenderObject()! as RenderBox;
  final owner = point != null
      ? screen.globalToLocal(point) & Size.zero
      : MatrixUtils.transformRect(
          box.getTransformTo(screen),
          Offset.zero & box.size,
        );
  final chosen = await navigator.push(
    _MenuRoute(
      commands: commands,
      owner: owner,
      gap: point == null ? NamaaSpace.s2 : 0,
      keyboard: keyboard,
      mobile: NamaaDevice.isMobile(context),
      scrim: NamaaColors.of(context).scrim,
      closeLabel: NamaaStrings.of(context).close,
      still: MediaQuery.disableAnimationsOf(context),
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      tint: NamaaTint.carry(context),
      style: style,
    ),
  );
  chosen?.onRun?.call();
}

class _MenuRoute extends PopupRoute<NamaaCommand> {
  _MenuRoute({
    required this.commands,
    required this.owner,
    required this.gap,
    required this.keyboard,
    required this.mobile,
    required this.scrim,
    required this.closeLabel,
    required this.still,
    required this.themes,
    required this.tint,
    required this.style,
  });

  final List<NamaaCommand> commands;
  final Rect owner;
  final double gap;
  final bool keyboard;
  final bool mobile;
  final Color scrim;
  final String closeLabel;
  final bool still;
  final CapturedThemes themes;
  final Widget Function(Widget child) tint;
  final NamaaStyle style;

  @override
  Color? get barrierColor => mobile ? scrim : null;

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => closeLabel;

  @override
  Duration get transitionDuration =>
      still ? Duration.zero : NamaaMotion.baseEnter;

  @override
  Duration get reverseTransitionDuration =>
      still ? Duration.zero : NamaaMotion.baseExit;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final safe = MediaQuery.viewPaddingOf(context);
    const edge = NamaaSpace.s2;
    return themes.wrap(
      CustomSingleChildLayout(
        delegate: _MenuPlace(
          owner: owner,
          gap: gap,
          width:
              style.width ??
              (mobile ? NamaaMobile.menuWidth : NamaaDesktop.menuWidth),
          edges: EdgeInsets.fromLTRB(
            edge,
            safe.top + edge,
            edge,
            safe.bottom + edge,
          ),
          direction: Directionality.of(context),
        ),
        child: tint(
          _Menu(
            commands: commands,
            keyboard: keyboard,
            route: animation,
            style: style,
          ),
        ),
      ),
    );
  }
}

class _MenuPlace extends SingleChildLayoutDelegate {
  _MenuPlace({
    required this.owner,
    required this.gap,
    required this.width,
    required this.edges,
    required this.direction,
  });

  final Rect owner;
  final double gap;
  final double width;
  final EdgeInsets edges;
  final TextDirection direction;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final room = constraints.deflate(edges).biggest;
    return BoxConstraints(
      minWidth: width.clamp(0, room.width),
      maxWidth: width.clamp(0, room.width),
      maxHeight: room.height,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size child) {
    final last = size.width - edges.right - child.width;
    final atRight = owner.right - child.width;
    final atLeft = owner.left;
    final fitsRight = atRight >= edges.left;
    final fitsLeft = atLeft <= last;
    // From the start of the owner, or from its end when there is no room.
    final x = direction == TextDirection.rtl
        ? (fitsRight || !fitsLeft ? atRight : atLeft)
        : (fitsLeft || !fitsRight ? atLeft : atRight);
    final lowest = size.height - edges.bottom - child.height;
    final below = owner.bottom + gap;
    final y = below <= lowest ? below : owner.top - gap - child.height;
    return Offset(
      x.clamp(edges.left, last < edges.left ? edges.left : last),
      y.clamp(edges.top, lowest < edges.top ? edges.top : lowest),
    );
  }

  @override
  bool shouldRelayout(_MenuPlace old) =>
      old.owner != owner ||
      old.gap != gap ||
      old.width != width ||
      old.edges != edges ||
      old.direction != direction;
}

class _Menu extends StatefulWidget {
  const _Menu({
    required this.commands,
    required this.keyboard,
    required this.route,
    required this.style,
  });

  final List<NamaaCommand> commands;
  final bool keyboard;
  final Animation<double> route;
  final NamaaStyle style;

  @override
  State<_Menu> createState() => _MenuState();
}

class _MenuState extends State<_Menu> {
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: widget.route,
    curve: NamaaMotion.easeEnter,
    reverseCurve: NamaaMotion.easeExit.flipped,
  );
  late final List<NamaaCommand> _all = [
    ...widget.commands.where((c) => !c.deletes),
    ...widget.commands.where((c) => c.deletes),
  ];
  late int _current = widget.keyboard
      ? _all.indexWhere((c) => c.onRun != null)
      : -1;
  int? _chosen;

  @override
  void dispose() {
    _curve.dispose();
    super.dispose();
  }

  Future<void> _choose(int i) async {
    if (_chosen != null || _all[i].onRun == null) return;
    setState(() => _chosen = i);
    if (!MediaQuery.disableAnimationsOf(context)) {
      await Future<void>.delayed(NamaaTiming.commandClose);
    }
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.of(context).pop(_all[i]);
    }
  }

  void _step(int by, {int? from}) {
    if (_all.every((c) => c.onRun == null)) return;
    var i = from ?? _current;
    do {
      i = (i + by) % _all.length;
    } while (_all[i].onRun == null);
    setState(() => _current = i);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        _step(1);
      case LogicalKeyboardKey.arrowUp:
        _step(-1, from: _current < 0 ? 0 : null);
      case LogicalKeyboardKey.home:
        _step(1, from: -1);
      case LogicalKeyboardKey.end:
        _step(-1, from: 0);
      case LogicalKeyboardKey.enter ||
          LogicalKeyboardKey.numpadEnter ||
          LogicalKeyboardKey.space:
        if (_current >= 0) _choose(_current);
      case LogicalKeyboardKey.escape || LogicalKeyboardKey.tab:
        Navigator.of(context).pop();
      default:
        final i = _all.indexWhere(
          (c) => c.shortcut?.matches(context, event) ?? false,
        );
        if (i < 0) return KeyEventResult.ignored;
        _choose(i);
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Focus(
    autofocus: true,
    onKeyEvent: _onKey,
    child: MatrixTransition(
      animation: _curve,
      onTransform: (t) =>
          Matrix4.translationValues(0, -NamaaSpace.s2 * (1 - t), 0),
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: NamaaStrings.of(context).moreActions,
        child: NamaaGlass(
          radius: NamaaRadius.md,
          style: widget.style,
          reveal: _curve,
          child: Material(
            type: MaterialType.transparency,
            child: NamaaScroll(
              padding:
                  widget.style.padding ?? const EdgeInsets.all(NamaaSpace.s2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, command) in _all.indexed) ...[
                    if (command.deletes && i > 0 && !_all[i - 1].deletes)
                      const _Line(),
                    _CommandRow(
                      command: command,
                      current: i == _current,
                      playing: i == _chosen,
                      style: widget.style,
                      onHover: () => setState(() => _current = i),
                      onTap: () => _choose(i),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line();

  @override
  Widget build(BuildContext context) => Container(
    height: NamaaLine.border,
    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: NamaaSpace.s1),
    color: NamaaColors.of(context).glassLine.withValues(alpha: 0.35),
  );
}

class _CommandRow extends StatelessWidget {
  const _CommandRow({
    required this.command,
    required this.current,
    required this.playing,
    required this.style,
    required this.onHover,
    required this.onTap,
  });

  final NamaaCommand command;
  final bool current;
  final bool playing;
  final NamaaStyle style;
  final VoidCallback onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = NamaaColors.of(context);
    final enabled = command.onRun != null;
    final color = !enabled
        ? colors.text3
        : command.deletes
        ? colors.danger
        : colors.text;
    final size =
        style.iconSize ?? (mobile ? NamaaIconSize.md : NamaaIconSize.sm);
    final shortcut = mobile ? null : command.shortcut;
    return NamaaPressable(
      enabled: enabled,
      onTap: onTap,
      canFocus: false,
      minTouch: false,
      scale: 1,
      onHover: (over) {
        if (over) onHover();
      },
      builder: (context, state) => CustomPaint(
        foregroundPainter: current && NamaaKeyboardMode.active.value
            ? NamaaRingPainter(
                color: colors.text,
                radius: NamaaRadius.row,
                gap: -NamaaLine.focus,
              )
            : null,
        child: NamaaSurface(
          color: state.pressed
              ? colors.softPress
              : current && enabled
              ? colors.fill
              : colors.fill.withValues(alpha: 0),
          corners: BorderRadius.circular(NamaaRadius.row),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  style.height ??
                  (mobile ? NamaaMobile.touch : NamaaDesktop.menuRow),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: mobile ? 10 : 7,
              ),
              child: Row(
                spacing: 12,
                children: [
                  if (command.motion != null)
                    NamaaActionIcon(
                      command.motion!,
                      play: playing,
                      size: size,
                      color: color,
                    )
                  else if (command.icon != null)
                    NamaaIcon(command.icon!, size: size, color: color),
                  Expanded(
                    child: Text(
                      command.label,
                      style: style
                          .words(mobile ? NamaaText.body : NamaaText.small)
                          .copyWith(color: color),
                    ),
                  ),
                  if (shortcut != null)
                    ExcludeSemantics(
                      child: Text(
                        shortcut.text(context),
                        textDirection: TextDirection.ltr,
                        style: NamaaText.note.copyWith(
                          color: enabled ? colors.text2 : colors.text3,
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
