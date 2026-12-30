import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:namaa/foundation/account/steady_line.dart';
import 'package:namaa/foundation/failure.dart';

void main() {
  late int asked;
  late Response Function(Request request) answer;
  late SteadyLine line;

  setUp(() {
    asked = 0;
    line = SteadyLine(
      MockClient((request) async {
        asked++;
        return answer(request);
      }),
    );
  });

  Future<Response> renew(String token) => line.post(
    Uri.parse('https://server.test/auth/v1/token?grant_type=refresh_token'),
    body: jsonEncode({'refresh_token': token}),
  );

  Response session(String token, {int lasts = 3600}) => Response(
    jsonEncode({
      'access_token': 'pass',
      'refresh_token': token,
      'expires_in': lasts,
    }),
    200,
  );

  for (final (what, wrong) in [
    ('the server is busy', Response('{"code":"over_request_rate_limit"}', 429)),
    ('the key is refused', Response('{"message":"no"}', 401)),
    ('a page says that it is forbidden', Response('<html>', 403)),
    ('a refusal has no name', Response('{"message":"no"}', 403)),
    ('a refusal has another name', Response('{"code":"bad_jwt"}', 400)),
    ('a redirect stands in the way', Response('', 302)),
    (
      'a broken server names a refusal',
      Response('{"code":"session_not_found"}', 500),
    ),
    ('a page stands in the way', Response('<html>', 200)),
    ('something else answers', Response('{"ok":true}', 200)),
  ]) {
    test('when $what, the session is tried again later', () async {
      answer = (_) => wrong;
      expect((await renew('a')).statusCode, 503);
    });
  }

  test('only the word of the server ends the session', () async {
    for (final code in [
      'refresh_token_not_found',
      'refresh_token_already_used',
      'session_not_found',
      'session_expired',
      'user_not_found',
      'user_banned',
    ]) {
      for (final body in [
        '{"code":"$code"}',
        '{"code":400,"error_code":"$code"}',
      ]) {
        answer = (_) => Response(body, 400);
        final said = await renew('a');
        expect(said.statusCode, 400);
        expect(said.body, body);
      }
    }
  });

  test('all the rest passes as it is', () async {
    answer = (_) => Response('no', 429);
    final others = [
      Uri.parse('https://server.test/rest/v1/rpc/sync_pull'),
      Uri.parse('https://server.test/auth/v1/token?grant_type=password'),
    ];
    for (final other in others) {
      expect((await line.post(other)).statusCode, 429);
    }
  });

  const short = Duration(milliseconds: 50);
  final signIn = Uri.parse(
    'https://server.test/auth/v1/token?grant_type=password',
  );
  final offline = throwsA(predicate((e) => Failure.of(e!) == Failure.offline));

  test('a sign in that is never answered ends as offline', () async {
    final line = SteadyLine(
      MockClient((_) => Completer<Response>().future),
      short,
    );
    await expectLater(line.post(signIn), offline);
  }, timeout: const Timeout(Duration(seconds: 5)));

  test('so does an answer that stops after its head', () async {
    final body = StreamController<List<int>>();
    final line = SteadyLine(
      MockClient.streaming((_, _) async => StreamedResponse(body.stream, 200)),
      short,
    );
    await expectLater(line.post(signIn), offline);
  }, timeout: const Timeout(Duration(seconds: 5)));

  test('a renewal is waited for without a limit of ours', () async {
    final line = SteadyLine(
      MockClient((_) => Future.delayed(short * 4, () => session('b'))),
      short,
    );
    final answer = await line.post(
      Uri.parse('https://server.test/auth/v1/token?grant_type=refresh_token'),
      body: jsonEncode({'refresh_token': 'a'}),
    );
    expect(answer.statusCode, 200);
  });

  test('a new session is not renewed at once', () async {
    answer = (_) => session('b');
    final first = await renew('a');
    expect((await renew('b')).body, first.body);
    expect(asked, 1);

    // The server has the last word.
    line.doubt();
    answer = (_) => session('c');
    expect((await renew('b')).body, contains('"c"'));
    expect(asked, 2);
  });

  test('a session is renewed when its time is over', () async {
    answer = (_) => session('b', lasts: 0);
    await renew('a');
    await renew('b');
    expect(asked, 2);
  });
}
