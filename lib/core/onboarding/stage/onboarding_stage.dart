import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/widgets/namaa_link.dart';
import 'package:namaa/app/widgets/namaa_window.dart';
import 'package:namaa/core/onboarding/ending/ending_plan.dart';
import 'package:namaa/core/onboarding/ending/greeting.dart';
import 'package:namaa/core/onboarding/birth/birth_plan.dart';
import 'package:namaa/core/onboarding/birth/birth_step.dart';
import 'package:namaa/core/onboarding/birth/date_inputs.dart';
import 'package:namaa/core/onboarding/gender/gender_marks.dart';
import 'package:namaa/core/onboarding/gender/gender_plan.dart';
import 'package:namaa/core/onboarding/gender/gender_step.dart';
import 'package:namaa/core/onboarding/gender/gender_words.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/core/onboarding/logic/onboarding_state.dart';
import 'package:namaa/core/onboarding/names/name_inputs.dart';
import 'package:namaa/core/onboarding/names/name_marks.dart';
import 'package:namaa/core/onboarding/names/names_step.dart';
import 'package:namaa/core/onboarding/stage/name_words.dart';
import 'package:namaa/core/onboarding/stage/onboarding_plan.dart';
import 'package:namaa/core/onboarding/stage/onboarding_type.dart';
import 'package:namaa/core/onboarding/stage/step_pieces.dart';
import 'package:namaa/core/onboarding/stretch_word.dart';
import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// The one stage of all the steps: the places and the words. It is given the
/// state, and tells what a person did.
class OnboardingStage extends StatefulWidget {
  const OnboardingStage({
    super.key,
    required this.state,
    required this.words,
    required this.genderWords,
    required this.names,
    required this.dates,
    required this.onChoose,
    required this.onBack,
    required this.onSignOut,
    this.ending = false,
  });

  final OnboardingState state;

  /// The first and the family word, and those of a man and of a woman, which
  /// the page owns.
  final Map<NameField, StretchController> words;
  final Map<Gender, StretchController> genderWords;

  /// The fields of the names and the boxes of the birth date.
  final NameInputs names;
  final DateInputs dates;
  final ValueChanged<Gender> onChoose;
  final VoidCallback onBack, onSignOut;

  /// The answers are saved: the name fills the screen.
  final bool ending;

  @override
  State<OnboardingStage> createState() => _OnboardingStageState();
}

class _OnboardingStageState extends State<OnboardingStage> {
  /// A keyboard is this high at least.
  static const double _keyboardLeast = 140;

  /// The question of the choice comes once the first name is on its way up.
  static const _genderQuestion = Duration(milliseconds: 340);

  late final _words = NameWords(widget.words, changed: _redraw);
  late final _genders = GenderWords(widget.genderWords, changed: _redraw);
  final _scroll = ScrollController();

  /// Grows each time the step is come into.
  int _namesTurn = 0, _genderTurn = 0, _birthTurn = 0;
  Duration _genderDelay = _genderQuestion;

  /// The word under the pointer or the keyboard.
  Gender? _hot;

  /// The window, the keyboard and the language of the last build.
  Object? _around;
  OnboardingStep? _placed;
  bool _began = false;

  OnboardingDraft get _draft => widget.state.draft!;
  bool get _onNames => _draft.step == OnboardingStep.names;
  bool get _onGender => _draft.step == OnboardingStep.gender;
  bool get _onDate => _draft.step == OnboardingStep.birthDate;

  /// The date is built from the first time it is come into, and stays to fade.
  bool _dateSeen = false;

  /// How high the step is, as the last build placed it.
  double _height = 0;

  void _redraw() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    for (final word in [...widget.words.values, ...widget.genderWords.values]) {
      word.still = still;
    }
    _words.begin(still: still);
    // A page that opens on the choice comes into it as from the names.
    if (!_began && _onGender) _genders.enter(back: false, still: still);
    _began = true;
  }

  @override
  void didUpdateWidget(OnboardingStage old) {
    super.didUpdateWidget(old);
    final before = old.state.draft!.step, now = _draft.step;
    if (before == now) return;
    switch (now) {
      case OnboardingStep.names:
        _namesTurn++;
      case OnboardingStep.gender:
        final back = before == OnboardingStep.birthDate;
        _genderTurn++;
        _genderDelay = back ? Duration.zero : _genderQuestion;
        _hot = null;
        _genders.enter(
          back: back,
          still: MediaQuery.disableAnimationsOf(context),
        );
      case OnboardingStep.birthDate:
        _birthTurn++;
    }
  }

  @override
  void dispose() {
    _words.dispose();
    _genders.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// The word of a name, or its faint one while the line is empty.
  String _shown(NameField field, NamaaStrings strings) {
    final name = field.of(_draft);
    if (name.isNotEmpty) return name;
    return field == NameField.first
        ? strings.onboardingFirstNameGhost
        : strings.onboardingFamilyNameGhost;
  }

  /// The places for the window as it is, with the small words as high as the
  /// text size of the user makes them.
  OnboardingPlan _plan(Size size, MediaQueryData media, double keyboard) {
    final mobile = NamaaDevice.isMobile(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final large = MediaQuery.textScalerOf(context).scale(16) > 20;
    final words = (
      NameWords.measure(_words.first),
      NameWords.measure(_words.family),
    );
    final macButtons = NamaaWindow.macButtonsAtStart(context);
    OnboardingPlan plan(StepHeights? heights) => mobile
        ? OnboardingPlan.mobile(
            size: size,
            safe: media.viewPadding,
            keyboard: keyboard,
            rtl: rtl,
            large: large,
            words: words,
            heights: heights,
          )
        : OnboardingPlan.desktop(
            size: size,
            rtl: rtl,
            large: large,
            words: words,
            macButtons: macButtons,
            heights: heights,
          );
    final first = plan(null);
    if (!large) return first;
    return plan(NamesStep.heights(context, first, widget.state));
  }

  GenderPlan _genderPlan(OnboardingPlan page) => GenderPlan(
    page,
    words: (
      NameWords.measure(_genders.of(Gender.male)),
      NameWords.measure(_genders.of(Gender.female)),
    ),
    questionHeight: textHeight(
      context,
      NamaaStrings.of(context).onboardingGenderTitle,
      OnboardingText.nextQuestion,
      page.width - page.side * 2,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final mobile = NamaaDevice.isMobile(context);
    final colors = NamaaColors.of(context);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      // The page draws it, and brings it over the page before.
      backgroundColor: colors.bg.withValues(alpha: 0),
      body: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final keyboard =
              !widget.ending &&
                  (_onNames || _onDate) &&
                  mobile &&
                  media.viewInsets.bottom > _keyboardLeast
              ? media.viewInsets.bottom
              : 0.0;
          final strings = NamaaStrings.of(context);
          for (final field in NameField.values) {
            _words.of(field).setText(_shown(field, strings));
          }
          for (final gender in Gender.values) {
            _genders.of(gender).setText(genderLabel(gender, strings));
          }
          final plan = _plan(size, media, keyboard);
          final genders = _genderPlan(plan);
          final around = (
            size,
            media.textScaler,
            strings.localeName.split('_').first,
          );
          // A new window or language puts the words in place at once, as does
          // the keyboard, which the small name does not care about.
          final full = (around, _onNames ? keyboard : null);
          final now =
              _around != null && _placed == _draft.step && _around != full;
          _around = full;
          _placed = _draft.step;
          final first = _words.first;
          final ending = widget.ending
              ? EndingPlan(
                  size: size,
                  mobile: mobile,
                  rtl: plan.rtl,
                  word: NameWords.measure(first),
                  grow: first.shape.grow,
                )
              : null;
          if (ending != null) {
            _words.placeGreat(ending.name, now: now);
            if (_scroll.hasClients && _scroll.offset > 0) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (_scroll.hasClients) _scroll.jumpTo(0);
              });
            }
          } else if (_onNames) {
            _words.place(plan, now: now);
          } else {
            _words.placeSmall(plan, now: now);
          }
          if (_onGender) {
            final chosen = _draft.gender;
            if (widget.state.choosing) _genders.flood(chosen!);
            _genders.place(genders, hot: _hot, chosen: chosen, now: now);
          }
          final birth = birthPlanOf(context, plan, widget.state);
          _height = ending != null
              ? plan.visible
              : _onNames
              ? plan.height
              : _onDate
              ? birth.height
              : plan.visible;
          return _page(context, plan, genders, birth, ending);
        },
      ),
    );
  }

  Widget _page(
    BuildContext context,
    OnboardingPlan plan,
    GenderPlan genders,
    BirthPlan birth,
    EndingPlan? ending,
  ) {
    final mobile = plan.mobile;
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: plan.visible,
          child: SingleChildScrollView(
            controller: _scroll,
            child: NamaaLinkReach(
              child: SizedBox(
                width: plan.width,
                height: _height,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: NamesStep(
                        plan: plan,
                        state: widget.state,
                        shown: _onNames,
                        turn: _namesTurn,
                        names: widget.names,
                        onSignOut: widget.onSignOut,
                      ),
                    ),
                    Positioned.fill(
                      child: GenderStep(
                        plan: genders,
                        shown: _onGender,
                        turn: _genderTurn,
                        questionDelay: _genderDelay,
                        chosen: _draft.gender,
                        choosing: widget.state.choosing,
                        onChoose: widget.onChoose,
                        onHot: (gender) => setState(() => _hot = gender),
                      ),
                    ),
                    if (_dateSeen |= _onDate)
                      Positioned.fill(
                        key: const ValueKey('birth'),
                        child: BirthStep(
                          plan: birth,
                          state: widget.state,
                          shown: _onDate && ending == null,
                          turn: _birthTurn,
                          dates: widget.dates,
                        ),
                      ),
                    Positioned.fill(child: _later(plan)),
                    Positioned.fill(
                      child: NameMarks(
                        state: widget.state,
                        words: _words,
                        inputs: widget.names.inputs,
                        mobile: mobile,
                        // The keyboard of the date takes its place.
                        away: _onDate && plan.keyboard,
                      ),
                    ),
                    if (ending != null)
                      Positioned(
                        key: const ValueKey('ending'),
                        left: ending.greeting.left,
                        width: ending.greeting.width,
                        bottom: _height - ending.greeting.bottom,
                        child: Greeting(name: _draft.firstName, mobile: mobile),
                      ),
                    Positioned.fill(
                      child: GenderMarks(
                        words: _genders,
                        shown: _onGender,
                        chosen: _draft.gender,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// The back button and the first name, which every step after the names has.
  Widget _later(OnboardingPlan plan) => StepLayer(
    shown: !_onNames && !widget.ending,
    fadesIn: true,
    child: Stack(
      children: [
        Positioned.fromRect(
          rect: plan.back,
          child: Semantics(
            sortKey: const OrdinalSortKey(0),
            child: StepBackButton(
              key: const Key('back_button'),
              size: plan.back.height,
              onPressed: widget.onBack,
            ),
          ),
        ),
        // The name is drawn, so it is said here.
        if (!_onDate || !plan.keyboard)
          Positioned.fromRect(
            rect: plan.namePlace,
            child: IgnorePointer(
              child: Semantics(
                sortKey: const OrdinalSortKey(1),
                label: _draft.firstName,
                child: const SizedBox.expand(),
              ),
            ),
          ),
      ],
    ),
  );
}
