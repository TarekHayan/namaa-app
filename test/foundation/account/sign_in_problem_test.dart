import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show ClientException;
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  AuthApiException server(String code, [String status = '400']) =>
      AuthApiException('', code: code, statusCode: status);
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
    (server('otp_expired', '403'), SignInProblem.wrongCode),
    (server('over_email_send_rate_limit', '429'), SignInProblem.tooMany),
    (ClientException(''), SignInProblem.offline),
    (AuthRetryableFetchException(), SignInProblem.offline),
    (server('something_new'), SignInProblem.unexpected),
    (StateError(''), SignInProblem.unexpected),
  ];

  test('every answer has its problem', () {
    for (final (error, problem) in answers) {
      expect(SignInProblem.of(error), problem, reason: '$error');
    }
  });
}
