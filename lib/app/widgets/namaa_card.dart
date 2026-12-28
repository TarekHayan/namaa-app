import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_loader.dart';
import 'package:namaa/app/widgets/namaa_nudge.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// A surface that gathers one piece of information.
///
/// With [onTap] alone it leads somewhere and has an arrow. With [selected] it
/// is a choice and has a circle.
class NamaaCard extends StatefulWidget {
  const NamaaCard({
    super.key,
    this.title,
    this.description,
    this.child,
    this.onTap,
    this.selected,
    this.enabled = true,
    this.loading = false,
    this.error,
    this.style = const NamaaStyle(),
  });

  final String? title;
  final String? description;

  /// Content below the words, or instead of them.
  final Widget? child;
  final VoidCallback? onTap;
  final bool? selected;
  final bool enabled;
  final bool loading;

  /// Takes the place of [description], and says how to fix the problem.
  final String? error;

  /// Its accent is the color of a chosen card.
  final NamaaStyle style;

  @override
  State<NamaaCard> createState() => _NamaaCardState();
}

class _NamaaCardState extends State<NamaaCard> {
  int _presses = 0;

  @override
  Widget build(BuildContext context) {
    final onTap = widget.onTap;
    if (onTap == null && widget.enabled) {
      return _face(context, const NamaaPressState());
    }
    return NamaaPressable(
      enabled: widget.enabled,
      onTap: widget.loading || onTap == null
          ? null
          : () {
              setState(() => _presses++);
              onTap();
            },
      selected: widget.selected,
      scale: NamaaPress.wide,
      corners: widget.style.corners,
      builder: _face,
    );
  }

  Widget _face(BuildContext context, NamaaPressState state) {
    final mobile = NamaaDevice.isMobile(context);
    final style = widget.style;
    final colors = style.filled(
      NamaaColors.of(context),
      enabled: state.enabled,
    );
    final chosen = widget.selected ?? false;
    final text = !state.enabled
        ? colors.text3
        : chosen
        ? colors.onPrimary
        : colors.text;
    final note = !state.enabled
        ? colors.text3
        : chosen
        ? colors.onPrimary2
        : colors.text2;
    return NamaaSurface(
      color: !state.enabled
          ? null
          : chosen
          ? state.pick(
              normal: colors.primary,
              hover: colors.primaryHover,
              press: colors.primaryPress,
            )
          : state.pick(
              normal: colors.fill,
              hover: colors.softHover,
              press: colors.softPress,
            ),
      line: !state.enabled
          ? colors.line
          : widget.error != null
          ? colors.danger
          : style.line,
      lineWidth: widget.error != null && state.enabled
          ? NamaaLine.active
          : style.lineWidth ?? NamaaLine.border,
      dashed: !state.enabled,
      corners: style.cornersOr(NamaaRadius.md),
      child: Container(
        width: style.width ?? double.infinity,
        constraints: BoxConstraints(
          minHeight:
              style.height ?? (mobile ? NamaaMobile.card : NamaaDesktop.card),
        ),
        padding: style.padding ?? const EdgeInsets.all(NamaaSpace.s4),
        child: NamaaColorScope.part(
          context,
          colors: colors,
          child: Align(
            heightFactor: 1,
            alignment: mobile
                ? AlignmentDirectional.centerStart
                : AlignmentDirectional.topStart,
            child: widget.loading
                ? NamaaLoadingWords(style: NamaaText.small)
                : Row(
                    crossAxisAlignment: mobile
                        ? CrossAxisAlignment.center
                        : CrossAxisAlignment.start,
                    spacing: NamaaSpace.s3,
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (widget.title != null)
                              Text(
                                widget.title!,
                                style: style
                                    .words(
                                      mobile
                                          ? NamaaText.title3
                                          : NamaaText.label,
                                    )
                                    .copyWith(color: text),
                              ),
                            if (widget.error != null)
                              NamaaProblemWords(widget.error!)
                            else if (widget.description != null)
                              Text(
                                widget.description!,
                                style: NamaaText.small.copyWith(color: note),
                              ),
                            if (widget.child != null)
                              DefaultTextStyle.merge(
                                style: NamaaText.body.copyWith(color: text),
                                child: widget.child!,
                              ),
                          ],
                        ),
                      ),
                      if (widget.selected != null)
                        _Choice(chosen: chosen, enabled: state.enabled)
                      else if (widget.onTap != null)
                        _Go(
                          play: _presses,
                          enabled: state.enabled,
                          size: style.iconSize,
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Cards that belong together: below each other on mobile. On desktop a row,
/// where the first of three is twice as wide.
class NamaaCards extends StatelessWidget {
  const NamaaCards({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (NamaaDevice.isMobile(context)) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        spacing: NamaaSpace.s2,
        children: children,
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: NamaaSpace.s3,
        children: [
          for (final (i, child) in children.indexed)
            Expanded(
              flex: children.length == 3 && i == 0 ? 2 : 1,
              child: child,
            ),
        ],
      ),
    );
  }
}

class _Go extends StatelessWidget {
  const _Go({required this.play, required this.enabled, required this.size});

  final int play;
  final bool enabled;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    return SizedBox.square(
      dimension: NamaaMobile.rowCircle,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: enabled ? colors.card : null,
        ),
        child: Center(
          child: NamaaNudgeArrow(
            play: play,
            size: size ?? NamaaIconSize.sm,
            color: enabled ? colors.text : colors.text3,
          ),
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.chosen, required this.enabled});

  final bool chosen;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    return NamaaSurface(
      color: chosen ? colors.onPrimary : null,
      line: chosen ? null : colors.line,
      child: SizedBox.square(
        dimension: NamaaMobile.check,
        child: Center(
          child: NamaaCheckMark(
            shown: chosen,
            bold: true,
            size: NamaaIconSize.xs,
            color: enabled ? colors.primary : colors.text3,
          ),
        ),
      ),
    );
  }
}

/// The plant and "loading", in the place of content that is on its way.
class NamaaLoadingWords extends StatelessWidget {
  const NamaaLoadingWords({super.key, required this.style});

  final TextStyle style;

  @override
  Widget build(BuildContext context) => NamaaLongWait(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: NamaaSpace.s2,
      children: [
        const ExcludeSemantics(child: NamaaLoader(size: NamaaIconSize.sm)),
        Flexible(
          child: Text(
            NamaaStrings.of(context).loading,
            style: style.copyWith(color: NamaaColors.of(context).text2),
          ),
        ),
      ],
    ),
  );
}

/// A problem inside a card or a row, where the description was.
class NamaaProblemWords extends StatelessWidget {
  const NamaaProblemWords(this.text, {super.key, this.style = NamaaText.small});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final color = NamaaColors.of(context).danger;
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: NamaaSpace.s1,
        children: [
          NamaaActionIcon(
            NamaaActionIcons.warning,
            playOnShow: true,
            size: MediaQuery.textScalerOf(context)
                .scale(style.fontSize! * style.height!)
                .clamp(0, NamaaIconSize.sm),
            color: color,
          ),
          Expanded(
            child: Text(text, style: style.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}
