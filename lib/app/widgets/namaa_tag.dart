import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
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
  }) : assert(
         tone == NamaaTone.plain || icon != null,
         'A tag with a meaning needs an icon, not only a color.',
       );

  final String label;
  final Widget? icon;
  final NamaaTone tone;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = NamaaColors.of(context);
    final color = selected
        ? colors.bg
        : switch (tone) {
            NamaaTone.plain => colors.text,
            NamaaTone.success => colors.success,
            NamaaTone.warning => colors.warning,
            NamaaTone.danger => colors.danger,
          };
    final side = mobile ? 12.0 : 10.0;
    final hasLead = selected || icon != null;
    return NamaaSurface(
      color: selected ? colors.text : colors.fill,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: mobile ? NamaaMobile.tag : NamaaDesktop.tag,
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: hasLead ? side - NamaaSpace.s1 : side,
            end: side,
            top: mobile ? 5 : 3,
            bottom: mobile ? 5 : 3,
          ),
          child: IconTheme.merge(
            data: IconThemeData(size: NamaaIconSize.xs, color: color),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                NamaaCheckMark(shown: selected, instead: icon),
                if (hasLead) const SizedBox(width: NamaaSpace.s1),
                Flexible(
                  child: Text(
                    label,
                    style: NamaaText.caption.copyWith(color: color),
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
    required this.child,
  });

  final int count;

  /// Shows that something is new, without its number.
  final bool dot;

  /// The color under the badge. The page color when null.
  final Color? behind;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return child;
    final colors = NamaaColors.of(context);
    final size = dot ? NamaaSize.badgeDot : NamaaSize.badge;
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
                  borderRadius: BorderRadius.circular(size),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(edge),
                  child: dot
                      ? SizedBox.square(
                          dimension: size,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.text,
                              shape: BoxShape.circle,
                            ),
                          ),
                        )
                      : NamaaCount(count),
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
  const NamaaCount(this.count, {super.key, this.inverse = false});

  final int count;

  /// For a black surface.
  final bool inverse;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    return Container(
      constraints: const BoxConstraints(
        minWidth: NamaaSize.badge,
        minHeight: NamaaSize.badge,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: inverse ? colors.bg : colors.text,
        borderRadius: BorderRadius.circular(NamaaSize.badge),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: NamaaRollingNumber(
          count > 99 ? 99 : count,
          suffix: count > 99 ? '+' : '',
          style: NamaaText.caption.copyWith(
            color: inverse ? colors.text : colors.bg,
          ),
        ),
      ),
    );
  }
}
