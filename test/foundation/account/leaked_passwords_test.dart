import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:namaa/foundation/account/leaked_passwords.dart';

void main() {
  // The SHA-1 of "password".
  const first = '5BAA6';
  const rest = '1E4C9B93F3F0682250B6CF8331B7EE68FD8';

  Request? asked;

  LeakedPasswords answering(String body, [int status = 200]) => LeakedPasswords(
    line: MockClient((request) async {
      asked = request;
      return Response(body, status);
    }),
  );

  test('a password in the list is leaked', () async {
    final list = answering('${'0' * 35}:2\r\n$rest:10437277');
    expect(await list.has('password'), isTrue);
    expect(await list.has('something else'), isFalse);
  });

  test('a row of padding does not count', () async {
    expect(await answering('$rest:0').has('password'), isFalse);
  });

  test('only five characters of the hash leave the device', () async {
    await answering('').has('password');
    expect('${asked!.url}', 'https://api.pwnedpasswords.com/range/$first');
    expect(asked!.headers, {'Add-Padding': 'true'});
    expect(asked!.body, isEmpty);
    expect(asked!.method, 'GET');
  });

  test('a list that cannot be asked keeps nobody out', () async {
    expect(await answering('$rest:5', 503).has('password'), isFalse);
    final broken = LeakedPasswords(
      line: MockClient((_) async => throw ClientException('no internet')),
    );
    expect(await broken.has('password'), isFalse);
    final silent = LeakedPasswords(
      line: MockClient((_) => Completer<Response>().future),
      limit: const Duration(milliseconds: 20),
    );
    expect(await silent.has('password'), isFalse);
  });
}
