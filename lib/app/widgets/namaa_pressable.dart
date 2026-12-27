import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';

/// Whether the user is moving with the keyboard now. The focus ring shows only
/// then, never after a click.
abstract final class NamaaKeyboardMode {
  static final ValueNotifier<bool> _active = ValueNotifier(false);
  static int _users = 0;

  static final Set<LogicalKeyboardKey> _moves = {
    LogicalKeyboardKey.tab,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.home,
    LogicalKeyboardKey.end,
  };

  static ValueListenable<bool> get active => _active;

  static void attach() {
    if (_users++ > 0) return;
    _active.value = false;
    HardwareKeyboard.instance.addHandler(_onKey);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  static void detach() {
    if (--_users > 0) return;
    HardwareKeyboard.instance.removeHandler(_onKey);
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
  }

  static bool _onKey(KeyEvent event) {
    if (event is KeyDownEvent && _moves.contains(event.logicalKey)) {
      _active.value = true;
    }
    return false;
  }

  static void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent) _active.value = false;
  }
}

@immutable
class NamaaPressState {
  const NamaaPressState({
    this.enabled = true,
    this.hovered = false,
    this.pressed = false,
    this.ringed = false,
  });

  final bool enabled;
  final bool hovered;
  final bool pressed;

  /// Focused while the user moves with the keyboard.
  final bool ringed;

  /// The value that fits the state, the strongest state first.
  T pick<T>({required T normal, T? hover, T? press, T? disabled}) {
    if (!enabled) return disabled ?? normal;
    if (pressed) return press ?? normal;
    if (hovered) return hover ?? normal;
    return normal;
  }
}

/// The behaviour of everything that can be pressed: mouse, touch, keyboard,
/// screen reader, the shrink while pressed, and the keyboard ring.
class NamaaPressable extends StatefulWidget {
  const NamaaPressable({
    super.key,
    required this.onTap,
    required this.builder,
    this.enabled = true,
    this.onLongPress,
    this.scale = NamaaPress.normal,
    this.radius = NamaaRadius.md,
    this.corners,
    this.ringGap = NamaaLine.focus,
    this.ringColor,
    this.showRing = true,
    this.focusNode,
    this.autofocus = false,
    this.canFocus = true,
    this.cursor,
    this.label,
    this.hint,
    this.button = true,
    this.selected,
    this.checked,
    this.toggled,
    this.exclusive,
    this.minTouch = true,
    this.onHover,
  });

  /// Null for something that shows as normal but ignores presses now.
  final VoidCallback? onTap;
  final Widget Function(BuildContext context, NamaaPressState state) builder;
  final bool enabled;
  final VoidCallback? onLongPress;

  /// 1 keeps the size while pressed.
  final double scale;

  /// Corners of the keyboard ring's element.
  final double radius;

  /// Takes the place of [radius] for an element in another shape.
  final BorderRadiusGeometry? corners;

  /// From the element to its ring. Negative draws the ring inside.
  final double ringGap;
  final Color? ringColor;

  /// False when [builder] draws the ring around a part of itself.
  final bool showRing;
  final FocusNode? focusNode;
  final bool autofocus;

  /// False for a small helper that the keyboard reaches another way.
  final bool canFocus;
  final MouseCursor? cursor;
  final String? label;
  final String? hint;
  final bool button;
  final bool? selected;
  final bool? checked;
  final bool? toggled;

  /// One of several choices that exclude each other.
  final bool? exclusive;

  /// Keeps 48 around small elements of the mobile design.
  final bool minTouch;
  final ValueChanged<bool>? onHover;

  @override
  State<NamaaPressable> createState() => _NamaaPressableState();
}

class _NamaaPressableState extends State<NamaaPressable> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;
  FocusNode? _unreachable;

  @override
  void initState() {
    super.initState();
    NamaaKeyboardMode.attach();
    NamaaKeyboardMode.active.addListener(_modeChanged);
  }

  @override
  void didUpdateWidget(NamaaPressable old) {
    super.didUpdateWidget(old);
    if (!widget.enabled || widget.onTap == null) _pressed = false;
    if (!widget.enabled) _hovered = false;
  }

  @override
  void dispose() {
    NamaaKeyboardMode.active.removeListener(_modeChanged);
    NamaaKeyboardMode.detach();
    _unreachable?.dispose();
    super.dispose();
  }

  void _modeChanged() {
    if (_focused && mounted) setState(() {});
  }

  bool get _active => widget.enabled && widget.onTap != null;

  void _press(bool value) {
    if (mounted && _pressed != value && (_active || !value)) {
      setState(() => _pressed = value);
    }
  }

  void _activate() {
    if (_active) widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final ringed = _focused && widget.enabled && NamaaKeyboardMode.active.value;
    final state = NamaaPressState(
      enabled: widget.enabled,
      hovered: _hovered && !mobile,
      pressed: _pressed,
      ringed: ringed,
    );
    Widget child = widget.builder(context, state);
    if (widget.scale != 1) {
      child = AnimatedScale(
        scale: _pressed && !MediaQuery.disableAnimationsOf(context)
            ? widget.scale
            : 1,
        duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
        curve: NamaaMotion.easeEnter,
        child: child,
      );
    }
    child = CustomPaint(
      foregroundPainter: ringed && widget.showRing
          ? NamaaRingPainter(
              color: widget.ringColor ?? NamaaColors.of(context).text,
              radius: widget.radius,
              corners: widget.corners?.resolve(Directionality.of(context)),
              gap: widget.ringGap,
            )
          : null,
      child: child,
    );
    if (mobile && widget.minTouch) {
      child = ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: NamaaMobile.touch,
          minHeight: NamaaMobile.touch,
        ),
        child: Center(widthFactor: 1, heightFactor: 1, child: child),
      );
    }
    return Semantics(
      container: true,
      button: widget.button,
      enabled: widget.enabled,
      label: widget.label,
      hint: widget.hint,
      selected: widget.selected,
      checked: widget.checked,
      toggled: widget.toggled,
      inMutuallyExclusiveGroup: widget.exclusive,
      onTap: _active ? _activate : null,
      onLongPress: widget.enabled ? widget.onLongPress : null,
      child: FocusableActionDetector(
        enabled: widget.enabled,
        focusNode: widget.canFocus
            ? widget.focusNode
            : _unreachable ??= FocusNode(
                skipTraversal: true,
                canRequestFocus: false,
              ),
        autofocus: widget.autofocus,
        mouseCursor:
            widget.cursor ??
            (_active ? SystemMouseCursors.click : SystemMouseCursors.basic),
        onFocusChange: (value) => setState(() => _focused = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => _activate(),
          ),
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) => _activate(),
          ),
        },
        child: MouseRegion(
          onEnter: (_) => _hover(true),
          onExit: (_) => _hover(false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapDown: _active ? (_) => _press(true) : null,
            onTapUp: _active ? (_) => _press(false) : null,
            onTapCancel: () => _press(false),
            onTap: _active ? _activate : null,
            onLongPress: widget.enabled ? widget.onLongPress : null,
            child: child,
          ),
        ),
      ),
    );
  }

  void _hover(bool value) {
    if (!mounted || !widget.enabled) return;
    widget.onHover?.call(value);
    setState(() => _hovered = value);
  }
}

/// The keyboard ring around an element.
class NamaaRingPainter extends CustomPainter {
  const NamaaRingPainter({
    required this.color,
    required this.radius,
    this.corners,
    this.gap = NamaaLine.focus,
  });

  final Color color;
  final double radius;

  /// Takes the place of [radius].
  final BorderRadius? corners;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    const width = NamaaLine.focus;
    final box = Offset.zero & size;
    final shape =
        corners?.toRRect(box).scaleRadii() ??
        RRect.fromRectAndRadius(
          box,
          Radius.circular(radius.clamp(0.0, size.shortestSide / 2)),
        );
    canvas.drawRRect(
      shape.inflate(gap + width / 2),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
  }

  @override
  bool shouldRepaint(NamaaRingPainter old) =>
      old.color != color ||
      old.radius != radius ||
      old.corners != corners ||
      old.gap != gap;
}
