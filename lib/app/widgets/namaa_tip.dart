import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_text.dart';

/// The name of an icon, shown near it in the desktop design.
///
/// It never takes the mouse, and screen readers skip it: the icon has the same
/// name already.
class NamaaTip extends StatefulWidget {
  const NamaaTip({
    super.key,
    required this.text,
    required this.visible,
    this.beside = false,
    this.shortcut,
    required this.child,
  });

  final String text;
  final String? shortcut;
  final bool visible;

  /// Toward the end of the line instead of above.
  final bool beside;
  final Widget child;

  @override
  State<NamaaTip> createState() => _NamaaTipState();
}

class _NamaaTipState extends State<NamaaTip>
    with SingleTickerProviderStateMixin {
  final OverlayPortalController _portal = OverlayPortalController();
  late final AnimationController _show =
      AnimationController(vsync: this, duration: NamaaMotion.fastEnter)
        ..addStatusListener((status) {
          if (status.isDismissed && _portal.isShowing) _portal.hide();
        });

  @override
  void didUpdateWidget(NamaaTip old) {
    super.didUpdateWidget(old);
    if (old.visible == widget.visible) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _show.duration = NamaaMotion.of(context, NamaaMotion.fastEnter);
      if (widget.visible) {
        _portal.show();
        _show.forward();
      } else {
        _show.reverse();
      }
    });
  }

  @override
  void dispose() {
    _show.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => OverlayPortal.overlayChildLayoutBuilder(
    controller: _portal,
    overlayChildBuilder: (context, info) {
      final colors = NamaaColors.of(this.context);
      final target = MatrixUtils.transformRect(
        info.childPaintTransform,
        Offset.zero & info.childSize,
      );
      return IgnorePointer(
        child: ExcludeSemantics(
          child: CustomSingleChildLayout(
            delegate: _TipPlace(
              target,
              beside: widget.beside,
              direction: Directionality.of(context),
            ),
            child: FadeTransition(
              opacity: CurvedAnimation(
                parent: _show,
                curve: NamaaMotion.easeEnter,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.text,
                  borderRadius: BorderRadius.circular(NamaaRadius.tip),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: NamaaSpace.s2,
                    vertical: NamaaSpace.s1,
                  ),
                  child: Text.rich(
                    TextSpan(
                      text: widget.text,
                      children: [
                        if (widget.shortcut != null)
                          TextSpan(
                            text: '   ${widget.shortcut}',
                            style: TextStyle(color: colors.onPrimary2),
                          ),
                      ],
                    ),
                    style: NamaaText.note.copyWith(
                      color: colors.bg,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
    child: widget.child,
  );
}

class _TipPlace extends SingleChildLayoutDelegate {
  _TipPlace(this.target, {required this.beside, required this.direction});

  final Rect target;
  final bool beside;
  final TextDirection direction;

  static const double _gap = NamaaSpace.s2;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size child) {
    if (beside) {
      return Offset(
        direction == TextDirection.rtl
            ? target.left - _gap - child.width
            : target.right + _gap,
        target.center.dy - child.height / 2,
      );
    }
    final above = target.top - _gap - child.height;
    final maxX = size.width - child.width - _gap;
    return Offset(
      (target.center.dx - child.width / 2).clamp(
        _gap,
        maxX < _gap ? _gap : maxX,
      ),
      above >= _gap ? above : target.bottom + _gap,
    );
  }

  @override
  bool shouldRelayout(_TipPlace old) =>
      old.target != target || old.beside != beside;
}
