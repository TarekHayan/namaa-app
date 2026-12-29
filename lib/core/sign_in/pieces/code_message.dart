import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// What is said about the code, under its boxes. It keeps its room, so nothing
/// jumps.
class CodeMessageLine extends StatelessWidget {
  const CodeMessageLine(this.message, {super.key, required this.style});

  final CodeMessage message;
  final TextStyle style;

  static const double _height = 28;

  /// It comes down from this far above.
  static const double _from = 4;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    key: const Key('code_message'),
    constraints: const BoxConstraints(minHeight: _height),
    child: AnimatedSwitcher(
      duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
      reverseDuration: NamaaMotion.of(context, NamaaMotion.baseExit),
      switchInCurve: NamaaMotion.easeEnter,
      transitionBuilder: (child, shows) => AnimatedBuilder(
        animation: shows,
        child: child,
        builder: (context, child) => Opacity(
          opacity: shows.value.clamp(0, 1),
          child: Transform.translate(
            offset: Offset(
              0,
              shows.status == AnimationStatus.reverse
                  ? 0
                  : -_from * (1 - shows.value),
            ),
            child: child,
          ),
        ),
      ),
      child: message == CodeMessage.none
          ? const SizedBox(width: double.infinity)
          : _line(context),
    ),
  );

  Widget _line(BuildContext context) {
    final strings = NamaaStrings.of(context);
    final colors = NamaaColors.of(context);
    final (icon, text, color) = switch (message) {
      CodeMessage.wrong => (
        PhosphorIconsLight.warningCircle,
        strings.codeWrong,
        colors.danger,
      ),
      CodeMessage.expired => (
        PhosphorIconsLight.clock,
        strings.codeExpired,
        colors.danger,
      ),
      CodeMessage.resent => (
        PhosphorIconsLight.check,
        strings.codeNewSent,
        colors.success,
      ),
      _ => (null, strings.codeChecking, colors.text2),
    };
    final mobile = NamaaDevice.isMobile(context);
    return Semantics(
      key: ValueKey(message),
      container: true,
      liveRegion: true,
      child: SizedBox(
        width: double.infinity,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _height),
          child: Row(
            mainAxisAlignment: mobile
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            spacing: NamaaSpace.s2,
            children: [
              if (icon != null)
                NamaaIcon(icon, size: NamaaIconSize.sm, color: color),
              Flexible(
                child: Text(text, style: style.copyWith(color: color)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
