import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/core/sign_in/code_form.dart';
import 'package:namaa/core/sign_in/stage/account_plan.dart';

/// Where the written email stood in its field: the middle of its left edge,
/// and the size of its letters.
typedef EmailPlace = ({Offset at, double size});

/// The written email of [focus]'s field, as a place inside [page]. Null when it
/// is not to be seen.
EmailPlace? emailInField(
  BuildContext context,
  FocusNode focus,
  GlobalKey page,
) {
  final field = focus.context?.findAncestorStateOfType<EditableTextState>();
  if (field == null) return null;
  final written = field.renderEditable;
  final boxes = written.getBoxesForSelection(
    TextSelection(
      baseOffset: 0,
      extentOffset: field.textEditingValue.text.length,
    ),
  );
  if (boxes.isEmpty) return null;
  final text = boxes
      .map((box) => box.toRect())
      .reduce((all, next) => all.expandToInclude(next))
      .intersect(Offset.zero & written.size);
  if (text.isEmpty) return null;
  final media = MediaQuery.of(context);
  final seen = written.localToGlobal(text.topLeft) & text.size;
  if (seen.top < 0 ||
      seen.bottom > media.size.height - media.viewInsets.bottom) {
    return null;
  }
  final root = page.currentContext!.findRenderObject()! as RenderBox;
  return (
    // The middle of the line, which the boxes of the letters are not around.
    at: root.globalToLocal(
      written.localToGlobal(Offset(text.left, written.size.height / 2)),
    ),
    size: field.widget.style.fontSize!,
  );
}

/// The box of [of], inside [page].
Rect? placeIn(GlobalKey of, GlobalKey page) {
  final box = of.currentContext?.findRenderObject() as RenderBox?;
  final root = page.currentContext?.findRenderObject() as RenderBox?;
  if (box == null || root == null || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero, ancestor: root) & box.size;
}

/// The email on its way from its field into the sentence of the code screen.
/// It is above everything, and takes no touches.
class EmailFlight extends StatelessWidget {
  const EmailFlight({
    super.key,
    required this.email,
    required this.from,
    required this.to,
    required this.onArrived,
  });

  final String email;
  final EmailPlace from;

  /// Null until the code screen is laid out.
  final Rect? to;
  final VoidCallback onArrived;

  @override
  Widget build(BuildContext context) {
    final style = codeEmailStyle(
      context,
      AccountPlan.emailSizes(NamaaDevice.isMobile(context)),
    );
    final small = from.size / style.fontSize!;
    // The top of a line whose middle is that of the written one.
    final start =
        from.at - Offset(0, style.fontSize! * style.height! * small / 2);
    return TweenAnimationBuilder<double>(
      key: ValueKey(to == null),
      tween: Tween(begin: 0, end: to == null ? 0 : 1),
      duration: to == null ? Duration.zero : NamaaMotion.calmEnter,
      curve: NamaaMotion.easeMorph,
      onEnd: to == null ? null : onArrived,
      builder: (context, t, _) {
        final at = Offset.lerp(start, to?.topLeft ?? start, t)!;
        return Positioned(
          left: at.dx,
          top: at.dy,
          width: to?.width,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Transform.scale(
                key: const Key('email_flight'),
                scale: small + (1 - small) * t,
                alignment: Alignment.topLeft,
                child: DefaultTextStyle(
                  style: style,
                  child: Text(email, textDirection: TextDirection.ltr),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
