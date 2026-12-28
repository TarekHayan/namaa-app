import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';
import 'package:namaa/core/welcome/stage/welcome_look.dart';
import 'package:namaa/core/welcome/stage/welcome_names.dart';
import 'package:namaa/core/welcome/stage/welcome_scope.dart';
import 'package:namaa/core/welcome/stage/welcome_stage.dart';
import 'package:namaa/core/welcome/stage/welcome_words.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// Welcome on the phone: the stage, its words, the dots, and what to do.
class WelcomeMobile extends StatelessWidget {
  const WelcomeMobile({
    super.key,
    required this.state,
    required this.asked,
    required this.onLanguage,
    required this.onStart,
  });

  final WelcomeState state;

  /// Grows each time the user goes on too early.
  final int asked;
  final VoidCallback onLanguage;
  final VoidCallback onStart;

  static const double _side = NamaaSpace.s4;

  /// With less room for the stage the page scrolls.
  static const double _leastStage = 240;
  static const double _foot = 80;
  static const double _shortBelow = 640;

  @override
  Widget build(BuildContext context) {
    final strings = NamaaStrings.of(context);
    final safe = MediaQuery.paddingOf(context);
    final shown = !state.opening && !state.leaving;
    return LayoutBuilder(
      builder: (context, box) {
        final short = box.maxHeight <= _shortBelow;
        final title = short ? NamaaText.title2 : WelcomeText.title;
        final line = short ? NamaaText.small : NamaaText.body;
        final width = box.maxWidth - _side * 2;
        final titles = [
          for (final scene in WelcomeScene.values)
            WelcomeLines.title(scene.title(strings), title, width, context),
        ];
        final lines = [
          for (final scene in WelcomeScene.values)
            [
              for (final text in scene.lines(strings))
                WelcomeLines.balanced(text, line, width, context),
            ],
        ];
        final titleLine = WelcomeLines.lineHeight(title, context);
        final textLine = WelcomeLines.lineHeight(line, context);
        // Every scene has the room of the longest, so the stage stays still.
        final words = [
          for (final (i, scene) in titles.indexed)
            scene.length * titleLine +
                NamaaSpace.s1 +
                math.max(
                  line.fontSize! * line.height! * 2,
                  lines[i].map((l) => l.length).reduce(math.max) * textLine,
                ),
        ].reduce(math.max);
        final top = math.max(12.0, safe.top);
        final bottom = math.max(NamaaSpace.s4, safe.bottom + NamaaSpace.s2);
        final foot = math.max(
          _foot,
          WelcomeHints.heightOf(context, width).ceilToDouble(),
        );
        final fixed =
            top +
            NamaaMobile.touch +
            NamaaSpace.s3 * 3 +
            words +
            NamaaMobile.touch +
            foot +
            bottom;
        final stage = math.max(_leastStage, box.maxHeight - fixed);
        final scrolls = fixed + stage > box.maxHeight + 0.5;
        Widget appear(Widget child, {bool stays = false}) => IgnorePointer(
          ignoring: !shown,
          child: AnimatedOpacity(
            opacity: shown || stays && state.leaving ? 1 : 0,
            duration: NamaaMotion.of(
              context,
              state.leaving ? NamaaMotion.fastExit : NamaaMotion.calmEnter,
            ),
            child: child,
          ),
        );
        Widget play = WelcomeAsks(
          asked: asked,
          length: NamaaMotion.baseEnter,
          move: (t) => WelcomeAsks.nudge(
            t,
            Directionality.of(context) == TextDirection.rtl ? 1 : -1,
          ),
          child: WelcomeStage(state: state, side: _side, short: short),
        );
        if (scrolls) {
          // The page scrolls from outside the stage, which is touched.
          play = GestureDetector(onVerticalDragStart: (_) {}, child: play);
        }
        final page = SizedBox(
          height: fixed + stage,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: top),
              appear(
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: _side),
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    heightFactor: 1,
                    child: WelcomeLanguage(onSwitch: onLanguage),
                  ),
                ),
              ),
              const SizedBox(height: NamaaSpace.s3),
              SizedBox(height: stage, child: play),
              const SizedBox(height: NamaaSpace.s3 * 2),
              appear(
                SizedBox(
                  height: words,
                  child: Stack(
                    children: [
                      for (final scene in WelcomeScene.values)
                        Positioned.fill(
                          left: _side,
                          right: _side,
                          child: _Caption(
                            shown: scene == state.scene,
                            title: WelcomeTitle(
                              lines: titles[scene.index],
                              style: title,
                              color: NamaaColors.of(context).text,
                              round: state.round,
                              shown: scene == state.scene && !state.opening,
                            ),
                            says: WelcomeSays(
                              lines: lines[scene.index],
                              shown: state.lineOf(scene),
                              active: scene == state.scene,
                              style: line,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              appear(_Dots(state: state)),
              SizedBox(
                height: foot,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: _side),
                  // The next page comes out of the start button, which stays.
                  child: appear(_foots(context, strings), stays: true),
                ),
              ),
              SizedBox(height: bottom),
            ],
          ),
        );
        return SingleChildScrollView(
          physics: scrolls
              ? const ClampingScrollPhysics()
              : const NeverScrollableScrollPhysics(),
          child: page,
        );
      },
    );
  }

  /// What to do, then the button that goes on, and at the end the one that
  /// starts.
  Widget _foots(BuildContext context, NamaaStrings strings) {
    final parts = WelcomeScope.of(context);
    final end = state.scene == WelcomeScene.end;
    final goes = state.done && !end;
    return Stack(
      children: [
        Positioned.fill(
          child: WelcomeAsks(
            asked: asked,
            length: NamaaMotion.calmEnter,
            move: WelcomeAsks.beg,
            child: Center(child: WelcomeHints(state: state)),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: IgnorePointer(
            ignoring: !goes,
            child: ExcludeSemantics(
              excluding: !goes,
              child: ExcludeFocus(
                excluding: !goes,
                child: WelcomeRise(
                  shown: goes,
                  by: 8,
                  from: 0.96,
                  child: NamaaButton(
                    label: strings.welcomeContinue,
                    kind: NamaaButtonKind.secondary,
                    style: const NamaaStyle(width: 160),
                    onPressed: () => parts.cubit.go(1),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (end)
          Align(
            alignment: Alignment.bottomCenter,
            child: WelcomeStartShows(
              round: state.round,
              builder: (context, word) => NamaaButton(
                key: parts.start,
                label: strings.welcomeStart,
                expand: true,
                haptic: false,
                style: word == 1
                    ? const NamaaStyle()
                    : NamaaStyle(
                        textColor: NamaaColors.of(context).onPrimary
                            .withValues(alpha: word),
                      ),
                onPressed: onStart,
              ),
            ),
          ),
      ],
    );
  }
}

/// The words of a scene over each other, of which one shows.
class _Caption extends StatelessWidget {
  const _Caption({
    required this.shown,
    required this.title,
    required this.says,
  });

  final bool shown;
  final Widget title;
  final Widget says;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !shown,
    child: ExcludeSemantics(
      excluding: !shown,
      child: WelcomeRise(
        shown: shown,
        by: 8,
        wait: 180,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: NamaaSpace.s1,
          children: [title, says],
        ),
      ),
    ),
  );
}

/// Where the story is: a dot for each of the first five scenes.
class _Dots extends StatelessWidget {
  const _Dots({required this.state});

  final WelcomeState state;

  @override
  Widget build(BuildContext context) {
    final cubit = WelcomeScope.of(context).cubit;
    final colors = NamaaColors.of(context);
    final strings = NamaaStrings.of(context);
    final shown = state.scene != WelcomeScene.end;
    return IgnorePointer(
      ignoring: !shown,
      child: ExcludeSemantics(
        excluding: !shown,
        child: AnimatedOpacity(
          opacity: shown ? 1 : 0,
          duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final scene in WelcomeScene.values.take(5))
                TweenAnimationBuilder(
                  tween: Tween<double>(end: scene == state.scene ? 1 : 0),
                  duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
                  curve: NamaaMotion.easeEnter,
                  builder: (context, t, _) => NamaaPressable(
                    onTap: () => cubit.open(scene),
                    label: scene.title(strings),
                    selected: scene == state.scene,
                    scale: 1,
                    minTouch: false,
                    canFocus: shown,
                    builder: (context, press) => SizedBox(
                      width: 32 + 24 * t,
                      height: NamaaMobile.touch,
                      child: Center(
                        child: Container(
                          width: 8 + 32 * t,
                          height: 8,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            color: Color.lerp(colors.softPress, colors.text, t),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
