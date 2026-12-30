import 'dart:math' as math;

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:material_ui/material_ui.dart' show StringCharacters;
import 'package:namaa/foundation/account/password_rule.dart';
import 'package:namaa/foundation/account/sent_codes.dart';

part 'sign_in_state.freezed.dart';

/// Which screen of the account shows.
enum SignInScreen {
  create,
  signIn,
  code,

  /// Where a forgotten password begins: the email.
  forgot,
  newPassword,

  /// Google asks the person in the browser.
  browser,

  /// The account is in, and its data is on its way.
  ready,
}

/// How the page came to wait for the account.
enum ReadyWay {
  /// The app started here.
  start,

  /// The drop of a code flies into the pot.
  code,

  /// The pot travels here from signing in.
  signIn,
}

/// What the code screen was opened for.
enum CodeFlow { create, confirm, forgot }

/// The line under the boxes of the code.
enum CodeMessage { none, checking, wrong, expired, resent }

enum SignInField { email, password }

enum EmailProblem { malformed, taken }

enum PasswordProblem { incomplete, leaked, long, empty }

/// The line about the whole screen.
enum SignInNews { offline, tooMany, unexpected, wrong }

/// The screens of the account: what was written and what is wrong with it. The
/// password itself is never here, since states get printed.
@freezed
abstract class SignInState with _$SignInState {
  const SignInState._();

  const factory SignInState({
    @Default(SignInScreen.create) SignInScreen screen,
    @Default(CodeFlow.create) CodeFlow flow,

    /// Signing in was opened from creating an account, so Back returns there.
    @Default(false) bool fromCreate,

    /// The screen that the browser was opened from.
    @Default(SignInScreen.create) SignInScreen browserFrom,

    /// The plant sleeps: somebody signed out here, and has hardly written yet.
    @Default(false) bool asleep,

    /// The server signed this device out, and signing in says so.
    @Default(false) bool safety,

    /// As it was written. It goes with the person from screen to screen.
    @Default('') String email,

    /// How many characters the password has.
    @Default(0) int letters,

    /// What a new password has of what it needs.
    @Default(<PasswordRule>{}) Set<PasswordRule> metRules,
    @Default(false) bool busy,
    EmailProblem? emailProblem,
    PasswordProblem? passwordProblem,
    SignInNews? news,

    /// Grows each time something is refused, so the page answers each one.
    @Default(0) int refusals,

    /// The field that gets the focus with the last refusal.
    SignInField? focus,

    /// The code itself is never here either.
    @Default(CodeMessage.none) CodeMessage message,

    /// Another code is being asked for.
    @Default(false) bool resending,

    /// Grows with each code that was sent again, so the boxes empty.
    @Default(0) int resends,

    /// The server took the code, or let the person in.
    @Default(false) bool accepted,

    /// Google's window is over the form, or has just let the person in. The
    /// form does nothing.
    @Default(false) bool withGoogle,

    /// The person has chosen an account in Google's window, and the server is
    /// asked.
    @Default(false) bool googleChosen,

    /// The person is in. It turns once, and the page opens the app.
    @Default(false) bool entered,

    /// How the wait for the data of the account began.
    @Default(ReadyWay.start) ReadyWay way,

    /// The data of the account is here, so the wait may end.
    @Default(false) bool arrived,

    /// Grows each time the account has left, so the page empties its fields.
    @Default(0) int departures,
  }) = _SignInState;

  /// So many letters wake the plant.
  static const wakes = 5;

  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static bool isEmail(String text) => _email.hasMatch(text.trim());

  /// The form does nothing for now.
  bool get held => busy || withGoogle;

  /// A code is on its way to the server, or was taken: nothing changes.
  bool get codeHeld => message == CodeMessage.checking || accepted;

  /// A new password has all that it needs.
  bool get passwordComplete => metRules.length == PasswordRule.values.length;

  /// How much of a new password is there, from 0 to 1: half of it is its
  /// length, and a quarter each the number and the symbol.
  double get _share =>
      math.min(PasswordRule.leastLength, letters) /
          (PasswordRule.leastLength * 2) +
      (metRules.contains(PasswordRule.number) ? 0.25 : 0) +
      (metRules.contains(PasswordRule.symbol) ? 0.25 : 0);

  /// Which codes the code screen asks for.
  CodeKind get codeKind =>
      flow == CodeFlow.forgot ? CodeKind.recover : CodeKind.confirm;

  /// How thirsty the plant of a forgotten password is, from 0 to 1.
  double get thirst => switch (screen) {
    SignInScreen.forgot => 1,
    SignInScreen.code => flow == CodeFlow.forgot ? 0.72 : 0,
    SignInScreen.newPassword => 0.42 * (1 - _share),
    _ => 0,
  };

  /// How much of the plant is out, from 0 to 1.
  double get growth {
    if (screen != SignInScreen.create) return 1;
    final e = isEmail(email)
        ? 1.0
        : math.min(0.8, email.trim().characters.length / 16);
    return 0.26 + 0.74 * (e + _share) / 2;
  }

  /// How deep the plant sleeps, from 0 to 1.
  double get sleep => asleep && screen == SignInScreen.signIn
      ? math.max(0, 1 - (email.characters.length + letters) / wakes)
      : 0;
}
