import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/core/onboarding/opening/opening_plan.dart';
import 'package:namaa/core/onboarding/stage/name_words.dart';
import 'package:namaa/core/onboarding/stage/onboarding_plan.dart';
import 'package:namaa/core/onboarding/stage/onboarding_type.dart';
import 'package:namaa/core/onboarding/stage/reading_time.dart';
import 'package:namaa/core/onboarding/stretch_word.dart';
import 'package:namaa/core/welcome/stage/welcome_words.dart';

/// "Let us get to know you", before the first step. The times count from when
/// the page comes, which is when the one before it begins to leave.
class OpeningView extends StatefulWidget {
  const OpeningView({super.key, required this.onLeaving, required this.onGone});

  /// The sentence begins to leave, by itself or passed: the names come.
  final VoidCallback onLeaving;

  /// Nothing of it shows any more.
  final VoidCallback onGone;

  @override
  State<OpeningView> createState() => _OpeningViewState();
}

class _OpeningViewState extends State<OpeningView>
    with TickerProviderStateMixin {
  /// The page before is gone by now.
  static const _starts = Duration(milliseconds: 240);

  /// Counted from [_starts].
  static const _comes = [
    Duration(milliseconds: 60),
    Duration(milliseconds: 230),
    Duration(milliseconds: 400),
  ];
  static const _stretches = Duration(milliseconds: 760);
  static const _leaves = Duration(milliseconds: 2150);

  /// With reduce motion it stands this long.
  static const _stands = Duration(milliseconds: 1500);

  /// The sentence fades for 260, after 60.
  static const _fades = Duration(milliseconds: 320);

  late final _words = List.generate(3, (_) => StretchController(vsync: this));
  late final _fade = AnimationController(vsync: this, duration: _fades);
  final _shown = [false, false, false];
  final List<Timer> _timers = [];
  bool _opened = false, _began = false, _leaving = false, _set = false;

  /// The sentence as it is read aloud.
  String _sentence = '';

  /// The window and the language of the last build.
  Object? _around;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_key);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sentence = NamaaStrings.of(context).onboardingOpeningSentence;
    if (_set) return;
    _set = true;
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _shown.fillRange(0, 3, true);
      _opened = true;
    }
    _after(still ? Duration.zero : _starts, _begin);
  }

  void _after(Duration delay, VoidCallback then) =>
      _timers.add(Timer(delay, then));

  void _begin() {
    final still = MediaQuery.disableAnimationsOf(context);
    _began = true;
    NamaaHaptics.light(context);
    if (!still) {
      for (var i = 0; i < 3; i++) {
        _after(_comes[i], () => setState(() => _shown[i] = true));
      }
    }
    _after(_stretches, () {
      NamaaHaptics.tick(context);
      if (!_opened) setState(() => _opened = true);
    });
    var leaves = still ? _stands : _leaves;
    // A screen reader is let read it first.
    if (MediaQuery.accessibleNavigationOf(context)) {
      final read = readingTime(_sentence);
      if (read > leaves) leaves = read;
    }
    _after(leaves, _pass);
  }

  /// Leaves with its motion, once.
  void _pass() {
    if (!_began || _leaving || !mounted) return;
    for (final timer in _timers) {
      timer.cancel();
    }
    setState(() => _leaving = true);
    widget.onLeaving();
    if (MediaQuery.disableAnimationsOf(context)) {
      widget.onGone();
    } else {
      unawaited(
        _fade.forward().then((_) {
          if (mounted) widget.onGone();
        }),
      );
    }
  }

  bool _key(KeyEvent event) {
    final key = event.logicalKey;
    if (event is! KeyDownEvent ||
        _leaving ||
        !(ModalRoute.isCurrentOf(context) ?? true) ||
        (key != LogicalKeyboardKey.enter &&
            key != LogicalKeyboardKey.numpadEnter &&
            key != LogicalKeyboardKey.space)) {
      return false;
    }
    // On the language button the key is its own.
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused?.findAncestorWidgetOfExactType<WelcomeLanguage>() != null) {
      return false;
    }
    _pass();
    return true;
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_key);
    for (final timer in _timers) {
      timer.cancel();
    }
    for (final word in _words) {
      word.dispose();
    }
    _fade.dispose();
    super.dispose();
  }

  void _place(Size size) {
    final strings = NamaaStrings.of(context);
    final media = MediaQuery.of(context);
    final mobile = NamaaDevice.isMobile(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final texts = [
      strings.onboardingOpeningWord1,
      strings.onboardingOpeningWord2,
      strings.onboardingOpeningWord3,
    ];
    for (var i = 0; i < 3; i++) {
      // Only "know" stretches, after its ain: the others stay as written.
      final ain = i == 1 ? texts[i].indexOf('ع') : -1;
      _words[i].setText(texts[i], after: ain < 0 ? null : ain, stretch: i == 1);
    }
    final measures = [for (final word in _words) NameWords.measure(word)];
    var places = openingWords(
      size: size,
      mobile: mobile,
      rtl: rtl,
      words: measures,
      opened: _opened,
    );
    if (_leaving) {
      final ghosts = (measures[0], measures[0]);
      final page = mobile
          ? OnboardingPlan.mobile(
              size: size,
              safe: media.viewPadding,
              keyboard: 0,
              rtl: rtl,
              large: false,
              words: ghosts,
            )
          : OnboardingPlan.desktop(
              size: size,
              rtl: rtl,
              large: false,
              words: ghosts,
            );
      places = leavingWords(
        places,
        size: size,
        mobile: mobile,
        rtl: rtl,
        question: page.question,
        questionSize: OnboardingText.question(
          mobile: mobile,
          small: page.small,
        ).fontSize!,
        words: measures,
      );
    }
    // A new window or language puts the words in place at once.
    final around = (size, strings.localeName);
    final now = _around != null && _around != around;
    _around = around;
    for (var i = 0; i < 3; i++) {
      final place = places[i];
      // Until its turn it waits, a little smaller.
      final scale = _shown[i] ? 1.0 : 0.9;
      _words[i].fitInto(
        StretchRoom(
          middle: place.middle,
          width: math.max(0, place.width * scale),
          maxSize: place.size * scale,
          grow: 1,
        ),
        now: now || !_shown[i],
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      ignoring: _leaving,
      child: ExcludeSemantics(
        excluding: _leaving,
        child: Listener(
          key: const Key('opening'),
          behavior: HitTestBehavior.opaque,
          onPointerUp: (_) => _pass(),
          child: Semantics(
            container: true,
            liveRegion: true,
            label: _sentence,
            onTap: _pass,
            child: FadeTransition(
              opacity: ReverseAnimation(
                CurvedAnimation(
                  parent: _fade,
                  curve: const Interval(60 / 320, 1, curve: Curves.ease),
                ),
              ),
              child: LayoutBuilder(
                builder: (context, box) {
                  _place(box.biggest);
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      for (var i = 0; i < 3; i++)
                        AnimatedOpacity(
                          opacity: _shown[i] ? 1 : 0,
                          duration: still
                              ? Duration.zero
                              : NamaaMotion.fastEnter,
                          child: StretchWord(controller: _words[i]),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
