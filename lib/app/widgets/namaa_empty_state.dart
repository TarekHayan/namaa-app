import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// What a screen shows when it has nothing yet: how things are, and the next
/// step. Without [onAction] there is no button.
class NamaaEmptyState extends StatelessWidget {
  const NamaaEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.actionLabel,
    this.onAction,
    this.style = const NamaaStyle(),
  });

  final Widget icon;
  final String title;
  final String? description;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Its color and corners are those of the circle around the icon, its accent
  /// is the button, and its height is the least room it takes.
  final NamaaStyle style;

  @override
  Widget build(BuildContext context) => _StateBody(
    icon: icon,
    title: title,
    description: description,
    style: style,
    action: onAction == null || actionLabel == null
        ? null
        : NamaaButton(
            label: actionLabel!,
            onPressed: onAction,
            style: NamaaStyle(accent: style.accent),
          ),
  );
}

enum NamaaRetryStatus { idle, trying, solved }

/// What a screen shows when it could not load: the problem, how to fix it, and
/// a button to try again. When that fails, show an error toast: the vibration
/// comes with it.
class NamaaErrorState extends StatelessWidget {
  const NamaaErrorState({
    super.key,
    this.icon = const NamaaIcon(PhosphorIconsLight.cloudSlash),
    required this.title,
    this.description,
    required this.onRetry,
    this.status = NamaaRetryStatus.idle,
    this.style = const NamaaStyle(),
  });

  final Widget icon;
  final String title;
  final String? description;
  final VoidCallback onRetry;
  final NamaaRetryStatus status;

  /// The same as in [NamaaEmptyState]. Its accent fills the button.
  final NamaaStyle style;

  @override
  Widget build(BuildContext context) {
    final solved = status == NamaaRetryStatus.solved;
    return _StateBody(
      icon: AnimatedSwitcher(
        duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
        child: solved
            ? NamaaActionIcon(
                NamaaActionIcons.check,
                playOnShow: true,
                color: NamaaColors.of(context).success,
              )
            : icon,
      ),
      title: title,
      description: description,
      style: style,
      action: NamaaButton(
        label: NamaaStrings.of(context).retry,
        kind: NamaaButtonKind.secondary,
        work: NamaaWork.other,
        haptic: false,
        status: switch (status) {
          NamaaRetryStatus.idle => NamaaButtonStatus.idle,
          NamaaRetryStatus.trying => NamaaButtonStatus.busy,
          NamaaRetryStatus.solved => NamaaButtonStatus.done,
        },
        onPressed: onRetry,
        style: NamaaStyle(color: style.accent),
      ),
    );
  }
}

class _StateBody extends StatelessWidget {
  const _StateBody({
    required this.icon,
    required this.title,
    required this.description,
    required this.action,
    required this.style,
  });

  final Widget icon;
  final String title;
  final String? description;
  final Widget? action;
  final NamaaStyle style;

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final around = NamaaColors.of(context);
    final colors = style.tinted(around);
    return Container(
      constraints: BoxConstraints(
        minHeight: style.height ?? NamaaSize.emptyHeight,
      ),
      alignment: Alignment.center,
      padding: style.padding ?? const EdgeInsets.all(NamaaSpace.s4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: NamaaSize.emptyCircle,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: style.cornersOr(NamaaSize.emptyCircle),
                color: style.color ?? colors.fill,
                border: style.line == null
                    ? null
                    : Border.all(
                        color: style.line!,
                        width: style.lineWidth ?? NamaaLine.border,
                      ),
              ),
              child: IconTheme.merge(
                data: IconThemeData(
                  size: style.iconSize ?? NamaaIconSize.lg,
                  color: style.filled(around).text,
                ),
                child: Center(child: icon),
              ),
            ),
          ),
          const SizedBox(height: NamaaSpace.s3),
          Text(
            title,
            textAlign: TextAlign.center,
            style: style
                .words(mobile ? NamaaText.title2 : NamaaText.title3)
                .copyWith(color: colors.text),
          ),
          if (description != null)
            Padding(
              padding: const EdgeInsets.only(top: NamaaSpace.s2),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: style.width ?? NamaaSize.emptyText,
                ),
                child: Text(
                  description!,
                  textAlign: TextAlign.center,
                  style: (mobile ? NamaaText.body : NamaaText.small).copyWith(
                    color: colors.text2,
                  ),
                ),
              ),
            ),
          if (action != null)
            Padding(
              padding: const EdgeInsets.only(top: NamaaSpace.s4),
              child: action,
            ),
        ],
      ),
    );
  }
}
