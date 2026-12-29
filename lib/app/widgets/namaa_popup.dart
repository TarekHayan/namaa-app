import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_scroll.dart';
import 'package:namaa/app/widgets/namaa_words.dart';

/// A glass menu that belongs to something on the screen, in the desktop
/// design. It opens below its owner, or above when there is no room, and
/// closes by a press outside.
class NamaaPopup extends StatefulWidget {
  const NamaaPopup({
    super.key,
    required this.open,
    required this.onClose,
    required this.menu,
    required this.child,
    this.maxWidth,
    this.maxHeight = NamaaDesktop.menuMax,
    this.point,
    this.gap = NamaaSpace.s2,
    this.style = const NamaaStyle(),
  });

  final bool open;
  final VoidCallback onClose;
  final WidgetBuilder menu;
  final Widget child;

  /// Lets the menu take the width of its content up to this. When this and the
  /// width of [style] are null, it is as wide as the owner.
  final double? maxWidth;
  final double maxHeight;

  /// A point inside the owner to open at, such as a right click.
  final Offset? point;
  final double gap;

  /// The menu, not the owner.
  final NamaaStyle style;

  @override
  State<NamaaPopup> createState() => _NamaaPopupState();
}

class _NamaaPopupState extends State<NamaaPopup>
    with SingleTickerProviderStateMixin {
  final OverlayPortalController _portal = OverlayPortalController();
  late final AnimationController _show = AnimationController(
    vsync: this,
    duration: NamaaMotion.baseEnter,
    reverseDuration: NamaaMotion.baseExit,
  )..addStatusListener(_onStatus);
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _show,
    curve: NamaaMotion.easeEnter,
    reverseCurve: NamaaMotion.easeExit.flipped,
  );

  void _onStatus(AnimationStatus status) {
    if (status.isDismissed && !widget.open && _portal.isShowing) {
      _portal.hide();
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.open) _portal.show();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _show
      ..duration = NamaaMotion.of(context, NamaaMotion.baseEnter)
      ..reverseDuration = NamaaMotion.of(context, NamaaMotion.baseExit);
    if (widget.open && _show.isDismissed) _show.forward();
  }

  @override
  void didUpdateWidget(NamaaPopup old) {
    super.didUpdateWidget(old);
    if (old.open == widget.open) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.open) {
        _portal.show();
        _show.forward();
      } else {
        _show.reverse();
      }
    });
  }

  @override
  void dispose() {
    _curve.dispose();
    _show.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TapRegion(
    groupId: this,
    onTapOutside: widget.open ? (_) => widget.onClose() : null,
    child: OverlayPortal.overlayChildLayoutBuilder(
      controller: _portal,
      overlayChildBuilder: _menu,
      child: widget.child,
    ),
  );

  Widget _menu(BuildContext context, OverlayChildLayoutInfo info) {
    var owner = MatrixUtils.transformRect(
      info.childPaintTransform,
      Offset.zero & info.childSize,
    );
    if (widget.point case final point?) {
      owner = owner.topLeft + point & Size.zero;
    }
    final style = widget.style;
    final padded = Padding(
      padding: style.padding ?? const EdgeInsets.all(NamaaSpace.s2),
      child: Builder(builder: widget.menu),
    );
    return CustomSingleChildLayout(
      delegate: _PopupPlace(
        owner: owner,
        width: style.width ?? (widget.maxWidth == null ? owner.width : null),
        maxWidth: widget.maxWidth,
        maxHeight: widget.maxHeight,
        gap: widget.gap,
        direction: Directionality.of(this.context),
      ),
      child: TapRegion(
        groupId: this,
        child: IgnorePointer(
          ignoring: !widget.open,
          child: MatrixTransition(
            animation: _curve,
            onTransform: (t) =>
                Matrix4.translationValues(0, -NamaaSpace.s2 * (1 - t), 0),
            child: NamaaColorScope.above(
              context,
              child: NamaaGlass(
                radius: NamaaRadius.md,
                style: style,
                reveal: _curve,
                child: Material(
                  type: MaterialType.transparency,
                  child: NamaaWords(child: NamaaScroll(child: padded)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PopupPlace extends SingleChildLayoutDelegate {
  _PopupPlace({
    required this.owner,
    required this.width,
    required this.maxWidth,
    required this.maxHeight,
    required this.gap,
    required this.direction,
  });

  final Rect owner;
  final double? width;
  final double? maxWidth;
  final double maxHeight;
  final double gap;
  final TextDirection direction;

  static const double _edge = NamaaSpace.s2;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final screen = constraints.biggest;
    final below = screen.height - owner.bottom - gap - _edge;
    final above = owner.top - gap - _edge;
    final room = below > above ? below : above;
    final wide = (screen.width - _edge * 2).clamp(0.0, double.infinity);
    final fixed = width?.clamp(0.0, wide);
    return BoxConstraints(
      minWidth: fixed ?? 0,
      maxWidth: fixed ?? (maxWidth ?? wide).clamp(0.0, wide),
      maxHeight: room.clamp(0.0, maxHeight),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size child) {
    final fitsBelow = owner.bottom + gap + child.height <= size.height - _edge;
    final start = direction == TextDirection.rtl
        ? owner.right - child.width
        : owner.left;
    final last = size.width - child.width - _edge;
    return Offset(
      start.clamp(_edge, last < _edge ? _edge : last),
      fitsBelow
          ? owner.bottom + gap
          : (owner.top - gap - child.height).clamp(_edge, double.infinity),
    );
  }

  @override
  bool shouldRelayout(_PopupPlace old) =>
      old.owner != owner ||
      old.width != width ||
      old.maxWidth != maxWidth ||
      old.maxHeight != maxHeight ||
      old.direction != direction;
}
