import 'dart:math' as math;

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:material_ui/material_ui.dart' show StringCharacters;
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

  /// The account is in, and its data is on its way.
  ready,
}

/// What the code screen was opened for.
enum CodeFlow { create, confirm, forgot }

/// The line under the boxes of the code.
enum CodeMessage { none, checking, wrong, expired, resent }

enum SignInField { email, password }

enum EmailProblem { malformed, taken }

enum PasswordProblem { short, leaked, empty }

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

    /// The plant sleeps: somebody signed out here, and has hardly written yet.
    @Default(false) bool asleep,

    /// The server signed this device out, and signing in says so.
    @Default(false) bool safety,

    /// As it was written. It goes with the person from screen to screen.
    @Default('') String email,

    /// How many characters the password has.
    @Default(0) int letters,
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
  }) = _SignInState;

  /// The least that a password may have.
  static const passwordLength = 8;

  /// So many letters wake the plant.
  static const wakes = 5;

  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static bool isEmail(String text) => _email.hasMatch(text.trim());

  /// A code is on its way to the server, or was taken: nothing changes.
  bool get codeHeld => message == CodeMessage.checking || accepted;

  /// Which codes the code screen asks for.
  CodeKind get codeKind =>
      flow == CodeFlow.forgot ? CodeKind.recover : CodeKind.confirm;

  /// How thirsty the plant of a forgotten password is, from 0 to 1.
  double get thirst => switch (screen) {
    SignInScreen.forgot => 1,
    SignInScreen.code => flow == CodeFlow.forgot ? 0.72 : 0,
    SignInScreen.newPassword =>
      0.42 * (1 - math.min(1, letters / passwordLength)),
    _ => 0,
  };

  /// How much of the plant is out, from 0 to 1.
  double get growth {
    if (screen != SignInScreen.create) return 1;
    if (passwordProblem == PasswordProblem.leaked) return 0.6;
    final e = isEmail(email)
        ? 1.0
        : math.min(0.8, email.trim().characters.length / 16);
    final p = math.min(1.0, letters / passwordLength);
    return 0.26 + 0.74 * (e + p) / 2;
  }

  /// How deep the plant sleeps, from 0 to 1.
  double get sleep => asleep && screen == SignInScreen.signIn
      ? math.max(0, 1 - (email.characters.length + letters) / wakes)
      : 0;
}
