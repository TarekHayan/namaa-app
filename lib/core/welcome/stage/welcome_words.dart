import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_glass_tokens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';
import 'package:namaa/core/welcome/stage/welcome_look.dart';
import 'package:namaa/core/welcome/stage/welcome_scope.dart';
import 'package:namaa/core/welcome/stage/welcome_warm_up.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// Breaks words into lines of nearly the same length.
abstract final class WelcomeLines {
  /// A title that does not fit in one line breaks after its comma or question
  /// mark, or before "in" and "or", and never in the middle of a phrase that
  /// fits.
  static List<String> title(
    String text,
    TextStyle style,
    double width,
    BuildContext context,
  ) {
    if (_width(text, style, context) <= width) return [text];
    final words = text.split(' ');
    var at = words.indexWhere((word) => RegExp(r'[،,؟?]$').hasMatch(word)) + 1;
    if (at == 0) {
      at = words.indexWhere((word) => {'في', 'أو', 'in', 'or'}.contains(word));
    }
    if (at < 1 || at >= words.length) {
      return balanced(text, style, width, context);
    }
    return [
      ...balanced(words.take(at).join(' '), style, width, context),
      ...balanced(words.skip(at).join(' '), style, width, context),
    ];
  }

  static List<String> balanced(
    String text,
    TextStyle style,
    double width,
    BuildContext context,
  ) {
    final words = text.split(' ');
    final sizes = [for (final word in words) _width(word, style, context)];
    final space = _width('a a', style, context) - _width('aa', style, context);
    List<String> fill(double most) {
      final lines = <String>[];
      var line = <String>[], length = 0.0;
      for (final (i, word) in words.indexed) {
        if (line.isNotEmpty && length + space + sizes[i] > most) {
          lines.add(line.join(' '));
          (line, length) = ([], 0);
        }
        length += (line.isEmpty ? 0 : space) + sizes[i];
        line.add(word);
      }
      return lines..add(line.join(' '));
    }

    final count = fill(width).length;
    if (count == 1) return [text];
    // The narrowest width that needs no more lines.
    var low = sizes.reduce(math.max), high = width;
    if (low >= high) return fill(width);
    for (var i = 0; i < 12; i++) {
      final middle = (low + high) / 2;
      fill(middle).length > count ? low = middle : high = middle;
    }
    return fill(high);
  }

  static double _width(String text, TextStyle style, BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  /// The height of one line with the text size of the user.
  static double lineHeight(TextStyle style, BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
}

/// The title of a scene, which arrives word by word each time [round] changes.
class WelcomeTitle extends StatefulWidget {
  const WelcomeTitle({
    super.key,
    required this.lines,
    required this.style,
    required this.color,
    required this.round,
    this.shown = true,
    this.align = CrossAxisAlignment.center,
    this.lead = 160,
  });

  final List<String> lines;
  final TextStyle style;
  final Color color;
  final Object round;

  /// Starts the words. Before it they do not show.
  final bool shown;
  final CrossAxisAlignment align;

  /// Before the first word, in milliseconds.
  final int lead;

  @override
  State<WelcomeTitle> createState() => _WelcomeTitleState();
}

class _WelcomeTitleState extends State<WelcomeTitle>
    with SingleTickerProviderStateMixin {
  static const _step = 70, _word = 720;

  late final _time = AnimationController(vsync: this);
  int get _count => widget.lines.fold(0, (n, line) => n + _words(line).length);
  static List<String> _words(String line) => line.split(' ');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _time.value = 1;
    } else if (_time.value == 0 && widget.shown) {
      _play();
    }
  }

  void _play() {
    _time.duration = Duration(
      milliseconds: widget.lead + _step * (_count - 1) + _word,
    );
    if (!MediaQuery.disableAnimationsOf(context)) _time.forward(from: 0);
  }

  @override
  void didUpdateWidget(WelcomeTitle old) {
    super.didUpdateWidget(old);
    if (widget.shown && (old.round != widget.round || !old.shown)) _play();
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style.copyWith(color: widget.color);
    var n = 0;
    return Semantics(
      header: true,
      label: widget.lines.join(' '),
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: widget.align,
        children: [
          for (final line in widget.lines)
            Text.rich(
              TextSpan(
                children: [
                  for (final (i, word) in _words(line).indexed) ...[
                    if (i > 0) const TextSpan(text: ' '),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: _arriving(n++, style, word),
                    ),
                  ],
                ],
              ),
              style: style,
              // The words are boxes in the line, which must not make it taller.
              strutStyle: StrutStyle.fromTextStyle(
                style,
                forceStrutHeight: true,
              ),
              maxLines: 1,
              softWrap: false,
            ),
        ],
      ),
    );
  }

  Widget _arriving(int n, TextStyle style, String word) => AnimatedBuilder(
    animation: _time,
    child: Text(word, style: style, textScaler: TextScaler.noScaling),
    builder: (context, child) {
      if (_time.isCompleted) return child!;
      final now = _time.value * (_time.duration?.inMilliseconds ?? 1);
      final t = NamaaMotion.easeEnter.transform(
        ((now - widget.lead - _step * n) / _word).clamp(0.0, 1.0),
      );
      return Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 0.45 * style.fontSize! * (1 - t)),
          child: Transform.scale(
            scale: 0.96 + 0.04 * t,
            child: ImageFiltered(
              enabled: t > 0 && t < 0.99,
              imageFilter: ui.ImageFilter.blur(
                sigmaX: welcomeBlur(t),
                sigmaY: welcomeBlur(t),
                tileMode: TileMode.decal,
              ),
              child: child,
            ),
          ),
        ),
      );
    },
  );
}

/// What a scene says below its title. It keeps the room of its longest line,
/// so that nothing moves when it answers.
class WelcomeSays extends StatelessWidget {
  const WelcomeSays({
    super.key,
    required this.lines,
    required this.shown,
    required this.active,
    required this.style,
    this.center = true,
  });

  /// Every answer, already broken into lines.
  final List<List<String>> lines;
  final int shown;

  /// Only the scene that is open is read out.
  final bool active;
  final TextStyle style;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final color = NamaaColors.of(context).text2;
    return Semantics(
      container: true,
      liveRegion: active,
      label: active ? lines[shown].join(' ') : null,
      excludeSemantics: true,
      child: Stack(
        alignment: center ? Alignment.topCenter : AlignmentDirectional.topStart,
        children: [
          for (final (i, line) in lines.indexed)
            _Line(
              shown: i == shown,
              child: Text(
                line.join('\n'),
                textAlign: center ? TextAlign.center : TextAlign.start,
                style: style.copyWith(color: color),
              ),
            ),
        ],
      ),
    );
  }
}

/// Rises by 6 as it shows, and goes at once.
class _Line extends StatelessWidget {
  const _Line({required this.shown, required this.child});

  final bool shown;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      WelcomeRise(shown: shown, by: 6, wait: 120, child: child);
}

/// Rises by [by] and shows after [wait]. It goes in 180.
class WelcomeRise extends StatelessWidget {
  const WelcomeRise({
    super.key,
    required this.shown,
    required this.by,
    this.wait = 0,
    this.from = 1,
    required this.child,
  });

  final bool shown;
  final double by;
  final int wait;

  /// The size it grows from.
  final double from;

  final Widget child;

  static const int _length = 640;

  @override
  Widget build(BuildContext context) {
    final all = shown ? _length + wait : 180;
    return TweenAnimationBuilder(
      tween: Tween<double>(end: shown ? 1 : 0),
      duration: NamaaMotion.of(context, Duration(milliseconds: all)),
      child: child,
      builder: (context, time, child) {
        final double seen, moved;
        if (shown) {
          final ms = time * all - wait;
          seen = Curves.ease.transform((ms / 360).clamp(0.0, 1.0));
          moved = NamaaMotion.easeEnter.transform(
            (ms / _length).clamp(0.0, 1.0),
          );
        } else {
          seen = moved = Curves.ease.transform(time);
        }
        return Opacity(
          opacity: seen,
          child: Transform.translate(
            offset: Offset(0, by * (1 - moved)),
            child: Transform.scale(
              scale: from + (1 - from) * moved,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Rises by 8 as it shows. While it does not, no touch, key or screen reader
/// finds it.
class WelcomeShows extends StatelessWidget {
  const WelcomeShows({
    super.key,
    required this.shown,
    this.wait = 0,
    this.from = 1,
    required this.child,
  });

  final bool shown;
  final int wait;

  /// The size it grows from.
  final double from;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !shown,
    child: ExcludeSemantics(
      excluding: !shown,
      child: ExcludeFocus(
        excluding: !shown,
        child: WelcomeRise(
          shown: shown,
          by: 8,
          wait: wait,
          from: from,
          child: child,
        ),
      ),
    ),
  );
}

/// What is around the stage. It comes once the plant has grown, and goes when
/// the story is left.
class WelcomeAround extends StatelessWidget {
  const WelcomeAround({super.key, required this.state, required this.child});

  final WelcomeState state;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shown = !state.opening && !state.leaving;
    return IgnorePointer(
      ignoring: !shown,
      child: AnimatedOpacity(
        opacity: shown ? 1 : 0,
        duration: NamaaMotion.of(
          context,
          state.leaving ? NamaaMotion.fastExit : NamaaMotion.calmEnter,
        ),
        child: child,
      ),
    );
  }
}

/// A key of the keyboard, which goes down with the real one.
class WelcomeKeycap extends StatelessWidget {
  const WelcomeKeycap(
    this.keyboardKey, {
    super.key,
    required this.label,
    this.held = false,
    this.beside = false,
  });

  final LogicalKeyboardKey keyboardKey;
  final String label;

  /// Down without the real key.
  final bool held;

  /// Beside a button its words are smaller.
  final bool beside;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    return ValueListenableBuilder(
      valueListenable: WelcomeScope.of(context).keys,
      builder: (context, keys, _) {
        final down = held || keys.contains(keyboardKey);
        return AnimatedContainer(
          duration: NamaaMotion.of(context, const Duration(milliseconds: 90)),
          transform: Matrix4.translationValues(0, down ? 2 : 0, 0),
          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: down ? colors.text : colors.softPress,
          ),
          child: CustomPaint(
            painter: _KeyFace(down ? colors.text : colors.fill, down),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                style: (beside ? WelcomeText.count : WelcomeText.key).copyWith(
                  height: 18 / (beside ? 12 : 13),
                  fontWeight: beside ? FontWeight.w400 : FontWeight.w500,
                  color: down ? colors.bg : colors.text,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The top of a key, 2 above its side. The padding of the key is outside it.
class _KeyFace extends CustomPainter {
  const _KeyFace(this.color, this.down);

  final Color color;
  final bool down;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTRB(-8, 0, size.width + 8, size.height - (down ? 0 : 2)),
      const Radius.circular(8),
    ),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_KeyFace old) => old.color != color || old.down != down;
}

/// Changes the language of the whole app. It names the other one.
class WelcomeLanguage extends StatelessWidget {
  const WelcomeLanguage({super.key});

  void _switch(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    unawaited(
      context.read<AccountCubit>().chooseLanguage(arabic ? 'en' : 'ar'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = NamaaColors.of(context);
    return NamaaPressable(
      onTap: () => _switch(context),
      builder: (context, press) => NamaaGlass(
        kind: NamaaGlassKind.bar,
        radius: NamaaRadius.md,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: mobile ? NamaaMobile.touch : NamaaDesktop.round,
          ),
          child: Padding(
            padding: EdgeInsetsDirectional.only(
              start: mobile ? 16 : 12,
              end: mobile ? 20 : 14,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                const NamaaIcon(
                  PhosphorIconsLight.translate,
                  size: NamaaIconSize.sm,
                ),
                Text(
                  NamaaStrings.of(context).welcomeLanguageSwitch,
                  style: NamaaText.label.copyWith(
                    color: colors.text,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What a scene asks for, and the one gesture that does all of it.
class WelcomeHints extends StatelessWidget {
  const WelcomeHints({super.key, required this.state, this.narrow = false});

  final WelcomeState state;

  /// A narrow window of the computer.
  final bool narrow;

  /// The most room that a scene needs on the phone, with the text size of the
  /// user.
  static double heightOf(BuildContext context, double width) {
    final strings = NamaaStrings.of(context);
    double words(String text, TextStyle style, double icon) =>
        WelcomeLines.balanced(text, style, width - icon - 8, context).length *
        WelcomeLines.lineHeight(style, context);
    return [
      for (final hint in WelcomeHint.values)
        switch (_Hint._phone(hint, strings)) {
          (final one, final all) =>
            words(one, NamaaText.body, NamaaIconSize.md) +
                (all == null
                    ? 0
                    : math.max(
                        NamaaMobile.touch,
                        words(all, NamaaText.small, NamaaIconSize.sm),
                      )),
        },
    ].reduce(math.max);
  }

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      for (final hint in WelcomeHint.values)
        WelcomeShows(
          shown: state.hint == hint,
          child: _Hint(
            hint,
            shown: state.hint == hint,
            held: state.handOnSpace,
            narrow: narrow,
          ),
        ),
    ],
  );
}

class _Hint extends StatelessWidget {
  const _Hint(
    this.hint, {
    required this.shown,
    required this.held,
    required this.narrow,
  });

  final WelcomeHint hint;
  final bool shown;
  final bool held;
  final bool narrow;

  static (String, String?) _phone(WelcomeHint hint, NamaaStrings s) =>
      switch (hint) {
        WelcomeHint.plant => (s.welcomeHintPhonePlant, null),
        WelcomeHint.pieces => (
          s.welcomeHintPhonePieces,
          s.welcomeHintPhonePiecesShake,
        ),
        WelcomeHint.choose => (
          s.welcomeHintPhoneChoose,
          s.welcomeHintPhoneChooseShake,
        ),
        WelcomeHint.friends => (s.welcomeHintPhoneFriends, null),
        WelcomeHint.race => (
          s.welcomeHintPhoneRace,
          s.welcomeHintPhoneRaceShake,
        ),
        WelcomeHint.tick => (s.welcomeHintPhoneTick, null),
        WelcomeHint.internet => (s.welcomeHintPhoneInternet, null),
      };

  static (String, String?) _computer(WelcomeHint hint, NamaaStrings s) =>
      switch (hint) {
        WelcomeHint.plant => (
          s.welcomeHintDesktopPlant,
          s.welcomeHintDesktopPlantSpace,
        ),
        WelcomeHint.pieces => (
          s.welcomeHintDesktopPieces,
          s.welcomeHintDesktopPiecesSpace,
        ),
        WelcomeHint.choose => (
          s.welcomeHintDesktopChoose,
          s.welcomeHintDesktopChooseSpace,
        ),
        WelcomeHint.friends => (s.welcomeHintDesktopFriends, null),
        WelcomeHint.race => (
          s.welcomeHintDesktopRace,
          s.welcomeHintDesktopRaceSpace,
        ),
        WelcomeHint.tick => (s.welcomeHintDesktopTick, null),
        WelcomeHint.internet => (
          s.welcomeHintDesktopInternet,
          s.welcomeHintDesktopInternetSpace,
        ),
      };

  @override
  Widget build(BuildContext context) {
    final parts = WelcomeScope.of(context);
    final mobile = parts.cubit.mobile;
    final colors = NamaaColors.of(context);
    final strings = NamaaStrings.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    final (one, all) = (mobile ? _phone : _computer)(hint, strings);
    final icon = mobile || !narrow ? NamaaIconSize.md : NamaaIconSize.sm;
    final words = mobile
        ? NamaaText.body
        : narrow
        ? NamaaText.small
        : NamaaText.label.copyWith(fontWeight: FontWeight.w400);
    final first = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        WelcomeWiggle(
          kind: WelcomeWiggleKind.press,
          on: mobile && shown,
          child: NamaaIcon(
            mobile
                ? (hint == WelcomeHint.pieces
                      ? PhosphorIconsLight.handSwipeRight
                      : PhosphorIconsLight.handTap)
                : PhosphorIconsLight.mouseLeftClick,
            size: icon,
            color: colors.text,
          ),
        ),
        Flexible(
          child: Text(one, style: words.copyWith(color: colors.text)),
        ),
      ],
    );
    final Widget? second = all == null || mobile && still
        ? null
        : NamaaPressable(
            onTap: parts.cubit.wholeScene,
            radius: 12,
            scale: 1,
            canFocus: shown,
            builder: (context, press) => ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  if (mobile)
                    WelcomeWiggle(
                      kind: WelcomeWiggleKind.shake,
                      on: shown,
                      child: NamaaIcon(
                        PhosphorIconsLight.vibrate,
                        size: NamaaIconSize.sm,
                        color: colors.text2,
                      ),
                    )
                  else
                    WelcomeKeycap(
                      LogicalKeyboardKey.space,
                      label: strings.welcomeKeySpace,
                      held: held,
                    ),
                  Flexible(
                    child: Text(
                      all,
                      style: (mobile ? NamaaText.small : words).copyWith(
                        color: colors.text2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
    return Flex(
      direction: mobile ? Axis.vertical : Axis.horizontal,
      mainAxisSize: MainAxisSize.min,
      spacing: mobile ? 0 : (narrow ? 16 : 24),
      children: [
        if (mobile) first else Flexible(child: first),
        if (second != null)
          if (mobile) second else Flexible(child: second),
      ],
    );
  }
}

enum WelcomeWiggleKind {
  /// A finger that presses.
  press(1800, 0),

  /// A phone that shakes twice.
  shake(2400, 900);

  const WelcomeWiggleKind(this.ms, this.wait);

  final int ms;
  final int wait;
}

/// Acts out a gesture again and again while its words show.
class WelcomeWiggle extends StatefulWidget {
  const WelcomeWiggle({
    super.key,
    required this.kind,
    required this.on,
    required this.child,
  });

  final WelcomeWiggleKind kind;
  final bool on;
  final Widget child;

  @override
  State<WelcomeWiggle> createState() => _WelcomeWiggleState();
}

class _WelcomeWiggleState extends State<WelcomeWiggle>
    with TickerProviderStateMixin {
  late final _lead = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.kind.wait),
  );
  late final _time = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.kind.ms),
  );

  static final _press = _through(1, [(0.3, 0.82), (0.6, 1), (1, 1)]);
  static final _shake = _through(0, [
    (0.08, -14),
    (0.16, 14),
    (0.24, -14),
    (0.32, 14),
    (0.4, 0),
    (1, 0),
  ]);

  /// Goes through each value at its share of the time.
  static Animatable<double> _through(
    double from,
    List<(double, double)> stops,
  ) {
    var at = 0.0, value = from;
    return TweenSequence([
      for (final (time, to) in stops)
        () {
          final item = TweenSequenceItem(
            tween: Tween(
              begin: value,
              end: to,
            ).chain(CurveTween(curve: NamaaMotion.easeMorph)),
            weight: time - at,
          );
          (at, value) = (time, to);
          return item;
        }(),
    ]);
  }

  @override
  void initState() {
    super.initState();
    _lead.addStatusListener((status) {
      if (status == AnimationStatus.completed) _time.repeat();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update();
  }

  @override
  void didUpdateWidget(WelcomeWiggle old) {
    super.didUpdateWidget(old);
    if (old.on != widget.on) _update();
  }

  void _update() {
    if (widget.on && !MediaQuery.disableAnimationsOf(context)) {
      if (!_lead.isAnimating && !_time.isAnimating) _lead.forward(from: 0);
    } else {
      _lead.reset();
      _time.reset();
    }
  }

  @override
  void dispose() {
    _lead.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _time,
    child: widget.child,
    builder: (context, child) => switch (widget.kind) {
      WelcomeWiggleKind.press => Transform.scale(
        scale: _press.evaluate(_time),
        child: child,
      ),
      WelcomeWiggleKind.shake => Transform.rotate(
        angle: _shake.evaluate(_time) * math.pi / 180,
        child: child,
      ),
    },
  );
}

/// Asks for what the scene needs: [child] plays once each time [asked] grows.
class WelcomeAsks extends StatefulWidget {
  const WelcomeAsks({
    super.key,
    required this.asked,
    required this.move,
    required this.length,
    required this.child,
  });

  final int asked;

  /// Makes the picture at a moment from 0 to 1.
  final Matrix4 Function(double t) move;
  final Duration length;
  final Widget child;

  /// The stage goes 14 towards the next scene, and comes back.
  static Matrix4 nudge(double t, double direction) {
    final by = t < 0.3 ? _leg(0, 14, t / 0.3) : _leg(14, 0, (t - 0.3) / 0.7);
    return Matrix4.translationValues(by * direction, 0, 0);
  }

  /// The words grow, shrink and rest.
  static Matrix4 beg(double t) {
    final scale = t < 0.25
        ? _leg(1, 1.08, t / 0.25)
        : t < 0.6
        ? _leg(1.08, 0.98, (t - 0.25) / 0.35)
        : _leg(0.98, 1, (t - 0.6) / 0.4);
    return Matrix4.diagonal3Values(scale, scale, 1);
  }

  static double _leg(double from, double to, double t) =>
      from + (to - from) * NamaaMotion.easeEnter.transform(t.clamp(0.0, 1.0));

  @override
  State<WelcomeAsks> createState() => _WelcomeAsksState();
}

class _WelcomeAsksState extends State<WelcomeAsks>
    with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: widget.length);

  @override
  void didUpdateWidget(WelcomeAsks old) {
    super.didUpdateWidget(old);
    if (widget.asked > old.asked && !MediaQuery.disableAnimationsOf(context)) {
      _time.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _time,
    child: widget.child,
    builder: (context, child) => Transform(
      alignment: Alignment.center,
      transform: _time.isAnimating
          ? widget.move(_time.value)
          : Matrix4.identity(),
      child: child,
    ),
  );
}

/// The start button of the phone comes out of the last dot, which falls first.
class WelcomeStartShows extends StatelessWidget {
  const WelcomeStartShows({
    super.key,
    required this.round,
    required this.builder,
  });

  final int round;

  /// Gets how much the word of the button shows.
  final Widget Function(BuildContext context, double word) builder;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return builder(context, 1);
    return TweenAnimationBuilder(
      key: ValueKey(round),
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 2800),
      builder: (context, time, _) {
        final t = ((time * 2800 - 1700) / 1100).clamp(0.0, 1.0);
        final double fall = t < 0.3
            ? -52 * (1 - NamaaMotion.easeMorph.transform(t / 0.3))
            : 0;
        final double open = t < 0.3
            ? 0
            : NamaaMotion.easeEnter.transform((t - 0.3) / 0.7);
        return Transform.translate(
          offset: Offset(0, fall),
          child: ClipRRect(
            clipper: _Bar(open),
            child: builder(context, ((t - 0.6) / 0.4).clamp(0.0, 1.0)),
          ),
        );
      },
    );
  }
}

class _Bar extends CustomClipper<RRect> {
  const _Bar(this.open);

  final double open;

  @override
  RRect getClip(Size size) {
    const bar = Size(40, 8);
    final now = Size.lerp(bar, size, open)!;
    final radius = ui.lerpDouble(
      bar.height / 2,
      math.min(NamaaRadius.md, size.height / 2),
      open,
    )!;
    return RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: now.width,
        height: now.height,
      ),
      Radius.circular(radius),
    );
  }

  @override
  bool shouldReclip(_Bar old) => old.open != open;
}
