import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// The button of Apple is built and stays hidden until Apple can be used.
const appleShown = false;

/// Only an iPhone and a Mac may show the button of Apple.
bool offersApple(BuildContext context, {bool shown = appleShown}) =>
    shown &&
    switch (Theme.of(context).platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => true,
      _ => false,
    };

/// The line between the form and the other ways in.
class OrLine extends StatelessWidget {
  const OrLine(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final line = Expanded(
      child: SizedBox(
        height: NamaaLine.border,
        child: ColoredBox(color: colors.border),
      ),
    );
    return Row(
      spacing: 16,
      children: [
        line,
        Text(words, style: NamaaText.small.copyWith(color: colors.text2)),
        line,
      ],
    );
  }
}

/// Going on with Google or Apple. On an iPhone the two are beside each other as
/// marks only, and on a Mac with their words.
class OtherWays extends StatelessWidget {
  const OtherWays({
    super.key,
    required this.onGoogle,
    required this.onApple,
    this.apple = appleShown,
    this.style = const NamaaStyle(),
  });

  final VoidCallback onGoogle;
  final VoidCallback onApple;
  final bool apple;
  final NamaaStyle style;

  @override
  Widget build(BuildContext context) {
    final strings = NamaaStrings.of(context);
    final both = offersApple(context, shown: apple);
    final marks = both && NamaaDevice.isMobile(context);
    Widget way(Key key, IconData mark, String words, VoidCallback onPressed) =>
        marks
        ? NamaaIconButton(
            key: key,
            icon: NamaaIcon(mark),
            label: words,
            onPressed: onPressed,
            style: style.or(
              const NamaaStyle(
                width: double.infinity,
                height: NamaaMobile.button,
              ),
            ),
          )
        : NamaaButton(
            key: key,
            label: words,
            icon: NamaaIcon(mark),
            onPressed: onPressed,
            kind: NamaaButtonKind.secondary,
            expand: true,
            style: style,
          );
    final google = way(
      const Key('google'),
      PhosphorIconsBold.googleLogo,
      strings.accountGoogle,
      onGoogle,
    );
    if (!both) return google;
    return Row(
      spacing: NamaaSpace.s2,
      children: [
        Expanded(child: google),
        Expanded(
          child: way(
            const Key('apple'),
            PhosphorIconsFill.appleLogo,
            strings.accountApple,
            onApple,
          ),
        ),
      ],
    );
  }
}
