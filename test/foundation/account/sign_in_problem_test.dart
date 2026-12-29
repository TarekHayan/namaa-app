import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show ClientException;
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  AuthApiException server(
    String code, [
    String status = '400',
    String message = '',
  ]) => AuthApiException(message, code: code, statusCode: status);
  AuthWeakPasswordException weak(List<String> reasons) =>
      AuthWeakPasswordException(
        message: '',
        statusCode: '422',
        reasons: reasons,
      );

  final answers = <(Object, SignInProblem)>[
    (SignInProblem.oldCode, SignInProblem.oldCode),
    (weak(['length']), SignInProblem.weakPassword),
    (weak(['length', 'pwned']), SignInProblem.leakedPassword),
    (server('invalid_credentials'), SignInProblem.wrong),
    (server('email_not_confirmed'), SignInProblem.notConfirmed),
    (server('user_already_exists'), SignInProblem.emailTaken),
    (server('email_exists'), SignInProblem.emailTaken),
    (server('email_address_invalid'), SignInProblem.emailInvalid),
    (
      server(
        'validation_failed',
        '400',
        'Unable to validate email address: invalid format',
      ),
      SignInProblem.emailInvalid,
    ),
    (
      server(
        'validation_failed',
        '400',
        'Password cannot be longer than 72 characters',
      ),
      SignInProblem.longPassword,
    ),
    (server('validation_failed'), SignInProblem.unexpected),
    (server('otp_expired', '403'), SignInProblem.wrongCode),
    (server('over_email_send_rate_limit', '429'), SignInProblem.tooMany),
    (ClientException(''), SignInProblem.offline),
    (AuthRetryableFetchException(), SignInProblem.offline),
    (server('something_new'), SignInProblem.unexpected),
    (StateError(''), SignInProblem.unexpected),
  ];

  test('the wait for the next email is read from the server', () {
    AuthApiException limit(String message) =>
        server('over_email_send_rate_limit', '429', message);
    expect(
      secondsUntilNextEmail(
        limit(
          'For security purposes, you can only request this after 42 seconds.',
        ),
      ),
      42,
    );
    expect(secondsUntilNextEmail(limit('email rate limit exceeded')), isNull);
    expect(secondsUntilNextEmail(server('otp_expired')), isNull);
  });

  test('every answer has its problem', () {
    for (final (error, problem) in answers) {
      expect(SignInProblem.of(error), problem, reason: '$error');
    }
  });
}
