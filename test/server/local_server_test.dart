import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../support/test_server.dart';
import 'server_rules.dart';

void main() {
  late LocalServer server;

  setUpAll(() async => server = await LocalServer.start());
  tearDownAll(() => server.stop());

  serverRules(() => server);

  test('a session ends also when telling fails', () async {
    final me = await server.account();
    final device = await server.signInDevice(me);
    final send =
        (await server.admin(
              "select pg_get_functiondef('realtime.send'::regproc) as it",
            )).single['it']
            as String;
    await server.admin(
      'create or replace function realtime.send(payload jsonb, event text, '
      'topic text, private boolean default true) returns void '
      "language plpgsql as 'begin raise exception ''no telling''; end'",
    );
    addTearDown(() => server.admin(send));
    await server.admin(
      "delete from auth.sessions where id = '${device.session}'",
    );
    await expectLater(pull(device.client), sessionEnded);
  });

  test('only the server of signing in ties Google to an account', () async {
    for (final role in ['anon', 'authenticated']) {
      final may = await server.admin(
        'select proname from pg_proc where proname in '
        "('plain_email', 'keep_plain_email', 'before_user_created') "
        "and has_function_privilege('$role', oid, 'execute')",
      );
      expect(may, isEmpty, reason: role);
    }
  });

  test('a sign up that claims a verified email links nothing', () async {
    Future<int> signUp(String email, String claimed) async {
      final answer = await http.post(
        Uri.parse('${server.environment.serverUrl}/auth/v1/signup'),
        body: jsonEncode({
          'email': email,
          'password': 'a good password',
          'data': {'sub': email, 'email': claimed, 'email_verified': true},
        }),
      );
      return answer.statusCode;
    }

    expect(await signUp('victim@gmail.com', 'victim@gmail.com'), 200);
    expect(await signUp('other@gmail.com', 'vic.tim@gmail.com'), 200);
    // The same mailbox cannot get a second account.
    expect(await signUp('vic.tim@gmail.com', 'victim@gmail.com'), isNot(200));
    expect(await server.admin('select from auth.identities'), isEmpty);
  });

  test('a pass that names no session is refused', () async {
    final me = await server.account();
    final answer = await http.post(
      Uri.parse('${server.environment.serverUrl}/admin/auth'),
      body: jsonEncode({'bare': me}),
    );
    final token = (jsonDecode(answer.body) as Map)['access_token'] as String;
    final client = TestClient(
      server.environment.serverUrl,
      server.environment.serverKey,
      account: me,
      accessToken: () async => token,
    );
    addTearDown(client.dispose);
    await expectLater(push(client, []), sessionEnded);
    await expectLater(pull(client), sessionEnded);
  });
}
