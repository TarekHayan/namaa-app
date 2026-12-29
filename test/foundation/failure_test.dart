import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:namaa/foundation/failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  PostgrestException database(String code) =>
      PostgrestException(message: '', code: code);

  for (final (error, failure) in <(Object, Failure)>[
    (TimeoutException(''), Failure.offline),
    (const SocketException(''), Failure.offline),
    (const HandshakeException(), Failure.offline),
    (ClientException(''), Failure.offline),
    (AuthRetryableFetchException(), Failure.offline),
    (AuthUnknownException(message: '', originalError: ''), Failure.offline),
    (AuthApiException('', statusCode: '429'), Failure.offline),
    (database('502'), Failure.offline),
    (database('429'), Failure.offline),
    (database('PGRST002'), Failure.offline),
    (database('PGRST303'), Failure.signInAgain),
    (AuthSessionMissingException(), Failure.signInAgain),
    (
      AuthApiException('', statusCode: '400', code: 'refresh_token_not_found'),
      Failure.signInAgain,
    ),
    (
      AuthApiException('', statusCode: '400', code: 'invalid_credentials'),
      Failure.notAllowed,
    ),
    (database('42501'), Failure.notAllowed),
    (database('22P02'), Failure.unexpected),
    (database('PGRST202'), Failure.unexpected),
    (StateError(''), Failure.unexpected),
  ]) {
    final name = switch (error) {
      PostgrestException(:final code) => 'PostgrestException $code',
      AuthApiException(:final code, :final statusCode) =>
        'AuthApiException ${code ?? statusCode}',
      _ => '${error.runtimeType}',
    };
    test('$name is $failure', () => expect(Failure.of(error), failure));
  }
}
