import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:namaa/foundation/account/plain_email.dart';
import 'package:namaa/foundation/environment.dart';
import 'package:namaa/foundation/sync/sync_server.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'test_server.dart';

/// The trial server at Supabase, with its two trial accounts. Its settings are
/// in `.secrets/namaa-staging.env`, and its database answers through the
/// Supabase CLI, which has to be signed in.
///
/// The tests delete every scope they made, so they do not start while the
/// server has any other.
class StagingServer implements TestServer {
  StagingServer._(this.environment, this._signIns);

  final NamaaEnvironment environment;
  final Map<String, ({String email, String password, String token})> _signIns;
  int _asked = 0;

  static Future<StagingServer> start() async {
    final settings = {
      for (final line in File('.secrets/namaa-staging.env').readAsLinesSync())
        if (line.split('=') case [final name, ...final value]
            when !line.startsWith('#') && value.isNotEmpty)
          name.trim(): value.join('=').trim(),
    };
    String setting(String name) =>
        settings['NAMAA_STAGING_$name'] ?? fail('NAMAA_STAGING_$name is gone');
    final environment = NamaaEnvironment(
      serverUrl: setting('SUPABASE_URL'),
      serverKey: setting('SUPABASE_PUBLISHABLE_KEY'),
    );
    final client = SupabaseClient(
      environment.serverUrl,
      environment.serverKey,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    final signIns = <String, ({String email, String password, String token})>{};
    for (final user in ['TEST_USER_A', 'TEST_USER_B']) {
      final email = plainEmail(setting('${user}_EMAIL'));
      final password = setting('${user}_PASSWORD');
      final answer = await client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      signIns[answer.user!.id] = (
        email: email,
        password: password,
        token: answer.session!.accessToken,
      );
    }
    await client.dispose();
    final server = StagingServer._(environment, signIns);
    final before = await server.admin('select id from public.scopes');
    if (before.isNotEmpty) {
      fail('The trial server has ${before.length} scopes of somebody else');
    }
    await server._wake();
    return server;
  }

  /// The real server keeps what it tells the devices only from the time that
  /// one has listened.
  Future<void> _wake() async {
    final account = _signIns.keys.first;
    await SyncServer(client(account), account)
        .news()
        .firstWhere((news) => news is Connected)
        .timeout(const Duration(seconds: 30));
  }

  /// Leaves the server as it was.
  Future<void> stop() => _clean();

  Future<void> _clean() => admin('delete from public.scopes');

  /// One of the two, with nothing on the server.
  @override
  Future<String> account() async {
    if (_asked.isEven) await _clean();
    return _signIns.keys.elementAt(_asked++ % 2);
  }

  @override
  Future<TestDeviceSession> signInDevice(String account) => signInTestDevice(
    environment,
    email: emailOf(account),
    password: passwordOf(account),
  );

  String emailOf(String account) => _signIns[account]!.email;
  String passwordOf(String account) => _signIns[account]!.password;
  String tokenOf(String account) => _signIns[account]!.token;

  @override
  TestClient client([String? account, http.Client? line]) {
    final client = TestClient(
      environment.serverUrl,
      environment.serverKey,
      account: account,
      accessToken: () async => _signIns[account]?.token,
      httpClient: line,
    );
    addTearDown(client.dispose);
    return client;
  }

  @override
  Future<List<Map<String, dynamic>>> admin(String sql) async {
    final project = Uri.parse(environment.serverUrl).host.split('.').first;
    final answer = await Process.run(
      'supabase',
      [
        ...['db', 'query', '--linked', '--project-ref', project],
        ...['--agent', 'yes', sql],
      ],
      runInShell: true,
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
    final rows = switch (jsonDecode(answer.stdout as String)) {
      {'rows': final List<Object?> rows} => rows,
      final other => throw StateError('$other in: $sql'),
    };
    return rows.cast();
  }
}
