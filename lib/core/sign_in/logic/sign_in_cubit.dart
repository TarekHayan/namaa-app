import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' show StringCharacters;
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/browser_return.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/foundation/account/password_rule.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:namaa/foundation/connection_watch.dart';

/// Fills in the screens of the account and says what is wrong: never while
/// typing, only on leaving a field or pressing the button. It follows the
/// account, and says what comes next.
class SignInCubit extends Cubit<SignInState> {
  /// A person who is [newHere] came with the plant of Welcome.
  SignInCubit(this._account, {bool newHere = false})
    : super(_first(_account.state, newHere: newHere)) {
    _follows = _account.stream.listen(_follow);
  }

  final AccountCubit _account;
  late final StreamSubscription<AccountState> _follows;

  /// Until the word that another code was sent leaves.
  Timer? _sentTold;

  /// The question before signing out is open, and the app waits for it.
  bool _questioned = false;

  /// The person would have got in while it was open.
  bool _held = false;

  static SignInState _first(AccountState who, {required bool newHere}) {
    final byServer = who is SignedOut && who.byServer;
    final usedBefore = switch (who) {
      SignedOut(:final usedBefore) => usedBefore,
      AccountHere() => true,
      AccountOpening() || AccountFailed() => false,
    };
    // A new person begins with creating.
    final signIn = byServer || !newHere && usedBefore;
    final ready = who is GettingReady;
    return SignInState(
      screen: ready
          ? SignInScreen.ready
          : signIn
          ? SignInScreen.signIn
          : SignInScreen.create,
      asleep: signIn && !ready,
      safety: byServer,
      entered: _isIn(who),
    );
  }

  /// The account is open with its data: the app, or what is asked before it,
  /// comes next.
  static bool _isIn(AccountState who) => who is AccountWithData;

  /// The account that is open, also while its data is on its way.
  OpenAccount? get account => switch (_account.state) {
    AccountHere(:final account) => account,
    AccountOpening() || AccountFailed() || SignedOut() => null,
  };

  void _follow(AccountState account) {
    if (account is SignedOut) {
      _held = false;
      if (state.screen == SignInScreen.ready || state.accepted) {
        return _toSignIn();
      }
      // Whoever got in may get in again.
      if (state.entered) emit(state.copyWith(entered: false));
      return;
    }
    if (state.screen == SignInScreen.ready) {
      if (_isIn(account)) emit(state.copyWith(arrived: true));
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
    if (_isIn(account)) enter();
    if (account is GettingReady) _getReady(ReadyWay.signIn);
  }

  /// Something was taken. With the data still on its way there is nothing to
  /// wait for on this screen.
  void _taken(SignInState next) {
    emit(next);
    if (_account.state is GettingReady) _getReady(ReadyWay.signIn);
  }

  /// The motion of what was accepted is over. [still] without motion.
  void settled({required bool still}) {
    if (!state.accepted) return;
    if (state.screen != SignInScreen.code) return enter();
    if (state.flow == CodeFlow.forgot) return _askNewPassword();
    // Without a drop, an account that is open needs no waiting.
    if (still && _isIn(_account.state)) return enter();
    _getReady(ReadyWay.code);
  }

  /// Lets the person in, once. An open question holds it back.
  void enter() {
    if (isClosed) return;
    if (_questioned) {
      _held = true;
    } else if (!state.entered) {
      emit(state.copyWith(entered: true));
    }
  }

  /// The question before signing out is open.
  void questionOpened() => _questioned = true;

  /// It has closed. Who [left] the account does not get in.
  void questionClosed({required bool left}) {
    _questioned = false;
    final held = _held;
    _held = false;
    if (held && !left) enter();
  }

  /// Kept apart from the state, which gets printed.
  String _password = '';

  /// The connection is being asked about, before Google.
  bool _asking = false;

  /// Grows with each trip to the browser and back, so that an answer that
  /// comes late is not taken.
  int _trip = 0;

  void emailChanged(String text) {
    if (text == state.email) return;
    final stays =
        state.emailProblem == EmailProblem.malformed &&
        !SignInState.isEmail(text);
    emit(
      state.copyWith(
        email: text,
        asleep: _sleeps(text.characters.length + state.letters),
        emailProblem: stays ? EmailProblem.malformed : null,
        news: null,
      ),
    );
  }

  void passwordChanged(String text) {
    if (text == _password) return;
    _password = text;
    final met = PasswordRule.metBy(text);
    final stays =
        state.passwordProblem == PasswordProblem.incomplete &&
        met.length < PasswordRule.values.length;
    emit(
      state.copyWith(
        letters: text.characters.length,
        metRules: met,
        asleep: _sleeps(state.email.characters.length + text.characters.length),
        passwordProblem: stays ? PasswordProblem.incomplete : null,
        news: null,
      ),
    );
  }

  void leaveEmail() {
    if (state.held || state.email.isEmpty || state.emailProblem != null) return;
    if (!SignInState.isEmail(state.email)) {
      emit(state.copyWith(emailProblem: EmailProblem.malformed));
    }
  }

  void leavePassword() {
    // Only a new password has rules.
    if (state.screen != SignInScreen.create &&
        state.screen != SignInScreen.newPassword) {
      return;
    }
    final told = state.passwordProblem != null;
    if (state.held || told || _password.isEmpty) return;
    if (_isIncomplete(_password)) {
      emit(state.copyWith(passwordProblem: PasswordProblem.incomplete));
    }
  }

  /// Makes the account. What was written stays, whatever comes of it.
  Future<void> create() async {
    if (state.held) return;
    final email = SignInState.isEmail(state.email)
        ? null
        : EmailProblem.malformed;
    final password = _isIncomplete(_password)
        ? PasswordProblem.incomplete
        : null;
    if (email != null || password != null) {
      return _refuse(email: email, password: password);
    }
    emit(
      state.copyWith(
        busy: true,
        emailProblem: null,
        passwordProblem: null,
        news: null,
      ),
    );
    final problem = await _account.createAccount(
      email: state.email.trim(),
      password: _password,
    );
    if (isClosed) return;
    switch (problem) {
      case null:
        _toCode(CodeFlow.create);
      case SignInProblem.emailTaken:
        _refuse(email: EmailProblem.taken);
      case SignInProblem.emailInvalid:
        _refuse(email: EmailProblem.malformed);
      case SignInProblem.leakedPassword:
        _refuse(password: PasswordProblem.leaked);
      case SignInProblem.longPassword:
        _refuse(password: PasswordProblem.long);
      default:
        _refuse(news: _newsOf(problem));
    }
  }

  /// Lets the person in. What was written stays, whatever comes of it.
  Future<void> signIn() async {
    if (state.held) return;
    final email = SignInState.isEmail(state.email)
        ? null
        : EmailProblem.malformed;
    // An account that exists may have any password.
    final password = _password.isEmpty ? PasswordProblem.empty : null;
    if (email != null || password != null) {
      return _refuse(email: email, password: password);
    }
    emit(
      state.copyWith(
        busy: true,
        emailProblem: null,
        passwordProblem: null,
        news: null,
      ),
    );
    final problem = await _account.signIn(
      email: state.email.trim(),
      password: _password,
    );
    if (isClosed) return;
    switch (problem) {
      // It stays busy: there is nothing more to do here.
      case null:
        _taken(state.copyWith(accepted: true));
      case SignInProblem.wrong:
        _refuse(news: SignInNews.wrong);
      case SignInProblem.notConfirmed:
        await _confirm();
      default:
        _refuse(news: _newsOf(problem));
    }
  }

  /// Signs in with Google, in the browser, which shows [page] once it is back.
  Future<void> googleInBrowser(ReturnPage page) async {
    final from = state.screen;
    if (!await _mayGoToGoogle()) return;
    final trip = ++_trip;
    emit(
      state.copyWith(
        screen: SignInScreen.browser,
        browserFrom: from,
        asleep: false,
        safety: false,
        news: null,
      ),
    );
    final answer = await _account.signInWithGoogleInBrowser(page);
    if (isClosed || trip != _trip) return;
    switch (answer) {
      // It becomes busy, so that nothing more is pressed.
      case GoogleWorked():
        _taken(state.copyWith(busy: true, accepted: true));
      case GoogleCancelled():
        _leaveBrowser();
      case GoogleFailed(:final problem):
        _leaveBrowser(news: _newsOf(problem));
    }
  }

  /// Signs in with Google, in its own window over the form.
  Future<void> googleInWindow() async {
    if (!await _mayGoToGoogle()) return;
    emit(state.copyWith(withGoogle: true));
    final answer = await _account.signInWithGoogleInWindow(
      onChosen: () {
        if (isClosed || !state.withGoogle) return;
        emit(state.copyWith(googleChosen: true));
      },
    );
    if (isClosed) return;
    switch (answer) {
      // The form stays held: there is nothing more to do here.
      case GoogleWorked():
        _taken(state.copyWith(accepted: true, news: null));
      case GoogleCancelled():
        emit(
          state.copyWith(withGoogle: false, googleChosen: false, news: null),
        );
        // An account may have opened by another way while the window was open.
        _follow(_account.state);
      case GoogleFailed(:final problem):
        emit(
          _told(_newsOf(problem))
              .copyWith(withGoogle: false, googleChosen: false),
        );
        _follow(_account.state);
    }
  }

  /// Whether Google may be asked now. Without internet the form stays and says
  /// so.
  Future<bool> _mayGoToGoogle() async {
    final from = state.screen;
    if (state.held || _asking) return false;
    if (from != SignInScreen.create && from != SignInScreen.signIn) {
      return false;
    }
    _asking = true;
    final online = await ConnectionWatch.isOnline();
    _asking = false;
    if (isClosed || state.held || state.screen != from) return false;
    if (!online) emit(_told(SignInNews.offline));
    return online;
  }

  Future<void> openBrowserAgain() async {
    if (state.screen != SignInScreen.browser || state.accepted) return;
    final trip = _trip;
    if (await _account.openGoogleAgain()) return;
    if (isClosed || trip != _trip || !_account.cancelGoogle()) return;
    _leaveBrowser(news: SignInNews.unexpected);
  }

  /// Back to the form, with everything as written.
  void _leaveBrowser({SignInNews? news}) {
    _trip++;
    emit(_told(news).copyWith(screen: state.browserFrom));
  }

  /// This state with [news] above the button. News counts as a refusal, but no
  /// field is at fault.
  SignInState _told(SignInNews? news) => state.copyWith(
    news: news,
    refusals: state.refusals + (news == null ? 0 : 1),
    focus: null,
  );

  @override
  Future<void> close() {
    _sentTold?.cancel();
    unawaited(_follows.cancel());
    if (state.screen == SignInScreen.browser) _account.cancelGoogle();
    return super.close();
  }

  /// Sends the code of a forgotten password. Whether the email has an account
  /// is never told.
  Future<void> sendRecovery() async {
    if (state.held) return;
    if (!SignInState.isEmail(state.email)) {
      return _refuse(email: EmailProblem.malformed);
    }
    emit(state.copyWith(busy: true, emailProblem: null, news: null));
    final problem = await _account.sendCode(
      CodeKind.recover,
      state.email.trim(),
    );
    if (isClosed) return;
    if (problem != null) return _refuse(news: _newsOf(problem));
    _toCode(CodeFlow.forgot);
  }

  /// The code of a forgotten password was taken: on to the new one.
  void _askNewPassword() {
    _password = '';
    emit(
      state.copyWith(
        screen: SignInScreen.newPassword,
        letters: 0,
        metRules: const {},
        message: CodeMessage.none,
        accepted: false,
        resending: false,
        passwordProblem: null,
        news: null,
      ),
    );
  }

  /// Saves the new password and lets the person in.
  Future<void> choosePassword() async {
    if (state.held) return;
    if (_isIncomplete(_password)) {
      return _refuse(password: PasswordProblem.incomplete);
    }
    emit(state.copyWith(busy: true, passwordProblem: null, news: null));
    final problem = await _account.chooseNewPassword(_password);
    if (isClosed) return;
    switch (problem) {
      case null:
        _taken(state.copyWith(accepted: true));
      case SignInProblem.leakedPassword:
        _refuse(password: PasswordProblem.leaked);
      case SignInProblem.longPassword:
        _refuse(password: PasswordProblem.long);
      // What the code gave is gone, so it starts over.
      case SignInProblem.wrongCode:
        _password = '';
        emit(
          state.copyWith(
            screen: SignInScreen.forgot,
            letters: 0,
            metRules: const {},
          ),
        );
        _refuse(news: SignInNews.unexpected);
      default:
        _refuse(news: _newsOf(problem));
    }
  }

  /// Sends the code of an email that was never confirmed, and goes to it.
  Future<void> _confirm() async {
    final problem = await _account.sendCode(
      CodeKind.confirm,
      state.email.trim(),
    );
    if (isClosed) return;
    if (problem != null) return _refuse(news: _newsOf(problem));
    _toCode(CodeFlow.confirm);
  }

  /// Between creating an account, signing in and a forgotten password. The
  /// email goes along, and the password does not.
  void moveTo(SignInScreen screen) {
    if (state.held || state.screen == screen) return;
    if (state.screen == SignInScreen.code) return;
    if (state.screen == SignInScreen.newPassword) {
      unawaited(_account.leaveRecovery());
    }
    _password = '';
    final malformed =
        state.email.isNotEmpty && !SignInState.isEmail(state.email);
    emit(
      state.copyWith(
        screen: screen,
        fromCreate: switch (state.screen) {
          SignInScreen.create => screen == SignInScreen.signIn,
          _ => screen != SignInScreen.create && state.fromCreate,
        },
        asleep: false,
        safety: false,
        letters: 0,
        metRules: const {},
        emailProblem: malformed ? EmailProblem.malformed : null,
        passwordProblem: null,
        news: null,
      ),
    );
  }

  void _toCode(CodeFlow flow) => emit(
    state.copyWith(
      busy: false,
      // The password was right, so the word about safety has been heard.
      safety: flow != CodeFlow.confirm && state.safety,
      screen: SignInScreen.code,
      flow: flow,
      message: CodeMessage.none,
      resending: false,
      accepted: false,
    ),
  );

  /// The screen before this one, for Esc and for Back on Android.
  void goBack() {
    switch (state.screen) {
      case SignInScreen.code:
        back();
      case SignInScreen.forgot || SignInScreen.newPassword:
        moveTo(SignInScreen.signIn);
      case SignInScreen.browser:
        if (!state.accepted && _account.cancelGoogle()) _leaveBrowser();
      case SignInScreen.signIn when state.fromCreate:
        moveTo(SignInScreen.create);
      case SignInScreen.create || SignInScreen.signIn || SignInScreen.ready:
        break;
    }
  }

  /// From the code to where it was asked for, with everything as written.
  void back() {
    if (state.screen != SignInScreen.code || state.codeHeld) return;
    emit(
      state.copyWith(
        screen: switch (state.flow) {
          CodeFlow.create => SignInScreen.create,
          CodeFlow.confirm => SignInScreen.signIn,
          CodeFlow.forgot => SignInScreen.forgot,
        },
        message: CodeMessage.none,
        resending: false,
        news: null,
      ),
    );
  }

  /// The account is in, and only its data is waited for. It may have left
  /// again while its drop was on the way.
  void _getReady(ReadyWay way) {
    if (_account.state is SignedOut) return _toSignIn();
    _password = '';
    emit(
      state.copyWith(
        screen: SignInScreen.ready,
        way: way,
        arrived: _isIn(_account.state),
        busy: false,
        withGoogle: false,
        googleChosen: false,
        message: CodeMessage.none,
        accepted: false,
        resending: false,
        news: null,
      ),
    );
  }

  /// To signing in, with nothing of the account that left.
  void _toSignIn() {
    // Somebody may have entered again meanwhile.
    final who = _account.state;
    _password = '';
    emit(
      SignInState(
        screen: SignInScreen.signIn,
        asleep: true,
        safety: who is SignedOut && who.byServer,
        // The counts go on, so that nothing looks newly refused or sent.
        refusals: state.refusals,
        resends: state.resends,
        departures: state.departures + 1,
      ),
    );
  }

  /// Any typing in the boxes clears what was said about the code.
  void codeTyped() {
    if (state.codeHeld) return;
    emit(state.copyWith(message: CodeMessage.none, news: null));
  }

  /// Takes the code once all of it is written.
  Future<void> check(String code) async {
    if (state.screen != SignInScreen.code || state.codeHeld) return;
    if (code.length != codeLength) return;
    emit(state.copyWith(message: CodeMessage.checking, news: null));
    final email = state.email.trim();
    final problem = await switch (state.flow) {
      CodeFlow.forgot => _account.confirmRecovery(email: email, code: code),
      CodeFlow.create || CodeFlow.confirm => _account.confirmEmail(
        email: email,
        code: code,
        password: _password,
      ),
    };
    if (isClosed) return;
    switch (problem) {
      case null:
        emit(state.copyWith(message: CodeMessage.none, accepted: true));
      case SignInProblem.wrongCode:
        _refuseCode(CodeMessage.wrong);
      case SignInProblem.oldCode:
        _refuseCode(CodeMessage.expired);
      default:
        _refuseCode(CodeMessage.none, news: _newsOf(problem));
    }
  }

  /// Asks for another code.
  Future<void> resend() async {
    if (state.screen != SignInScreen.code) return;
    if (state.resending || state.codeHeld) return;
    emit(state.copyWith(resending: true, news: null));
    final problem = await _account.sendCode(state.codeKind, state.email.trim());
    // The person may have gone back while it was sent.
    if (isClosed || state.screen != SignInScreen.code) return;
    // A code is being checked or was taken, and that is what counts now.
    if (state.codeHeld) return emit(state.copyWith(resending: false));
    if (problem == null) {
      emit(
        state.copyWith(
          resending: false,
          message: CodeMessage.resent,
          resends: state.resends + 1,
        ),
      );
      _sentTold?.cancel();
      _sentTold = Timer(NamaaTiming.toast, _sentSeen);
    } else {
      _refuseCode(CodeMessage.none, news: _newsOf(problem));
    }
  }

  /// That another code was sent has been read for long enough.
  void _sentSeen() {
    if (isClosed || state.message != CodeMessage.resent) return;
    emit(state.copyWith(message: CodeMessage.none));
  }

  void _refuseCode(CodeMessage message, {SignInNews? news}) => emit(
    state.copyWith(
      message: message,
      resending: false,
      news: news,
      refusals: state.refusals + 1,
      focus: null,
    ),
  );

  static SignInNews _newsOf(SignInProblem problem) => switch (problem) {
    SignInProblem.offline => SignInNews.offline,
    SignInProblem.tooMany => SignInNews.tooMany,
    _ => SignInNews.unexpected,
  };

  /// How many digits a code has.
  static const codeLength = 6;

  void _refuse({
    EmailProblem? email,
    PasswordProblem? password,
    SignInNews? news,
  }) => emit(
    state.copyWith(
      busy: false,
      emailProblem: email,
      passwordProblem: password,
      news: news,
      refusals: state.refusals + 1,
      focus: email != null
          ? SignInField.email
          : password != null
          ? SignInField.password
          : null,
    ),
  );

  /// Once awake it stays so.
  bool _sleeps(int written) => state.asleep && written < SignInState.wakes;

  static bool _isIncomplete(String password) =>
      PasswordRule.metBy(password).length < PasswordRule.values.length;
}
