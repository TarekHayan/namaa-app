import 'dart:math' as math;

import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// A number that flips when it changes: up from below when it grows, down from
/// above when it shrinks.
class NamaaRollingNumber extends StatefulWidget {
  const NamaaRollingNumber(
    this.value, {
    super.key,
    this.suffix = '',
    required this.style,
  });

  final int value;
  final String suffix;
  final TextStyle style;

  @override
  State<NamaaRollingNumber> createState() => _NamaaRollingNumberState();
}

class _NamaaRollingNumberState extends State<NamaaRollingNumber> {
  bool _grew = true;

  @override
  void didUpdateWidget(NamaaRollingNumber old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _grew = widget.value > old.value;
  }

  @override
  Widget build(BuildContext context) => ClipRect(
    child: AnimatedSwitcher(
      duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
      switchInCurve: NamaaMotion.easeEnter,
      switchOutCurve: NamaaMotion.easeEnter.flipped,
      transitionBuilder: (child, animation) {
        final entering = child.key == ValueKey(widget.value);
        final from = _grew == entering ? 0.7 : -0.7;
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: Offset(0, from),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: Text(
        '${NumberFormat.decimalPattern('en').format(widget.value)}'
        '${widget.suffix}',
        key: ValueKey(widget.value),
        textDirection: TextDirection.ltr,
        style: widget.style,
      ),
    ),
  );
}

/// How much is done, from 0 to 1.
class NamaaProgressBar extends StatelessWidget {
  const NamaaProgressBar({
    super.key,
    required this.value,
    this.thin = false,
    this.label,
    this.style = const NamaaStyle(),
  });

  final double value;
  final bool thin;

  /// What is being measured, for screen readers.
  final String? label;

  /// Its color is the whole bar, and its accent the part that is done.
  final NamaaStyle style;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final height =
        style.height ?? (thin ? NamaaSize.progressThin : NamaaSize.progress);
    final shape = style.cornersOr(height);
    final done = value.clamp(0.0, 1.0);
    return Semantics(
      label: label,
      value: '${(done * 100).round()}%',
      child: SizedBox(
        width: style.width ?? double.infinity,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: style.color ?? colors.softPress,
            borderRadius: shape,
            border: style.line == null
                ? null
                : Border.all(
                    color: style.line!,
                    width: style.lineWidth ?? NamaaLine.border,
                  ),
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: done),
            duration: NamaaMotion.of(context, NamaaMotion.calmEnter),
            curve: NamaaMotion.easeEnter,
            builder: (context, part, _) => FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: part,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: style.accent ?? colors.primary,
                  borderRadius: shape,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The same as a circle, with the percentage inside.
class NamaaProgressRing extends StatelessWidget {
  const NamaaProgressRing({
    super.key,
    required this.value,
    this.small = false,
    this.label,
    this.style = const NamaaStyle(),
  });

  final double value;
  final bool small;
  final String? label;

  /// Its color is the whole circle and its accent the part that is done. The
  /// width of the line is how thick they are.
  final NamaaStyle style;

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = NamaaColors.of(context);
    final size =
        style.height ??
        (mobile
            ? (small ? NamaaMobile.ringSmall : NamaaMobile.ring)
            : (small ? NamaaDesktop.ringSmall : NamaaDesktop.ring));
    final done = value.clamp(0.0, 1.0);
    final percent = (done * 100).round();
    final words = style.words(
      small
          ? NamaaText.caption
          : mobile
          ? NamaaText.title2
          : NamaaText.title3,
    );
    return Semantics(
      label: label,
      value: '$percent%',
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: done),
            duration: NamaaMotion.of(context, NamaaMotion.calmEnter),
            curve: NamaaMotion.easeEnter,
            builder: (context, part, child) => CustomPaint(
              painter: _RingPainter(
                part: part,
                // The approved ring is drawn on a board of its mobile size.
                stroke:
                    style.lineWidth ??
                    (small
                        ? size * 4 / NamaaMobile.ringSmall
                        : size * 8 / NamaaMobile.ring),
                back: style.color ?? colors.softPress,
                front: style.accent ?? colors.primary,
              ),
              child: child,
            ),
            child: Center(
              child: small && percent == 100
                  ? NamaaActionIcon(
                      NamaaActionIcons.check,
                      playOnShow: true,
                      size: style.iconSize ?? NamaaIconSize.sm,
                      color: style.textColor,
                    )
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding:
                            style.padding ?? EdgeInsets.all(small ? 6 : 12),
                        child: NamaaRollingNumber(
                          percent,
                          suffix: '%',
                          style: words.copyWith(
                            color: style.textColor ?? colors.text,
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

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.part,
    required this.stroke,
    required this.back,
    required this.front,
  });

  final double part;
  final double stroke;
  final Color back;
  final Color front;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(box, paint..color = back);
    if (part > 0) {
      canvas.drawArc(
        box,
        -math.pi / 2,
        2 * math.pi * part,
        false,
        paint..color = front,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.part != part ||
      old.stroke != stroke ||
      old.back != back ||
      old.front != front;
}

/// A name, its progress in words, and the bar below them.
class NamaaProgressLine extends StatelessWidget {
  const NamaaProgressLine({
    super.key,
    required this.label,
    required this.value,
    this.words,
    this.stopped = false,
    this.thin = false,
    this.style = const NamaaStyle(),
  });

  final String label;
  final double value;

  /// Such as "3 of 5". The percentage when null.
  final String? words;

  /// It cannot go on until the user tries again.
  final bool stopped;
  final bool thin;

  /// The same as in [NamaaProgressBar], and the words above it.
  final NamaaStyle style;

  @override
  Widget build(BuildContext context) {
    final colors = style.tinted(NamaaColors.of(context));
    final strings = NamaaStrings.of(context);
    final done = value >= 1 && !stopped;
    final (icon, text, color) = stopped
        ? (
            PhosphorIconsLight.warningCircle,
            strings.progressStopped,
            colors.danger,
          )
        : done
        ? (PhosphorIconsLight.checkCircle, strings.progressDone, colors.success)
        : (null, words, colors.text2);
    final percent = (value.clamp(0.0, 1.0) * 100).round();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          spacing: NamaaSpace.s2,
          children: [
            Expanded(
              child: Text(
                label,
                style: style
                    .words(NamaaText.small)
                    .copyWith(color: colors.text),
              ),
            ),
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: NamaaSpace.s1,
                children: [
                  if (icon != null)
                    NamaaIcon(
                      icon,
                      size: style.iconSize ?? NamaaIconSize.sm,
                      color: color,
                    ),
                  if (text != null)
                    Flexible(
                      child: Text(
                        text,
                        style: NamaaText.small.copyWith(color: color),
                      ),
                    )
                  else
                    ExcludeSemantics(
                      child: NamaaRollingNumber(
                        percent,
                        suffix: '%',
                        style: NamaaText.small.copyWith(color: color),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        NamaaProgressBar(value: value, thin: thin, style: style),
      ],
    );
  }
}
