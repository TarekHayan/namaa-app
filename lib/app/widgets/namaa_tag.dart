import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_progress.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/l10n/namaa_strings.dart';

enum NamaaTone { plain, success, warning, danger }

/// A small word about something. It is for reading only.
class NamaaTag extends StatelessWidget {
  const NamaaTag(
    this.label, {
    super.key,
    this.icon,
    this.tone = NamaaTone.plain,
    this.selected = false,
    this.style = const NamaaStyle(),
  }) : assert(
         tone == NamaaTone.plain || icon != null,
         'A tag with a meaning needs an icon, not only a color.',
       );

  final String label;
  final Widget? icon;
  final NamaaTone tone;
  final bool selected;

  /// Its accent is the color of a chosen tag.
  final NamaaStyle style;

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = style.filled(NamaaColors.of(context));
    final color = selected
        ? colors.onPrimary
        : switch (tone) {
            NamaaTone.plain => colors.text,
            NamaaTone.success => colors.success,
            NamaaTone.warning => colors.warning,
            NamaaTone.danger => colors.danger,
          };
    final side = mobile ? 12.0 : 10.0;
    final hasLead = selected || icon != null;
    return NamaaSurface(
      color: selected ? colors.primary : colors.fill,
      line: style.line,
      lineWidth: style.lineWidth ?? NamaaLine.border,
      corners: style.cornersOr(NamaaRadius.md),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: style.width ?? 0,
          minHeight:
              style.height ?? (mobile ? NamaaMobile.tag : NamaaDesktop.tag),
        ),
        child: Padding(
          padding:
              style.padding ??
              EdgeInsetsDirectional.only(
                start: hasLead ? side - NamaaSpace.s1 : side,
                end: side,
                top: mobile ? 5 : 3,
                bottom: mobile ? 5 : 3,
              ),
          child: IconTheme.merge(
            data: IconThemeData(
              size: style.iconSize ?? NamaaIconSize.xs,
              color: color,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                NamaaCheckMark(shown: selected, instead: icon),
                if (hasLead) const SizedBox(width: NamaaSpace.s1),
                Flexible(
                  child: Text(
                    label,
                    style: style
                        .words(NamaaText.caption)
                        .copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tags beside each other. They go to a new line when the room ends.
class NamaaTags extends StatelessWidget {
  const NamaaTags({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: NamaaSpace.s2,
    runSpacing: NamaaSpace.s2,
    children: children,
  );
}

/// How many new things wait behind [child]. Zero shows nothing.
class NamaaBadge extends StatelessWidget {
  const NamaaBadge({
    super.key,
    required this.count,
    this.dot = false,
    this.behind,
    this.style = const NamaaStyle(),
    required this.child,
  });

  final int count;

  /// Shows that something is new, without its number.
  final bool dot;

  /// The color under the badge. The page color when null.
  final Color? behind;

  /// The same as in [NamaaCount]. Its height is the size of the dot.
  final NamaaStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return child;
    final colors = NamaaColors.of(context);
    final size = style.height ?? (dot ? NamaaSize.badgeDot : NamaaSize.badge);
    const edge = NamaaLine.active;
    return Semantics(
      label: NamaaStrings.of(context).newItems(count),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          child,
          PositionedDirectional(
            top: dot ? -edge : -size / 2,
            start: dot ? -edge : -size / 2,
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: behind ?? colors.bg,
                  borderRadius: style.cornersOr(size),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(edge),
                  child: dot
                      ? SizedBox.square(
                          dimension: size,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color:
                                  style.color ?? style.accent ?? colors.primary,
                              borderRadius: style.cornersOr(size),
                            ),
                          ),
                        )
                      : NamaaCount(count, style: style),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A number in a small pill. It flips when it changes.
class NamaaCount extends StatelessWidget {
  const NamaaCount(
    this.count, {
    super.key,
    this.inverse = false,
    this.style = const NamaaStyle(),
  });

  final int count;

  /// For a black surface.
  final bool inverse;

  /// Its color and its accent are the same: the pill.
  final NamaaStyle style;

  @override
  Widget build(BuildContext context) {
    final own = style.color ?? style.accent;
    final around = NamaaColors.of(context);
    final colors = own == null ? around : around.withPrimary(own);
    final turned = inverse && own == null;
    final size = style.height ?? NamaaSize.badge;
    return Container(
      constraints: BoxConstraints(
        minWidth: style.width ?? size,
        minHeight: size,
      ),
      padding: style.padding ?? const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: turned ? colors.onPrimary : colors.primary,
        borderRadius: style.cornersOr(size),
        border: style.line == null
            ? null
            : Border.all(
                color: style.line!,
                width: style.lineWidth ?? NamaaLine.border,
              ),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: NamaaRollingNumber(
          count > 99 ? 99 : count,
          suffix: count > 99 ? '+' : '',
          style: style
              .words(NamaaText.caption)
              .copyWith(
                color:
                    style.textColor ??
                    (turned ? colors.primary : colors.onPrimary),
              ),
        ),
      ),
    );
  }
}
