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
