import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/core/welcome/stage/welcome_look.dart';

/// The blur of a word that is [t] of its way in: from 6 to none, by halves. A
/// computer prepares each blur the first time it draws it, so the words use
/// only the ones that [WelcomeWarmUp] has prepared.
double welcomeBlur(double t) => (12 * (1 - t)).ceil() / 2;

/// Draws once, under the page, what the story draws later. The first time that
/// a computer draws an effect is slow, and here nobody sees it.
class WelcomeWarmUp extends StatelessWidget {
  const WelcomeWarmUp({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    Widget piece(List<BoxShadow> shadows, double turn) => Transform.rotate(
      angle: turn,
      child: Opacity(
        opacity: 0.5,
        child: Container(
          width: 160,
          height: 100,
          decoration: BoxDecoration(
            color: colors.fill,
            borderRadius: BorderRadius.circular(NamaaRadius.md),
            boxShadow: shadows,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(NamaaRadius.md),
            child: Center(child: Text('1', style: WelcomeText.pieceWide)),
          ),
        ),
      ),
    );
    return ExcludeSemantics(
      child: Wrap(
        children: [
          for (var step = 0; step < 12; step++)
            Opacity(
              opacity: 0.5,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(
                  sigmaX: welcomeBlur(step / 12),
                  sigmaY: welcomeBlur(step / 12),
                  tileMode: TileMode.decal,
                ),
                child: Text('Namaa', style: WelcomeText.title),
              ),
            ),
          piece(WelcomeShadows.loose, 0.1),
          piece(WelcomeShadows.dragged, 0.1),
          piece(const [], 0),
        ],
      ),
    );
  }
}
