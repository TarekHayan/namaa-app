import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_plant.dart';
import 'package:namaa/core/sign_in/browser_form.dart';
import 'package:namaa/core/sign_in/code_form.dart';
import 'package:namaa/core/sign_in/create_account_form.dart';
import 'package:namaa/core/sign_in/forgot_form.dart';
import 'package:namaa/core/sign_in/getting_ready.dart';
import 'package:namaa/core/sign_in/logic/sign_in_cubit.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/core/sign_in/new_password_form.dart';
import 'package:namaa/core/sign_in/pieces/email_flight.dart';
import 'package:namaa/core/sign_in/pieces/other_ways.dart';
import 'package:namaa/core/sign_in/pieces/take_focus.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/core/sign_in/sign_in_form.dart';
import 'package:namaa/core/sign_in/sign_out.dart';
import 'package:namaa/core/sign_in/stage/account_stage.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/browser_return.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// The screens of getting in. They are one page, since the plant, the language
/// and what was written go on between them.
class SignInPage extends StatelessWidget {
  const SignInPage({
    super.key,
    required this.onIn,
    this.plant,
    this.apple = appleShown,
    this.terms = termsShown,
  });

  /// The account is open, and the page has ended. The app opens from the
  /// middle of the plant, given in the window.
  final ValueChanged<Offset?> onIn;

  /// The plant of Welcome, when the page opens from there.
  final NamaaPlantOnItsWay? plant;
  final bool apple;
  final bool terms;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) {
      final account = context.read<AccountCubit>();
      final settings = context.read<DeviceSettingsCubit>().state;
      final safety = account.state is SignedOut && settings.endedByServer;
      return SignInCubit(
        account,
        ready: account.state is GettingReady,
        // The plant of Welcome means a new person, so it begins with creating.
        signIn: safety || plant == null && settings.signedInBefore,
        safety: safety,
      );
    },
    child: _SignIn(this),
  );
}

class _SignIn extends StatefulWidget {
  const _SignIn(this.page);

  final SignInPage page;

  @override
  State<_SignIn> createState() => _SignInState();
}

/// What is written in one form. Each has its own, since both are on the stage
/// while one of them leaves.
class _Fields {
  _Fields(String email) : email = TextEditingController(text: email);

  final TextEditingController email;
  final password = TextEditingController();
  final emailFocus = FocusNode();
  final passwordFocus = FocusNode();

  void dispose() {
    email.dispose();
    password.dispose();
    emailFocus.dispose();
    passwordFocus.dispose();
  }
}

class _SignInState extends State<_SignIn> {
  /// The computer gives the first empty field the focus after this long.
  static const _fromWelcome = Duration(milliseconds: 2280);
  static const _soon = Duration(milliseconds: 420);

  /// The new password takes the focus this long after it arrives, with the
  /// drop on its way and without.
  static const _afterDrop = Duration(milliseconds: 1000);
  static const _noDrop = Duration(milliseconds: 500);

  /// After a wrong password, until all of it is selected.
  static const _again = Duration(milliseconds: 200);

  /// A check that takes longer than this says that it is running.
  static const _patience = Duration(milliseconds: 260);

  late final SignInCubit _cubit = context.read<SignInCubit>();
  late final _create = _Fields(_cubit.state.email);
  late final _signIn = _Fields(_cubit.state.email);
  late final _forgot = _Fields(_cubit.state.email);
  late final _newPassword = _Fields(_cubit.state.email);
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  final _pot = PottedPlantController();

  /// The email in the line of the code screen.
  final _emailThere = GlobalKey();
  final _stack = GlobalKey();

  Timer? _focusing;
  Timer? _telling;
  Timer? _leaving;
  Timer? _selecting;

  /// The screen that shows, to tell where a new one was come from.
  late SignInScreen _shown = _cubit.state.screen;
  bool _began = false;

  /// The check has taken long enough to be told.
  bool _slow = false;

  bool _in = false;

  /// The question before signing out is open, and the app waits for it.
  bool _asking = false;
  bool _held = false;

  /// The wait for the data of the account, while its screen shows.
  ReadyWait? _wait;

  /// The email came to the code screen by flying, and is still on its way.
  bool _flew = false;
  EmailPlace? _flightFrom;
  Rect? _flightTo;

  @override
  void initState() {
    super.initState();
    if (_cubit.state.screen == SignInScreen.ready) {
      _wait = _newWait(
        ReadyWay.start,
        // Read here, since the media is not to be asked yet.
        still: WidgetsBinding
            .instance
            .platformDispatcher
            .accessibilityFeatures
            .disableAnimations,
      );
    }
    HardwareKeyboard.instance.addHandler(_key);
    for (final screen in const [
      SignInScreen.create,
      SignInScreen.signIn,
      SignInScreen.forgot,
      SignInScreen.newPassword,
    ]) {
      final fields = _of(screen);
      fields.emailFocus.addListener(() {
        if (fields.emailFocus.hasFocus || _cubit.state.screen != screen) return;
        _cubit.leaveEmail();
      });
      fields.passwordFocus.addListener(() {
        if (fields.passwordFocus.hasFocus || _cubit.state.screen != screen) {
          return;
        }
        _cubit.leavePassword();
      });
    }
    // It may have been open before the page.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _accountChanged(context.read<AccountCubit>().state);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_began) return;
    _began = true;
    // A phone would open its keyboard over the page.
    if (NamaaDevice.isMobile(context)) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _focusFirst());
    } else {
      _focusing = Timer(
        widget.page.plant == null ? _soon : _fromWelcome,
        _focusFirst,
      );
    }
  }

  _Fields _of(SignInScreen screen) => switch (screen) {
    SignInScreen.signIn => _signIn,
    SignInScreen.forgot => _forgot,
    SignInScreen.newPassword => _newPassword,
    SignInScreen.create ||
    SignInScreen.code ||
    SignInScreen.browser ||
    SignInScreen.ready => _create,
  };

  List<_Fields> get _forms => [_create, _signIn, _forgot, _newPassword];

  void _focusFirst() {
    final screen = _cubit.state.screen;
    if (!mounted ||
        screen == SignInScreen.code ||
        screen == SignInScreen.browser ||
        screen == SignInScreen.ready) {
      return;
    }
    final fields = _of(screen);
    if (fields.emailFocus.hasFocus || fields.passwordFocus.hasFocus) return;
    if (screen == SignInScreen.newPassword) {
      _goBackTo(fields.passwordFocus, fields.password);
    } else if (screen == SignInScreen.forgot ||
        !SignInState.isEmail(fields.email.text)) {
      _goBackTo(fields.emailFocus, fields.email);
    } else if (fields.password.text.isEmpty) {
      _goBackTo(fields.passwordFocus, fields.password);
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_key);
    _focusing?.cancel();
    _telling?.cancel();
    _leaving?.cancel();
    _selecting?.cancel();
    _wait?.dispose();
    for (final fields in _forms) {
      fields.dispose();
    }
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  /// Esc goes back, wherever the focus is.
  bool _key(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape ||
        NamaaDevice.isMobile(context)) {
      return false;
    }
    switch (_cubit.state.screen) {
      case SignInScreen.create || SignInScreen.signIn || SignInScreen.ready:
        return false;
      case SignInScreen.code ||
          SignInScreen.forgot ||
          SignInScreen.newPassword ||
          SignInScreen.browser:
        _cubit.goBack();
        return true;
    }
  }

  /// The main button of the screen that shows.
  void _send() {
    if (_cubit.state.held) return;
    _selecting?.cancel();
    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(switch (_cubit.state.screen) {
      SignInScreen.signIn => _cubit.signIn(),
      SignInScreen.forgot => _cubit.sendRecovery(),
      SignInScreen.newPassword => _cubit.choosePassword(),
      _ => _cubit.create(),
    });
  }

  /// The button of Google. Here is where each device gets its way to Google.
  void _google() {
    switch (Theme.of(context).platform) {
      case TargetPlatform.iOS || TargetPlatform.android:
        unawaited(_cubit.googleInWindow());
      case TargetPlatform.fuchsia ||
          TargetPlatform.linux ||
          TargetPlatform.macOS ||
          TargetPlatform.windows:
        _googleInBrowser();
    }
  }

  void _googleInBrowser() {
    final strings = NamaaStrings.of(context);
    ReturnColors of(NamaaColors colors) =>
        (background: colors.bg, title: colors.text, text: colors.text2);
    unawaited(
      _cubit.googleInBrowser(
        ReturnPage(
          title: strings.googleDoneTitle,
          text: strings.googleDoneText,
          language: strings.localeName,
          rightToLeft: Directionality.of(context) == TextDirection.rtl,
          light: of(NamaaColors.light),
          dark: of(NamaaColors.dark),
        ),
      ),
    );
  }

  void _emailDone(String _) {
    if (_cubit.state.held) return;
    final screen = _cubit.state.screen;
    final fields = _of(screen);
    if (screen != SignInScreen.forgot && fields.password.text.isEmpty) {
      fields.passwordFocus.requestFocus();
    } else {
      _send();
    }
  }

  /// To the end of what was written. A computer selects all of it with the
  /// focus, and the next letter would clear it.
  void _goBackTo(FocusNode focus, TextEditingController text) {
    final screen = _cubit.state.screen;
    takeFocus(
      focus,
      wanted: () => mounted && _cubit.state.screen == screen,
      then: () => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        text.selection = TextSelection.collapsed(offset: text.text.length);
      }),
    );
  }

  /// All of the wrong password, so that the next letter takes its place.
  void _selectPassword() {
    if (!mounted || _cubit.state.news != SignInNews.wrong) return;
    final fields = _signIn;
    fields.passwordFocus.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      fields.password.selection = TextSelection(
        baseOffset: 0,
        extentOffset: fields.password.text.length,
      );
    });
  }

  void _refused(BuildContext context, SignInState state) {
    NamaaHaptics.error(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final fields = _of(state.screen);
    switch (state.focus) {
      case SignInField.email:
        _pot.push(1.3, rtl ? 1 : -1);
        _goBackTo(fields.emailFocus, fields.email);
      case SignInField.password:
        _pot.push(1.3, rtl ? 1 : -1);
        _goBackTo(fields.passwordFocus, fields.password);
      case null:
        _pot.push(1.2, 1);
        if (state.news == SignInNews.wrong) {
          _selecting?.cancel();
          _selecting = Timer(
            MediaQuery.disableAnimationsOf(context) ? Duration.zero : _again,
            _selectPassword,
          );
        }
    }
  }

  void _moved(BuildContext context, SignInState state) {
    _focusing?.cancel();
    _selecting?.cancel();
    final before = _shown;
    _shown = state.screen;
    if (state.screen == SignInScreen.ready) {
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() => _flightFrom = null);
      return;
    }
    if (state.screen == SignInScreen.code) {
      // A forgotten password has nothing for the password manager yet.
      if (state.flow != CodeFlow.forgot) TextInput.finishAutofillContext();
      NamaaHaptics.light(context);
      _code.clear();
      // Read while the field is still there.
      final from = MediaQuery.disableAnimationsOf(context)
          ? null
          : emailInField(context, _of(before).emailFocus, _stack);
      setState(() {
        _flew = from != null;
        _flightFrom = from;
        _flightTo = null;
      });
      if (from != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _land());
      }
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final fields = _of(state.screen);
    if (state.screen == SignInScreen.browser) {
      setState(() => _flightFrom = null);
      return;
    }
    // The form is as it was left.
    if (before == SignInScreen.browser) {
      if (MediaQuery.disableAnimationsOf(context)) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _focusFirst());
      } else {
        _focusing = Timer(_soon, _focusFirst);
      }
      return;
    }
    if (state.screen == SignInScreen.newPassword) {
      setState(() => _flightFrom = null);
      fields.password.clear();
      // Also on the phone.
      _focusing = Timer(
        MediaQuery.disableAnimationsOf(context) ? _noDrop : _afterDrop,
        _focusFirst,
      );
      return;
    }
    if (before == SignInScreen.code) {
      setState(() => _flightFrom = null);
      _focusing = Timer(
        _soon,
        () => _goBackTo(fields.emailFocus, fields.email),
      );
      return;
    }
    if (before == SignInScreen.ready) _forget();
    // Only the form that arrives changes: the one that leaves is still seen.
    fields.email.text = state.email;
    fields.password.clear();
    // A phone opens its keyboard only when the email came along.
    if (NamaaDevice.isMobile(context) && state.email.isEmpty) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _focusFirst());
    } else {
      _focusing = Timer(_soon, _focusFirst);
    }
  }

  /// Nothing of the account that left stays written.
  void _forget() {
    for (final fields in _forms) {
      fields.email.clear();
      fields.password.clear();
    }
    _code.clear();
  }

  /// To signing in, from waiting for the account or from having just got in.
  void _signedOut() {
    _leaving?.cancel();
    _wait?.dispose();
    _wait = null;
    _forget();
    _cubit.signedOut(
      byServer: context.read<DeviceSettingsCubit>().state.endedByServer,
    );
  }

  /// The place of the email is known once the code screen is laid out.
  void _land() {
    if (!mounted || _flightFrom == null) return;
    final to = placeIn(_emailThere, _stack);
    setState(() => to == null ? _flightFrom = null : _flightTo = to);
  }

  void _messageChanged(BuildContext context, SignInState state) {
    _telling?.cancel();
    if (_slow) setState(() => _slow = false);
    switch (state.message) {
      case CodeMessage.checking:
        _telling = Timer(_patience, () => setState(() => _slow = true));
      case CodeMessage.resent:
        _telling = Timer(NamaaTiming.toast, _cubit.resentSeen);
      case CodeMessage.none || CodeMessage.wrong || CodeMessage.expired:
    }
  }

  void _typed(String digits, {required bool grew}) {
    if (grew) {
      NamaaHaptics.tick(context);
      _pot.nudge();
    }
    _cubit.codeTyped();
    unawaited(_cubit.check(digits));
  }

  void _accepted(BuildContext context, SignInState state) {
    NamaaHaptics.success(context);
    FocusManager.instance.primaryFocus?.unfocus();
    final still = MediaQuery.disableAnimationsOf(context);
    final arriving = context.read<AccountCubit>().state is GettingReady;
    if (state.screen == SignInScreen.code && state.flow == CodeFlow.forgot) {
      // The drop waters the plant of the next screen, when there is one.
      if (still) _cubit.askNewPassword();
      return;
    }
    final byGoogle = state.withGoogle || state.screen == SignInScreen.browser;
    if (byGoogle ||
        state.screen == SignInScreen.signIn ||
        state.screen == SignInScreen.newPassword) {
      // What was written is not how Google let the person in.
      TextInput.finishAutofillContext(shouldSave: !byGoogle);
      if (arriving) return _getReady(ReadyWay.signIn);
      _pot.bloom();
      if (!still) _leaving = Timer(_soon, _enter);
    }
    // The code waits for its drop instead.
    if (still) arriving ? _getReady(ReadyWay.code) : _enter();
  }

  /// The boxes became one drop, which flies into the pot.
  void _gathered(Offset middle) {
    if (!mounted) return;
    _pot.drop(middle);
    if (_cubit.state.flow == CodeFlow.forgot) {
      _cubit.askNewPassword();
    } else {
      _getReady(ReadyWay.code);
    }
  }

  ReadyWait _newWait(ReadyWay way, {required bool still}) {
    final account = context.read<AccountCubit>().state;
    final wait = ReadyWait(
      way,
      account: account is GettingReady ? account.account : null,
      still: still,
      onStopped: () => NamaaHaptics.error(context),
      onOpen: () {
        NamaaHaptics.success(context);
        _enter();
      },
    );
    // The plant follows it too.
    wait.addListener(() => setState(() {}));
    if (account is SignedIn) wait.arrived();
    return wait;
  }

  void _getReady(ReadyWay way) {
    // The account may have left again while its drop was on the way.
    if (context.read<AccountCubit>().state is SignedOut) return _signedOut();
    _focusing?.cancel();
    _wait?.dispose();
    _wait = _newWait(way, still: MediaQuery.disableAnimationsOf(context));
    _cubit.getReady();
  }

  void _accountChanged(AccountState account) {
    final state = _cubit.state;
    if (account is SignedOut &&
        (state.screen == SignInScreen.ready || state.accepted)) {
      return _signedOut();
    }
    if (state.screen == SignInScreen.ready) {
      if (account is SignedIn) _wait?.arrived();
      return;
    }
    // A code or a sign-in of this page goes on in its own time.
    final ours =
        state.codeHeld ||
        state.withGoogle ||
        state.screen == SignInScreen.browser ||
        state.busy &&
            (state.screen == SignInScreen.signIn ||
                state.screen == SignInScreen.newPassword);
    if (ours) return;
    // An account that opened by another way.
    if (account is SignedIn) _enter();
    if (account is GettingReady) _getReady(ReadyWay.signIn);
  }

  void _enter() {
    if (_asking) {
      _held = true;
      return;
    }
    if (_in) return;
    _in = true;
    widget.page.onIn(_pot.middle);
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<AccountCubit, AccountState>(
        listener: (context, account) => _accountChanged(account),
      ),
      // An account may have opened by another way while Google's window was
      // open.
      BlocListener<SignInCubit, SignInState>(
        listenWhen: (before, now) =>
            before.withGoogle &&
            !now.withGoogle &&
            now.screen != SignInScreen.ready,
        listener: (context, state) =>
            _accountChanged(context.read<AccountCubit>().state),
      ),
      BlocListener<SignInCubit, SignInState>(
        listenWhen: (before, now) => before.screen != now.screen,
        listener: _moved,
      ),
      BlocListener<SignInCubit, SignInState>(
        listenWhen: (before, now) => before.refusals != now.refusals,
        listener: _refused,
      ),
      BlocListener<SignInCubit, SignInState>(
        listenWhen: (before, now) => before.message != now.message,
        listener: _messageChanged,
      ),
      BlocListener<SignInCubit, SignInState>(
        listenWhen: (before, now) => !before.accepted && now.accepted,
        listener: _accepted,
      ),
      BlocListener<SignInCubit, SignInState>(
        listenWhen: (before, now) =>
            !before.passwordComplete && now.passwordComplete,
        listener: (context, state) {
          // Only a new password has rules.
          final screen = state.screen;
          if (screen != SignInScreen.create &&
              screen != SignInScreen.newPassword) {
            return;
          }
          NamaaHaptics.tick(context);
          // The thirsty plant stands again.
          if (screen == SignInScreen.newPassword) _pot.bloom();
        },
      ),
      // Writing woke the plant.
      BlocListener<SignInCubit, SignInState>(
        listenWhen: (before, now) =>
            before.asleep && !now.asleep && before.screen == now.screen,
        listener: (context, state) {
          _pot.push(0.6, 1);
          NamaaHaptics.tick(context);
        },
      ),
    ],
    child: BlocBuilder<SignInCubit, SignInState>(
      builder: (context, state) => PopScope(
        // Back on Android leaves the app from a first screen only, and not
        // while something is on its way.
        canPop:
            !state.held &&
            !state.codeHeld &&
            (state.screen == SignInScreen.ready ||
                state.screen == SignInScreen.create ||
                state.screen == SignInScreen.signIn && !state.fromCreate),
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _cubit.goBack();
        },
        // Nothing is pressed under Google's window, and nothing looks other.
        child: IgnorePointer(
          ignoring: state.withGoogle,
          child: AutofillGroup(
            child: Stack(
              key: _stack,
              children: [
                Positioned.fill(
                  child: AccountStage(
                    content: _content(context, state),
                    // Trouble makes the plant smaller.
                    growth: (_wait?.stopped ?? false) ? 0.6 : state.growth,
                    sleep: state.sleep,
                    thirst: state.thirst,
                    rings: state.screen == SignInScreen.create,
                    loading: _wait?.loading ?? false,
                    stopped: _wait?.stopped ?? false,
                    pot: _pot,
                    plant: widget.page.plant,
                  ),
                ),
                if (_flightFrom case final from?)
                  EmailFlight(
                    email: state.email.trim(),
                    from: from,
                    to: _flightTo,
                    onArrived: () => setState(() => _flightFrom = null),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> _askToSignOut() async {
    final OpenAccount account;
    switch (context.read<AccountCubit>().state) {
      case GettingReady(account: final open) || SignedIn(account: final open):
        account = open;
      case AccountOpening() || AccountFailed() || SignedOut():
        return;
    }
    _asking = true;
    final left = await askToSignOut(context, account, pot: _pot);
    _asking = false;
    final held = _held;
    _held = false;
    if (mounted && held && !left) _enter();
  }

  AccountContent _readyContent() {
    // Kept by the screen as it leaves, after the wait is gone.
    final wait = _wait!;
    return AccountContent.alone(
      id: SignInScreen.ready,
      alone: (context, plan) => ReadyWords(
        wait: wait,
        plan: plan,
        onSignOut: () => unawaited(_askToSignOut()),
      ),
    );
  }

  AccountContent _content(BuildContext context, SignInState state) =>
      switch (state.screen) {
        SignInScreen.create => CreateAccountForm(
          cubit: _cubit,
          email: _create.email,
          password: _create.password,
          emailFocus: _create.emailFocus,
          passwordFocus: _create.passwordFocus,
          pot: _pot,
          onCreate: _send,
          onEmailDone: _emailDone,
          onGoogle: _google,
          onSignIn: () => _cubit.moveTo(SignInScreen.signIn),
          apple: widget.page.apple,
          terms: widget.page.terms,
        ).content(context, state),
        SignInScreen.signIn => SignInForm(
          cubit: _cubit,
          email: _signIn.email,
          password: _signIn.password,
          emailFocus: _signIn.emailFocus,
          passwordFocus: _signIn.passwordFocus,
          pot: _pot,
          onSignIn: _send,
          onEmailDone: _emailDone,
          onGoogle: _google,
          onForgot: () => _cubit.moveTo(SignInScreen.forgot),
          onCreate: () => _cubit.moveTo(SignInScreen.create),
          apple: widget.page.apple,
        ).content(context, state),
        SignInScreen.browser => BrowserForm(
          onAgain: () => unawaited(_cubit.openBrowserAgain()),
          onCancel: _cubit.goBack,
        ).content(context),
        SignInScreen.code => CodeForm(
          code: _code,
          focus: _codeFocus,
          emailKey: _emailThere,
          slow: _slow,
          flew: _flew,
          flying: _flightFrom != null,
          onBack: _cubit.back,
          onResend: () => unawaited(_cubit.resend()),
          onTyped: _typed,
          onGathered: _gathered,
        ).content(context, state),
        SignInScreen.forgot => ForgotForm(
          cubit: _cubit,
          email: _forgot.email,
          emailFocus: _forgot.emailFocus,
          onSend: _send,
          onEmailDone: _emailDone,
          onSignIn: () => _cubit.moveTo(SignInScreen.signIn),
        ).content(context, state),
        SignInScreen.newPassword => NewPasswordForm(
          cubit: _cubit,
          password: _newPassword.password,
          passwordFocus: _newPassword.passwordFocus,
          pot: _pot,
          onSave: _send,
          onSignIn: () => _cubit.moveTo(SignInScreen.signIn),
        ).content(context, state),
        SignInScreen.ready => _readyContent(),
      };
}
