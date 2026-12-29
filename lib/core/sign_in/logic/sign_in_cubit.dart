import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' show StringCharacters;
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/browser_return.dart';
import 'package:namaa/foundation/account/password_rule.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:namaa/foundation/connection_watch.dart';

/// Fills in the screens of the account and says what is wrong: never while
/// typing, only on leaving a field or pressing the button.
class SignInCubit extends Cubit<SignInState> {
  SignInCubit(
    this._account, {
    bool signIn = false,
    bool ready = false,
    bool safety = false,
  }) : super(
         SignInState(
           screen: ready
               ? SignInScreen.ready
               : signIn
               ? SignInScreen.signIn
               : SignInScreen.create,
           asleep: signIn && !ready,
           safety: safety,
         ),
       );

  final AccountCubit _account;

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
        emit(state.copyWith(accepted: true));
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
      // It stays busy: there is nothing more to do here.
      case GoogleWorked():
        emit(state.copyWith(busy: true, accepted: true));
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
    final answer = await _account.signInWithGoogleInWindow();
    if (isClosed) return;
    switch (answer) {
      // The form stays held: there is nothing more to do here.
      case GoogleWorked():
        emit(state.copyWith(accepted: true, news: null));
      case GoogleCancelled():
        emit(state.copyWith(withGoogle: false, news: null));
      case GoogleFailed(:final problem):
        emit(
          state.copyWith(
            withGoogle: false,
            news: _newsOf(problem),
            refusals: state.refusals + 1,
            focus: null,
          ),
        );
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
    if (!online) {
      emit(
        state.copyWith(
          news: SignInNews.offline,
          refusals: state.refusals + 1,
          focus: null,
        ),
      );
    }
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
    emit(
      state.copyWith(
        screen: state.browserFrom,
        news: news,
        refusals: state.refusals + (news == null ? 0 : 1),
        focus: null,
      ),
    );
  }

  @override
  Future<void> close() {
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
  void askNewPassword() {
    if (state.screen != SignInScreen.code || !state.accepted) return;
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
        emit(state.copyWith(accepted: true));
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

  /// The account is in, and only its data is waited for.
  void getReady() {
    _password = '';
    emit(
      state.copyWith(
        screen: SignInScreen.ready,
        busy: false,
        withGoogle: false,
        message: CodeMessage.none,
        accepted: false,
        resending: false,
        news: null,
      ),
    );
  }

  /// To signing in, with nothing of the account that left.
  void signedOut({bool byServer = false}) => emit(
    SignInState(
      screen: SignInScreen.signIn,
      asleep: true,
      safety: byServer,
      // The counts go on, so that nothing looks newly refused or sent.
      refusals: state.refusals,
      resends: state.resends,
    ),
  );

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
    } else {
      _refuseCode(CodeMessage.none, news: _newsOf(problem));
    }
  }

  /// That another code was sent has been read for long enough.
  void resentSeen() {
    if (state.message != CodeMessage.resent) return;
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
