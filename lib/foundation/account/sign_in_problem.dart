import 'package:namaa/foundation/failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Why a screen of the account could not go on. It is apart from [Failure],
/// which counts too many tries as being offline.
enum SignInProblem implements Exception {
  /// The email and the password do not fit.
  wrong,

  /// The account was made, but its email was never confirmed.
  notConfirmed,

  emailTaken,
  emailInvalid,

  /// The server does not take this code.
  wrongCode,

  /// The code was sent so long ago that another one is needed.
  oldCode,

  weakPassword,

  /// The password is in a list of passwords that others have found.
  leakedPassword,

  /// The password has more bytes than the server takes.
  longPassword,

  /// Too many tries, or too many codes, in a short time.
  tooMany,

  offline,

  /// A mistake of ours. It is reported.
  unexpected;

  factory SignInProblem.of(Object error) => switch (error) {
    SignInProblem() => error,
    AuthWeakPasswordException(:final reasons) =>
      reasons.contains('pwned') ? leakedPassword : weakPassword,
    AuthApiException(code: 'invalid_credentials') => wrong,
    AuthApiException(code: 'email_not_confirmed') => notConfirmed,
    AuthApiException(code: 'user_already_exists' || 'email_exists') =>
      emailTaken,
    AuthApiException(code: 'email_address_invalid') => emailInvalid,
    // How the server says that it cannot read an email.
    AuthApiException(code: 'validation_failed', :final message)
        when message.contains('email address') =>
      emailInvalid,
    // How the server says that a password has more than 72 bytes.
    AuthApiException(code: 'validation_failed', :final message)
        when message.contains('Password cannot be longer than') =>
      longPassword,
    // The server answers the same for a wrong code and an old one.
    AuthApiException(code: 'otp_expired') => wrongCode,
    AuthApiException(statusCode: '429') => tooMany,
    _ when Failure.of(error) == Failure.offline => offline,
    _ => unexpected,
  };
}

/// An email goes to an address once a minute. These are the seconds that the
/// server says are left, or null when [error] is not that refusal. The limit of
/// an hour has the same code, without seconds.
int? secondsUntilNextEmail(Object error) => switch (error) {
  AuthApiException(code: 'over_email_send_rate_limit', :final message) =>
    int.tryParse(
      RegExp(r'after (\d+) second').firstMatch(message)?.group(1) ?? '',
    ),
  _ => null,
};
