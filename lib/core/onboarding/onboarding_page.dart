import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/namaa_voice.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_upright.dart';
import 'package:namaa/core/onboarding/birth/date_inputs.dart';
import 'package:namaa/core/onboarding/ending/greeting.dart';
import 'package:namaa/core/onboarding/logic/onboarding_cubit.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft_store.dart';
import 'package:namaa/core/onboarding/names/name_inputs.dart';
import 'package:namaa/core/onboarding/opening/opening_view.dart';
import 'package:namaa/core/onboarding/stage/onboarding_chrome.dart';
import 'package:namaa/core/onboarding/stage/onboarding_stage.dart';
import 'package:namaa/core/onboarding/stage/reading_time.dart';
import 'package:namaa/core/onboarding/stretch_word.dart';
import 'package:namaa/core/sign_in/sign_out.dart';
import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/foundation/first_of.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// The steps that ask who the user is, for [account]. Google's whole name of
/// the user is [googleName].
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({
    super.key,
    required this.account,
    this.googleName,
    this.onDone,
    this.clock = DateTime.now,
    this.over = false,
  });

  final OpenAccount account;
  final String? googleName;

  /// The account has its answers and the steps are over: what comes after them
  /// takes over. Called once.
  final VoidCallback? onDone;

  /// What day it is, which the birth date is checked against.
  final DateTime Function() clock;

  /// The page comes over one with the same background, which fades out under it.
  final bool over;

  /// How the page before goes under this one: how long, and on what curve.
  static const leaving = Duration(milliseconds: 260);
  static const leavingCurve = Cubic(0.4, 0, 1, 1);

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

/// The opening, over a page that has nothing kept for its account.
enum _Opening { none, playing, leaving }

class _OnboardingPageState extends State<OnboardingPage>
    with TickerProviderStateMixin {
  /// How long the ending stays, and with reduce motion.
  static const _greets = Duration(milliseconds: 2500);
  static const _greetsStill = Duration(milliseconds: 1500);

  late final OnboardingCubit _cubit;
  late final OnboardingDraftStore _store;
  late final AccountCubit _accounts;
  late final StreamSubscription<AccountState> _who;
  bool _done = false;
  _Opening _opening = _Opening.none;
  bool _ending = false;
  Timer? _greeting;
  late final Map<NameField, StretchController> _words = {
    for (final field in NameField.values) field: StretchController(vsync: this),
  };
  late final Map<Gender, StretchController> _genderWords = {
    for (final gender in Gender.values) gender: StretchController(vsync: this),
  };
  late final NameInputs _names;
  late final DateInputs _dates;
  bool _read = false;
  OnboardingStep? _step;
  SaveState _save = SaveState.idle;

  @override
  void initState() {
    super.initState();
    final account = widget.account..entered();
    final store = _store = OnboardingDraftStore(account);
    _accounts = context.read<AccountCubit>();
    _cubit = OnboardingCubit(
      load: () async {
        final kept = await store.read();
        if (kept == null) _opening = _Opening.playing;
        final draft = firstDraft(
          kept: kept,
          saved: await firstOf(account.settings.about),
          googleName: widget.googleName,
        );
        // What was chosen speaks from the first words that show.
        final gender = draft.gender;
        if (mounted && !_done && gender != null) {
          context.read<NamaaVoice>().choose(gender);
        }
        return draft;
      },
      keep: store.write,
      finish: store.finish,
      clock: () => widget.clock(),
      report: _accounts.report,
    );
    _names = NameInputs(_cubit, context);
    _dates = DateInputs(_cubit, context);
    HardwareKeyboard.instance.addHandler(_key);
    _who = _accounts.stream.listen((_) => _endIfDone());
    // An account that is open already needs no steps.
    WidgetsBinding.instance.addPostFrameCallback((_) => _endIfDone());
  }

  /// Ends the page, once, when the app is open to the account: after the ending
  /// of a saving here, and at once when the answers came from elsewhere.
  void _endIfDone() {
    if (_done || !mounted) return;
    final who = _accounts.state;
    if (who is! SignedIn || !identical(who.account, widget.account)) return;
    if (!_cubit.state.handedOver) {
      // A saving on its way counts as the one that brought them.
      if (_cubit.state.locked) return;
      _stopFocusing();
      _cubit.forget(_store.drop);
      _end();
    } else if (!_ending) {
      _greet();
    }
  }

  void _end() {
    _done = true;
    widget.onDone?.call();
  }

  /// The ending, after a saving here, and then the app.
  void _greet() {
    setState(() => _ending = true);
    _stopFocusing();
    FocusManager.instance.primaryFocus?.unfocus();
    NamaaHaptics.success(context);
    var stays = MediaQuery.disableAnimationsOf(context)
        ? _greetsStill
        : _greets;
    // A screen reader is let read it first.
    if (MediaQuery.accessibleNavigationOf(context)) {
      final read =
          Greeting.comes +
          readingTime(
            '${NamaaStrings.of(context).onboardingGreeting} '
            '${_cubit.state.draft!.firstName}',
          );
      if (read > stays) stays = read;
    }
    _greeting = Timer(stays, _end);
  }

  /// The names come, and what closing the app leaves behind is kept.
  void _openingLeaves() {
    setState(() => _opening = _Opening.leaving);
    _cubit.keep();
    _names.focusSoon();
  }

  void _stopFocusing() {
    _names.stop();
    _dates.stop();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_key);
    unawaited(_who.cancel());
    _greeting?.cancel();
    // The account closes its file only after the last change is in it.
    unawaited(_cubit.close().whenComplete(widget.account.left));
    _names.dispose();
    _dates.dispose();
    for (final word in [..._words.values, ..._genderWords.values]) {
      word.dispose();
    }
    super.dispose();
  }

  void _changed(OnboardingState state) {
    final draft = state.draft;
    if (draft == null) return;
    final arrived = !_read;
    _read = true;
    if (arrived) _names.mirror(draft);
    if (draft.step != _step) {
      _step = draft.step;
      if (draft.step == OnboardingStep.birthDate) {
        _dates.mirror();
        _dates.focusSoon();
      } else if (arrived && _opening != _Opening.playing) {
        _names.focusSoon();
      }
    }
    if (state.save != _save) {
      _save = state.save;
      // Nothing is lost, and Enter tries again.
      if (_save == SaveState.failed) {
        _dates.button.requestFocus();
        // The answers may have arrived while it was on its way.
        _endIfDone();
      }
    }
    if (state.handedOver) _endIfDone();
  }

  void _choose(Gender gender) {
    final state = _cubit.state;
    if (_done || state.choosing) return;
    if (state.draft?.step != OnboardingStep.gender) return;
    NamaaHaptics.tick(context);
    // The words change while the chosen one covers the screen.
    context.read<NamaaVoice>().choose(gender);
    _cubit.choose(gender, still: MediaQuery.disableAnimationsOf(context));
  }

  void _back() {
    _cubit.back();
    if (_cubit.state.draft?.step == OnboardingStep.names) {
      _names.focusSoon(back: true);
    }
  }

  /// Esc goes back, wherever the focus is.
  bool _key(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape ||
        NamaaDevice.isMobile(context) ||
        // The question of signing out closes first.
        !(ModalRoute.isCurrentOf(context) ?? true) ||
        _ending ||
        _cubit.state.draft?.step == OnboardingStep.names) {
      return false;
    }
    _back();
    return true;
  }

  void _signOut() {
    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(askToSignOut(context, widget.account));
  }

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context)?.animation;
    final comes = widget.over && route != null
        ? route.drive(CurveTween(curve: OnboardingPage.leavingCurve))
        : kAlwaysCompleteAnimation;
    return NamaaUpright(
      child: BlocConsumer<OnboardingCubit, OnboardingState>(
        bloc: _cubit,
        listener: (context, state) => _changed(state),
        builder: (context, state) {
          final draft = state.draft;
          final playing = _opening == _Opening.playing;
          // The first frame has the names already.
          if (draft != null && !_read) _names.mirror(draft);
          return PopScope(
            // Nothing is behind the opening or the first step, so back leaves
            // the app. The ending is not left.
            canPop:
                !_ending &&
                (draft == null ||
                    playing ||
                    draft.step == OnboardingStep.names),
            onPopInvokedWithResult: (popped, _) {
              if (!popped && !_ending) _back();
            },
            child: Material(
              type: MaterialType.transparency,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FadeTransition(
                    opacity: comes,
                    child: ColoredBox(color: NamaaColors.of(context).bg),
                  ),
                  if (draft != null && !playing)
                    OnboardingStage(
                      state: state,
                      words: _words,
                      genderWords: _genderWords,
                      names: _names,
                      dates: _dates,
                      onChoose: _choose,
                      onBack: _back,
                      onSignOut: _signOut,
                      ending: _ending,
                    )
                  else
                    const SizedBox.shrink(),
                  if (draft != null && _opening != _Opening.none)
                    OpeningView(
                      onLeaving: _openingLeaves,
                      onGone: () => setState(() => _opening = _Opening.none),
                    )
                  else
                    const SizedBox.shrink(),
                  const OnboardingChrome(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
