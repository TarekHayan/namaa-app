import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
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
  });

  final Widget icon;
  final String title;
  final String? description;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => _StateBody(
    icon: icon,
    title: title,
    description: description,
    action: onAction == null || actionLabel == null
        ? null
        : NamaaButton(label: actionLabel!, onPressed: onAction),
  );
}

enum NamaaRetryStatus { idle, trying, solved }

/// What a screen shows when it could not load: the problem, how to fix it, and
/// a button to try again.
class NamaaErrorState extends StatefulWidget {
  const NamaaErrorState({
    super.key,
    this.icon = const NamaaIcon(PhosphorIconsLight.cloudSlash),
    required this.title,
    this.description,
    required this.onRetry,
    this.status = NamaaRetryStatus.idle,
  });

  final Widget icon;
  final String title;
  final String? description;
  final VoidCallback onRetry;
  final NamaaRetryStatus status;

  @override
  State<NamaaErrorState> createState() => _NamaaErrorStateState();
}

class _NamaaErrorStateState extends State<NamaaErrorState> {
  @override
  void didUpdateWidget(NamaaErrorState old) {
    super.didUpdateWidget(old);
    if (old.status == NamaaRetryStatus.trying &&
        widget.status == NamaaRetryStatus.idle) {
      NamaaHaptics.error(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final solved = widget.status == NamaaRetryStatus.solved;
    return _StateBody(
      icon: AnimatedSwitcher(
        duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
        child: solved
            ? NamaaActionIcon(
                NamaaActionIcons.check,
                playOnShow: true,
                color: NamaaColors.of(context).success,
              )
            : widget.icon,
      ),
      title: widget.title,
      description: widget.description,
      action: NamaaButton(
        label: NamaaStrings.of(context).retry,
        kind: NamaaButtonKind.secondary,
        work: NamaaWork.other,
        haptic: false,
        status: switch (widget.status) {
          NamaaRetryStatus.idle => NamaaButtonStatus.idle,
          NamaaRetryStatus.trying => NamaaButtonStatus.busy,
          NamaaRetryStatus.solved => NamaaButtonStatus.done,
        },
        onPressed: widget.onRetry,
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
  });

  final Widget icon;
  final String title;
  final String? description;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = NamaaColors.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: NamaaSize.emptyHeight),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(NamaaSpace.s4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: NamaaSize.emptyCircle,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.fill,
              ),
              child: IconTheme.merge(
                data: IconThemeData(size: NamaaIconSize.lg, color: colors.text),
                child: Center(child: icon),
              ),
            ),
          ),
          const SizedBox(height: NamaaSpace.s3),
          Text(
            title,
            textAlign: TextAlign.center,
            style: (mobile ? NamaaText.title2 : NamaaText.title3).copyWith(
              color: colors.text,
            ),
          ),
          if (description != null)
            Padding(
              padding: const EdgeInsets.only(top: NamaaSpace.s2),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: NamaaSize.emptyText,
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
