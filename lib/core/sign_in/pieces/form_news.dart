import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// The line about the whole screen, above its button. It takes no room until
/// there is something to say.
class FormNews extends StatelessWidget {
  const FormNews(this.news, {super.key});

  final SignInNews? news;

  /// From what is above.
  static const double _gap = 12;

  @override
  Widget build(BuildContext context) {
    final grows = NamaaMotion.of(context, NamaaMotion.baseEnter);
    final line = AnimatedSwitcher(
      duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.topStart,
        children: [...previous, ?current],
      ),
      child: news == null
          ? const SizedBox(width: double.infinity)
          : _line(context, news!),
    );
    // [AnimatedSize] cannot take no time at all: it breaks while laying out.
    if (grows == Duration.zero) return line;
    return AnimatedSize(
      duration: grows,
      curve: NamaaMotion.easeEnter,
      alignment: Alignment.topCenter,
      child: line,
    );
  }

  Widget _line(BuildContext context, SignInNews news) {
    final strings = NamaaStrings.of(context);
    final colors = NamaaColors.of(context);
    final (icon, text) = switch (news) {
      SignInNews.offline => (
        PhosphorIconsLight.wifiSlash,
        strings.commonOffline,
      ),
      SignInNews.tooMany => (PhosphorIconsLight.clock, strings.commonTooMany),
      SignInNews.unexpected => (
        PhosphorIconsLight.warningCircle,
        strings.commonUnexpected,
      ),
      SignInNews.wrong => (
        PhosphorIconsLight.warningCircle,
        strings.signInWrong,
      ),
    };
    // A mistake is an error: the others are how things are now.
    final color = switch (news) {
      SignInNews.unexpected || SignInNews.wrong => colors.danger,
      SignInNews.offline || SignInNews.tooMany => colors.text,
    };
    const style = NamaaText.small;
    return Semantics(
      key: ValueKey(news),
      container: true,
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(top: _gap),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: NamaaSpace.s2,
          children: [
            SizedBox(
              height: MediaQuery.textScalerOf(context)
                  .scale(style.fontSize! * style.height!),
              child: Center(
                child: NamaaIcon(icon, size: NamaaIconSize.sm, color: color),
              ),
            ),
            Expanded(
              child: Text(text, style: style.copyWith(color: color)),
            ),
          ],
        ),
      ),
    );
  }
}
