import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/core/onboarding/gender/gender_plan.dart';
import 'package:namaa/core/onboarding/stage/step_pieces.dart';
import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// "How should we talk to you?" with its two halves of the screen. The words
/// in them are drawn by the stage; these are what a person presses.
class GenderStep extends StatefulWidget {
  const GenderStep({
    super.key,
    required this.plan,
    required this.shown,
    required this.turn,
    required this.questionDelay,
    required this.chosen,
    required this.choosing,
    required this.onChoose,
    required this.onHot,
  });

  final GenderPlan plan;
  final bool shown;

  /// Grows each time the step is come into.
  final int turn;
  final Duration questionDelay;
  final Gender? chosen;
  final bool choosing;
  final ValueChanged<Gender> onChoose;

  /// The word under the pointer or the keyboard.
  final ValueChanged<Gender?> onHot;

  @override
  State<GenderStep> createState() => _GenderStepState();
}

class _GenderStepState extends State<GenderStep> {
  /// The computer waits this long before it listens to the arrows.
  static const _listensAfter = Duration(milliseconds: 400);

  /// Of the line and the question, when a word takes the screen.
  static const _leaves = Duration(milliseconds: 180);

  /// Takes the arrows while no word has the focus.
  final _group = FocusNode(debugLabel: 'gender', skipTraversal: true);
  final Map<Gender, FocusNode> _words = {
    for (final gender in Gender.values)
      gender: FocusNode(debugLabel: gender.name),
  };
  Timer? _listening;
  Gender? _hover, _focused;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_listening == null && widget.shown) _listen();
  }

  @override
  void didUpdateWidget(GenderStep old) {
    super.didUpdateWidget(old);
    if (old.turn == widget.turn) return;
    _hover = _focused = null;
    _listen();
  }

  void _listen() {
    _listening?.cancel();
    _listening = Timer(
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : _listensAfter,
      () {
        if (!mounted || !widget.shown || widget.plan.page.mobile) return;
        if (!_group.hasFocus) _group.requestFocus();
      },
    );
  }

  @override
  void dispose() {
    _listening?.cancel();
    _group.dispose();
    for (final node in _words.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _hot({Gender? hover, Gender? focused}) {
    _hover = hover;
    _focused = focused;
    widget.onHot(_hover ?? _focused);
  }

  /// An arrow goes to the word on its side.
  KeyEventResult _arrows(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final back =
        key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowUp;
    final forward =
        key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowDown;
    if (!back && !forward) return KeyEventResult.ignored;
    final page = widget.plan.page;
    final inOrder = [...Gender.values]
      ..sort((a, b) {
        final one = widget.plan.area(a), two = widget.plan.area(b);
        return page.mobile
            ? one.top.compareTo(two.top)
            : one.left.compareTo(two.left);
      });
    _words[inOrder[forward ? 1 : 0]]!.requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final strings = NamaaStrings.of(context);
    final plan = widget.plan;
    final page = plan.page;
    // Both leave when a word takes the screen, and stay away as the step goes.
    final gone = widget.choosing || !widget.shown && widget.chosen != null;
    final leaves = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _leaves;
    return StepLayer(
      shown: widget.shown,
      fadesIn: true,
      child: Focus(
        focusNode: _group,
        onKeyEvent: _arrows,
        includeSemantics: false,
        child: Stack(
          children: [
            Positioned(
              left: page.side,
              right: page.side,
              top: page.nextQuestion,
              child: AnimatedOpacity(
                key: const Key('gender_question_fade'),
                opacity: gone ? 0 : 1,
                duration: leaves,
                child: NextQuestion(
                  key: const Key('gender_question'),
                  words: strings.onboardingGenderTitle,
                  mobile: page.mobile,
                  turn: widget.turn,
                  delay: widget.questionDelay,
                ),
              ),
            ),
            if (!page.mobile)
              Positioned.fromRect(
                rect: plan.line,
                child: AnimatedOpacity(
                  key: const Key('gender_line'),
                  opacity: widget.chosen == null ? 1 : 0,
                  duration: leaves,
                  child: ColoredBox(color: NamaaColors.of(context).border),
                ),
              ),
            for (final gender in Gender.values)
              Positioned.fromRect(
                rect: plan.area(gender),
                child: _Half(
                  key: Key('gender_${gender.name}'),
                  node: _words[gender]!,
                  label: genderLabel(gender, strings),
                  order: 3.0 + gender.index,
                  chosen: widget.chosen == gender,
                  choosing: widget.choosing,
                  onPressed: () => widget.onChoose(gender),
                  onHover: (over) =>
                      _hot(hover: over ? gender : null, focused: _focused),
                  onFocus: (focused) {
                    // The one that loses it may say so after the other.
                    if (!focused && _focused != gender) return;
                    _hot(hover: _hover, focused: focused ? gender : null);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A button with nothing to see but the ring of the keyboard.
class _Half extends StatefulWidget {
  const _Half({
    super.key,
    required this.node,
    required this.label,
    required this.order,
    required this.chosen,
    required this.choosing,
    required this.onPressed,
    required this.onHover,
    required this.onFocus,
  });

  final FocusNode node;
  final String label;
  final double order;
  final bool chosen;

  /// A word takes the screen, and the ring goes.
  final bool choosing;
  final VoidCallback onPressed;
  final ValueChanged<bool> onHover, onFocus;

  @override
  State<_Half> createState() => _HalfState();
}

class _HalfState extends State<_Half> {
  bool _ring = false;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    selected: widget.chosen,
    label: widget.label,
    sortKey: OrdinalSortKey(widget.order),
    onTap: widget.onPressed,
    child: FocusableActionDetector(
      focusNode: widget.node,
      mouseCursor: SystemMouseCursors.click,
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) => widget.onPressed(),
        ),
      },
      onShowFocusHighlight: (shown) {
        setState(() => _ring = shown);
        widget.onFocus(shown);
      },
      child: MouseRegion(
        onEnter: (_) => widget.onHover(true),
        onExit: (_) => widget.onHover(false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: widget.onPressed,
          child: CustomPaint(
            key: const Key('focus_ring'),
            foregroundPainter: _ring && !widget.choosing
                ? _RingPainter(NamaaColors.of(context).line)
                : null,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    ),
  );
}

/// 2 wide, 14 inside the half.
class _RingPainter extends CustomPainter {
  _RingPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
    RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(13),
      const Radius.circular(32),
    ),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = NamaaLine.focus
      ..color = color,
  );

  @override
  bool shouldRepaint(_RingPainter old) => color != old.color;
}
