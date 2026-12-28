import 'dart:math' as math;

import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_window.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';
import 'package:namaa/core/welcome/logic/welcome_times.dart';
import 'package:namaa/core/welcome/stage/welcome_look.dart';
import 'package:namaa/core/welcome/stage/welcome_names.dart';
import 'package:namaa/core/welcome/stage/welcome_scope.dart';
import 'package:namaa/core/welcome/stage/welcome_stage.dart';
import 'package:namaa/core/welcome/stage/welcome_words.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// Welcome on the computer: the words at the start, and the stage beside them
/// as high as the window.
class WelcomeDesktop extends StatelessWidget {
  const WelcomeDesktop({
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

  static const double _narrow = 1040, _low = 680;
  static const double _leastWords = 340;
  static const double _hints = 48;

  /// Room under the stage.
  static const double _below = NamaaSpace.s3;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final narrow = box.maxWidth <= _narrow;
      final words = math.max(_leastWords, box.maxWidth * 5 / 12);
      final shown = !state.opening && !state.leaving;
      final fade = NamaaMotion.of(
        context,
        state.leaving ? NamaaMotion.fastExit : NamaaMotion.calmEnter,
      );
      Widget appear(Widget child) => IgnorePointer(
        ignoring: !shown,
        child: AnimatedOpacity(
          opacity: shown ? 1 : 0,
          duration: fade,
          child: child,
        ),
      );
      return Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: words,
                child: appear(
                  _Words(
                    state: state,
                    narrow: narrow,
                    page: box.biggest,
                    width: words,
                    onStart: onStart,
                  ),
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      bottom: _below,
                      child: WelcomeAsks(
                        asked: asked,
                        length: NamaaMotion.baseEnter,
                        move: (t) => WelcomeAsks.nudge(
                          t,
                          Directionality.of(context) == TextDirection.rtl
                              ? 1
                              : -1,
                        ),
                        child: MouseRegion(
                          cursor: state.scene == WelcomeScene.end
                              ? SystemMouseCursors.grab
                              : MouseCursor.defer,
                          child: WelcomeStage(
                            state: state,
                            compact: narrow || box.maxHeight <= _low,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: _below,
                      height: _hints,
                      child: appear(
                        WelcomeAsks(
                          asked: asked,
                          length: NamaaMotion.calmEnter,
                          move: WelcomeAsks.beg,
                          child: WelcomeHints(state: state, narrow: narrow),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Positioned(top: 0, left: 0, right: 0, child: NamaaWindowBar()),
          _language(context, appear),
        ],
      );
    },
  );

  /// Beside the buttons of the window, on their line.
  Widget _language(BuildContext context, Widget Function(Widget) appear) {
    const buttons = NamaaDesktop.round * 3 + NamaaSpace.s1 * 2 + 14;
    final beside = NamaaWindowButtons.shows(context);
    return PositionedDirectional(
      top: beside ? (NamaaDesktop.topBar - NamaaDesktop.round) / 2 : 16,
      end: beside
          ? buttons + NamaaSpace.s3
          : NamaaWindow.macButtonsAtEnd(context)
          ? NamaaDesktop.macButtons + NamaaSpace.s3
          : NamaaSpace.s4,
      child: appear(WelcomeLanguage(onSwitch: onLanguage)),
    );
  }
}

class _Words extends StatelessWidget {
  const _Words({
    required this.state,
    required this.narrow,
    required this.page,
    required this.width,
    required this.onStart,
  });

  final WelcomeState state;
  final bool narrow;
  final Size page;
  final double width;
  final VoidCallback onStart;

  static const double _buttonsHigh = 40;

  @override
  Widget build(BuildContext context) {
    final strings = NamaaStrings.of(context);
    final start = (page.width * 0.06).clamp(40.0, 96.0);
    final room = width - start - 16;
    final scene = state.scene;
    final alone = scene == WelcomeScene.plant || scene == WelcomeScene.end;
    return Padding(
      padding: EdgeInsetsDirectional.only(start: start, end: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                // Only very large words need it.
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 72),
                    child: Stack(
                      alignment: AlignmentDirectional.centerStart,
                      children: [
                        _greeting(context, WelcomeScene.plant, strings, room),
                        _shows(
                          !alone,
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final scene
                                  in WelcomeScene.values.skip(1).take(4))
                                _Chapter(
                                  scene,
                                  state: state,
                                  narrow: narrow,
                                  room: room,
                                ),
                            ],
                          ),
                        ),
                        _end(context, strings, room),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          _buttons(context, strings),
          SizedBox(height: (page.height * 0.09).clamp(40.0, 88.0)),
        ],
      ),
    );
  }

  Widget _shows(bool shown, Widget child) => IgnorePointer(
    ignoring: !shown,
    child: ExcludeSemantics(
      excluding: !shown,
      child: ExcludeFocus(
        excluding: !shown,
        child: WelcomeRise(shown: shown, by: 8, child: child),
      ),
    ),
  );

  /// The first scene and the last have their words alone.
  Widget _greeting(
    BuildContext context,
    WelcomeScene scene,
    NamaaStrings strings,
    double room,
  ) {
    final style = narrow ? WelcomeText.displayNarrow : NamaaText.display;
    final shown = state.scene == scene;
    return _shows(
      shown,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: NamaaSpace.s2,
        children: [
          WelcomeTitle(
            lines: WelcomeLines.title(
              scene.title(strings),
              style,
              room,
              context,
            ),
            style: style,
            color: NamaaColors.of(context).text,
            round: state.round,
            shown: shown && !state.opening,
            align: CrossAxisAlignment.start,
          ),
          WelcomeSays(
            lines: [
              for (final line in scene.lines(strings))
                WelcomeLines.balanced(line, WelcomeText.lead, room, context),
            ],
            shown: 0,
            active: shown,
            style: WelcomeText.lead,
            center: false,
          ),
        ],
      ),
    );
  }

  /// The last words, and the start button right under them.
  Widget _end(BuildContext context, NamaaStrings strings, double room) {
    const under = NamaaSpace.s5;
    final short = narrow || page.height <= WelcomeDesktop._low;
    final high = short ? 60.0 : 68.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // As much as is under them, so the words stay in the middle.
        SizedBox(height: under + high),
        _greeting(context, WelcomeScene.end, strings, room),
        const SizedBox(height: under),
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: high),
          child: state.scene == WelcomeScene.end
              ? _start(context, strings, high: high, short: short)
              : null,
        ),
        // The button is higher than the one of the other scenes, and the words
        // go up by half of that.
        SizedBox(height: high - _buttonsHigh),
      ],
    );
  }

  Widget _start(
    BuildContext context,
    NamaaStrings strings, {
    required double high,
    required bool short,
  }) => _StartShows(
    key: ValueKey(state.round),
    // In a narrow window the key stands a little outside the words.
    builder: (context, start, key) => OverflowBox(
      fit: OverflowBoxFit.deferToChild,
      alignment: AlignmentDirectional.centerStart,
      maxWidth: double.infinity,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 20,
        children: [
          IgnorePointer(
            ignoring: start == 0,
            child: Opacity(
              opacity: start,
              child: NamaaButton(
                label: strings.welcomeStart,
                steady: true,
                style: NamaaStyle(
                  width: short ? 240 : 300,
                  height: high,
                  corners: BorderRadius.circular(34),
                  text: short ? WelcomeText.startNarrow : WelcomeText.start,
                ),
                onPressed: onStart,
              ),
            ),
          ),
          Opacity(opacity: key, child: _enter(strings)),
        ],
      ),
    ),
  );

  Widget _enter(NamaaStrings strings) => ExcludeSemantics(
    child: WelcomeKeycap(
      LogicalKeyboardKey.enter,
      label: strings.welcomeKeyEnter,
      beside: true,
    ),
  );

  Widget _buttons(BuildContext context, NamaaStrings strings) {
    final parts = WelcomeScope.of(context);
    final end = state.scene == WelcomeScene.end;
    final goes = state.done && !end;
    const width = NamaaStyle(width: 160);
    return SizedBox(
      height: _buttonsHigh,
      child: Stack(
        alignment: AlignmentDirectional.centerStart,
        clipBehavior: Clip.none,
        children: [
          IgnorePointer(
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
                    style: width,
                    onPressed: () => parts.cubit.go(1),
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: 172,
            top: 6,
            child: _Appears(shown: goes, wait: 180, child: _enter(strings)),
          ),
        ],
      ),
    );
  }
}

/// Shows the start button, and then its key. Nothing moves.
class _StartShows extends StatelessWidget {
  const _StartShows({super.key, required this.builder});

  /// Gets how much each of the two shows.
  final Widget Function(BuildContext context, double start, double key) builder;

  static const _length = 640, _key = 2800, _keyLength = 360;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return builder(context, 1, 1);
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: _key + _keyLength),
      builder: (context, time, _) {
        double shows(int from, int length) =>
            ((time * (_key + _keyLength) - from) / length).clamp(0.0, 1.0);
        return builder(
          context,
          NamaaMotion.easeMorph.transform(
            shows(WelcomeTimes.desktopStart.inMilliseconds, _length),
          ),
          Curves.ease.transform(shows(_key, _keyLength)),
        );
      },
    );
  }
}

/// Shows in 360 after [wait], and goes in 180.
class _Appears extends StatelessWidget {
  const _Appears({
    required this.shown,
    required this.wait,
    required this.child,
  });

  final bool shown;
  final int wait;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ms = shown ? wait + 360 : 180;
    return AnimatedOpacity(
      opacity: shown ? 1 : 0,
      duration: NamaaMotion.of(context, Duration(milliseconds: ms)),
      curve: shown ? Interval(wait / ms, 1, curve: Curves.ease) : Curves.ease,
      child: child,
    );
  }
}

/// A scene in the list beside the stage. The open one is larger, and says its
/// line.
class _Chapter extends StatelessWidget {
  const _Chapter(
    this.scene, {
    required this.state,
    required this.narrow,
    required this.room,
  });

  final WelcomeScene scene;
  final WelcomeState state;
  final bool narrow;
  final double room;

  @override
  Widget build(BuildContext context) {
    final cubit = WelcomeScope.of(context).cubit;
    final colors = NamaaColors.of(context);
    final strings = NamaaStrings.of(context);
    final on = scene == state.scene;
    final far = scene.index > state.reached.index;
    final large = narrow ? WelcomeText.sceneNarrow : NamaaText.title1;
    final lines = WelcomeLines.title(
      scene.title(strings),
      on ? large : NamaaText.title3,
      room,
      context,
    );
    final most = math.min(400.0, room);
    final answers = [
      for (final line in scene.lines(strings))
        WelcomeLines.balanced(line, NamaaText.body, most, context),
    ];
    final duration = NamaaMotion.of(context, NamaaMotion.baseEnter);
    return AnimatedPadding(
      duration: duration,
      curve: NamaaMotion.easeEnter,
      padding: EdgeInsets.only(bottom: on ? 16 : 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NamaaPressable(
            onTap: far ? null : () => cubit.open(scene),
            enabled: !far,
            label: scene.title(strings),
            selected: on,
            scale: 1,
            radius: 8,
            builder: (context, press) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: AnimatedOpacity(
                opacity: far ? 0.45 : 1,
                duration: duration,
                child: ExcludeSemantics(
                  child: AnimatedDefaultTextStyle(
                    duration: duration,
                    curve: NamaaMotion.easeEnter,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    style: (on ? large : NamaaText.title3).copyWith(
                      color: on || press.hovered ? colors.text : colors.text3,
                    ),
                    child: Text(lines.join('\n')),
                  ),
                ),
              ),
            ),
          ),
          WelcomeTurnOpen(
            open: on,
            child: ExcludeSemantics(
              excluding: !on,
              child: WelcomeSays(
                lines: answers,
                shown: state.lineOf(scene),
                active: on,
                style: NamaaText.body,
                center: false,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens the height of [child] and shows it.
class WelcomeTurnOpen extends StatelessWidget {
  const WelcomeTurnOpen({super.key, required this.open, required this.child});

  final bool open;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween<double>(end: open ? 1 : 0),
    duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
    curve: NamaaMotion.easeEnter,
    child: _Appears(shown: open, wait: open ? 120 : 0, child: child),
    builder: (context, t, child) => ClipRect(
      child: Align(
        alignment: AlignmentDirectional.topStart,
        heightFactor: t,
        child: child,
      ),
    ),
  );
}
