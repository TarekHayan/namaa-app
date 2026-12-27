import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// An arrow that leans 6 pixels toward where it leads each time [play]
/// changes.
class NamaaNudgeArrow extends StatefulWidget {
  const NamaaNudgeArrow({
    super.key,
    required this.play,
    this.back = false,
    this.size,
    this.color,
  });

  final Object play;

  /// Points to the start of the line.
  final bool back;
  final double? size;
  final Color? color;

  @override
  State<NamaaNudgeArrow> createState() => _NamaaNudgeArrowState();
}

class _NamaaNudgeArrowState extends State<NamaaNudgeArrow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _move = AnimationController(
    vsync: this,
    duration: NamaaMotion.baseEnter,
  );
  late final Animation<double> _x = TweenSequence([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.0,
        end: 6.0,
      ).chain(CurveTween(curve: NamaaMotion.easeEnter)),
      weight: 45,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 6.0,
        end: 0.0,
      ).chain(CurveTween(curve: NamaaMotion.easeEnter)),
      weight: 55,
    ),
  ]).animate(_move);

  @override
  void didUpdateWidget(NamaaNudgeArrow old) {
    super.didUpdateWidget(old);
    if (old.play != widget.play && !MediaQuery.disableAnimationsOf(context)) {
      _move.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final sign = rtl == widget.back ? 1 : -1;
    return AnimatedBuilder(
      animation: _x,
      builder: (context, child) =>
          Transform.translate(offset: Offset(_x.value * sign, 0), child: child),
      child: NamaaIcon(
        widget.back
            ? PhosphorIconsLight.caretLeft
            : PhosphorIconsLight.caretRight,
        directional: true,
        size: widget.size,
        color: widget.color,
      ),
    );
  }
}
