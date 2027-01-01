import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/widgets/namaa_window.dart';
import 'package:namaa/core/welcome/stage/welcome_words.dart';

/// What stays over the opening, the steps and the ending: the bar of the window
/// on the computer, and the language button where the screens of the account
/// have it.
class OnboardingChrome extends StatelessWidget {
  const OnboardingChrome({super.key});

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final beside = !mobile && NamaaWindowButtons.shows(context);
    return Stack(
      children: [
        if (!mobile)
          const Positioned(top: 0, left: 0, right: 0, child: NamaaWindowBar()),
        PositionedDirectional(
          top: mobile
              ? math.max(12, MediaQuery.viewPaddingOf(context).top)
              : beside
              ? (NamaaDesktop.topBar - NamaaDesktop.round) / 2
              : 16,
          end: beside
              ? NamaaDesktop.round * 3 + NamaaSpace.s1 * 2 + 14 + NamaaSpace.s3
              : !mobile && NamaaWindow.macButtonsAtEnd(context)
              ? NamaaDesktop.macButtons + NamaaSpace.s3
              : NamaaSpace.s4,
          child: const WelcomeLanguage(key: Key('language_button')),
        ),
      ],
    );
  }
}
