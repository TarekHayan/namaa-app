import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// A field that opens something to choose from, instead of typing.
class NamaaPickerBox extends StatelessWidget {
  const NamaaPickerBox({
    super.key,
    required this.label,
    required this.value,
    required this.open,
    required this.onTap,
    this.pills = const [],
    this.placeholder,
    this.icon,
    this.enabled = true,
    this.help,
    this.error,
    this.focusNode,
    this.wrapBox,
    this.style = const NamaaStyle(),
  });

  final String label;

  /// What is chosen, in words. Null shows [placeholder].
  final String? value;

  /// Shown instead of [value], when several are chosen.
  final List<String> pills;
  final String? placeholder;
  final Widget? icon;
  final bool open;
  final VoidCallback onTap;
  final bool enabled;
  final String? help;
  final String? error;
  final FocusNode? focusNode;

  /// Puts a menu around the box, without the words above and below it.
  final Widget Function(Widget box)? wrapBox;

  /// The box and what is chosen in it. Its accent is the edge while it is open.
  /// The words around the box keep the colors of the page.
  final NamaaStyle style;

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final page = NamaaColors.of(context);
    final colors = style.holding(page, enabled: enabled);
    final textColor = enabled ? colors.text : colors.text3;
    final valueStyle = style.words(mobile ? NamaaText.body : NamaaText.small);
    final labelText = Text(
      label,
      style: mobile
          ? NamaaText.label.copyWith(color: enabled ? page.text : page.text3)
          : NamaaText.small.copyWith(
              color: enabled ? colors.text2 : colors.text3,
            ),
    );
    final box = NamaaPressable(
      enabled: enabled,
      onTap: onTap,
      focusNode: focusNode,
      label: [
        label,
        ?(value ?? placeholder),
      ].join(NamaaStrings.of(context).comma),
      scale: mobile ? NamaaPress.wide : NamaaPress.normal,
      corners: style.corners,
      builder: (context, state) => ExcludeSemantics(
        child: NamaaSurface(
          color: state.pick(
            normal: style.color ?? colors.card,
            press: style.color == null ? colors.softHover : colors.fill,
            disabled: colors.card.withValues(alpha: 0),
          ),
          line: enabled && error != null
              ? colors.danger
              : enabled && (open || state.hovered || state.pressed)
              ? style.accent ?? colors.text
              : enabled
              ? style.line ?? colors.line
              : colors.line,
          lineWidth: enabled && (open || error != null)
              ? NamaaLine.active
              : style.lineWidth ?? NamaaLine.border,
          dashed: !enabled,
          corners: style.cornersOr(NamaaRadius.md),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  style.height ??
                  (mobile ? NamaaMobile.field : NamaaDesktop.field),
            ),
            child: NamaaColorScope.part(
              context,
              colors: colors,
              child: Padding(
                padding:
                    style.padding ??
                    EdgeInsets.symmetric(
                      horizontal: mobile ? NamaaSpace.s4 : NamaaSpace.s3,
                      vertical: mobile ? 14 : 9,
                    ),
                child: IconTheme.merge(
                  data: IconThemeData(
                    color: enabled ? colors.text2 : colors.text3,
                    size:
                        style.iconSize ??
                        (mobile ? NamaaIconSize.md : NamaaIconSize.sm),
                  ),
                  child: Row(
                    spacing: NamaaSpace.s2,
                    children: [
                      ?icon,
                      if (!mobile)
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth:
                                NamaaDesktop.fieldLabel -
                                (icon == null
                                    ? 0
                                    : NamaaIconSize.sm + NamaaSpace.s2),
                            maxWidth: 160,
                          ),
                          child: labelText,
                        ),
                      Expanded(
                        child: pills.isEmpty
                            ? Text(
                                value ?? placeholder ?? '',
                                style: valueStyle.copyWith(
                                  color: value == null
                                      ? colors.text3
                                      : textColor,
                                ),
                              )
                            : Wrap(
                                spacing: NamaaSpace.s1,
                                runSpacing: NamaaSpace.s1,
                                children: [
                                  for (final pill in pills)
                                    _Pill(
                                      pill,
                                      key: ValueKey(pill),
                                      style: valueStyle.copyWith(
                                        color: textColor,
                                      ),
                                    ),
                                ],
                              ),
                      ),
                      if (enabled)
                        AnimatedRotation(
                          turns: open ? 0.5 : 0,
                          duration: NamaaMotion.of(
                            context,
                            NamaaMotion.baseEnter,
                          ),
                          curve: NamaaMotion.easeEnter,
                          child: const NamaaIcon(PhosphorIconsLight.caretDown),
                        )
                      else
                        const NamaaIcon(PhosphorIconsLight.lock),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (mobile) ...[
          ExcludeSemantics(child: labelText),
          const SizedBox(height: NamaaSpace.s2),
        ],
        wrapBox?.call(box) ?? box,
        NamaaFieldNote(text: help, error: error),
      ],
    );
  }
}

/// One of several choices, fading in when it is chosen.
class _Pill extends StatelessWidget {
  const _Pill(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
    curve: NamaaMotion.easeEnter,
    builder: (context, t, child) => Opacity(opacity: t, child: child),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: NamaaColors.of(context).fill,
        borderRadius: BorderRadius.circular(NamaaRadius.md),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: NamaaDevice.isMobile(context) ? 12 : 10,
        ),
        child: Text(text, style: style),
      ),
    ),
  );
}
