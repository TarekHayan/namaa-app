import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:namaa/foundation/account/google_window.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/environment.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

/// A server with the real migrations, for the time of one test file.
abstract interface class TestServer {
  /// The real client, signed in as [account], or as nobody. A test that gives
  /// its own [line] can cut it.
  TestClient client([String? account, http.Client? line]);

  /// An account that is not in use by another test.
  Future<String> account();

  /// Signs in another device of [account], with a session of its own.
  Future<TestDeviceSession> signInDevice(String account);

  /// Asks the database with every right.
  Future<List<Map<String, dynamic>>> admin(String sql);
}

/// A signed-in device: what it asks with, and the id of its session.
typedef TestDeviceSession = ({TestClient client, String session});

/// Signs in to [environment] the way a new device does.
Future<TestDeviceSession> signInTestDevice(
  NamaaEnvironment environment, {
  required String email,
  required String password,
}) async {
  final signing = SupabaseClient(
    environment.serverUrl,
    environment.serverKey,
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  final answer = await signing.auth.signInWithPassword(
    email: email,
    password: password,
  );
  await signing.dispose();
  final token = answer.session!.accessToken;
  final claims = jsonDecode(
    utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))),
  ) as Map<String, dynamic>;
  final client = TestClient(
    environment.serverUrl,
    environment.serverKey,
    account: answer.user!.id,
    accessToken: () async => token,
  );
  addTearDown(client.dispose);
  return (client: client, session: claims['session_id'] as String);
}

/// A client that knows as whom it is signed in.
class TestClient extends SupabaseClient {
  TestClient(
    super.url,
    super.key, {
    this.account,
    super.accessToken,
    super.httpClient,
  });

  final String? account;
}

/// The migrations in a Postgres that runs inside Node, without Docker or
/// internet. See `supabase/tests/server.mjs`.
class LocalServer implements TestServer {
  LocalServer._(this._process, this._url);

  final Process _process;
  final String _url;

  /// In [broken] a piece of the migrations is replaced by a wrong one.
  static Future<LocalServer> start({
    Map<String, String> broken = const {},
  }) async {
    const folder = 'supabase/tests';
    if (!Directory('$folder/node_modules').existsSync()) {
      fail('Run this once: npm ci --prefix $folder');
    }
    final process = await Process.start('node', [
      '--no-warnings',
      'server.mjs',
      jsonEncode(broken),
    ], workingDirectory: folder);
    process.stderr.transform(utf8.decoder).listen(stderr.write);
    final first = await process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .firstWhere((line) => line.startsWith('port '));
    return LocalServer._(
      process,
      'http://127.0.0.1:${first.substring('port '.length)}',
    );
  }

  /// The server stops when nobody writes to it any more.
  Future<void> stop() async {
    await _process.stdin.close();
    await _process.exitCode;
  }

  @override
  TestClient client([String? account, http.Client? line]) {
    final client = TestClient(
      _url,
      'sb_publishable_test',
      account: account,
      accessToken: () async => account,
      httpClient: line,
    );
    addTearDown(client.dispose);
    return client;
  }

  @override
  Future<TestDeviceSession> signInDevice(String account) => signInTestDevice(
    environment,
    email: SigningIn.email(account),
    password: SigningIn.password,
  );

  @override
  Future<String> account() async {
    final id = const Uuid().v4();
    await admin("insert into auth.users values ('$id')");
    return id;
  }

  @override
  Future<List<Map<String, dynamic>>> admin(String sql) async {
    final answer = await http.post(
      Uri.parse('$_url/admin'),
      body: jsonEncode({'sql': sql}),
    );
    final body = jsonDecode(answer.body);
    if (answer.statusCode != 200) throw StateError('$body in: $sql');
    return (body as List).cast();
  }

  /// Stops the clock of the server at [now], or lets it go on.
  Future<void> setNow(DateTime? now) => admin(
    'update private.test_clock set now_ms = '
    '${now?.millisecondsSinceEpoch ?? 'null'}',
  );
}

/// How the local server treats those who sign in.
extension SigningIn on LocalServer {
  NamaaEnvironment get environment =>
      NamaaEnvironment(serverUrl: _url, serverKey: 'sb_publishable_test');

  static String email(String account) => '$account@test.invalid';
  static const password = 'right';

  /// The next [times] renewals of a session are turned away.
  Future<void> beBusy(int times) => _auth({'busy': times});

  /// The devices think that it is so much later than it is.
  Future<void> setDevicesAhead(Duration time) =>
      _auth({'ahead': time.inSeconds});

  /// The hour of every session of [account] is over.
  Future<void> expire(String account) => _auth({'expire': account});

  /// No device of [account] is signed in any more.
  Future<void> forget(String account) => _auth({'forget': account});

  /// How many devices of [account] are signed in.
  Future<int> sessionsOf(String account) async {
    final answer = await _auth({'count': account});
    return (jsonDecode(answer.body) as Map)['sessions'] as int;
  }

  /// The code of the newest email of this [kind] to [email].
  Future<String> latestCode(String email, CodeKind kind) async {
    final answer = await _auth({'code': _asked(email, kind)});
    return (jsonDecode(answer.body) as Map)['code'] as String;
  }

  /// How many emails of this [kind] went to [email].
  Future<int> codesSentTo(String email, CodeKind kind) async {
    final answer = await _auth({'sent': _asked(email, kind)});
    return (jsonDecode(answer.body) as Map)['sent'] as int;
  }

  /// A sign up with a taken email answers as if it were new, without an
  /// identity, as some settings of the real server do.
  Future<void> hideTakenEmails(bool hide) => _auth({'hideTaken': hide});

  /// Another email may go to an address that has just got one.
  Future<void> letTheMinutePass() => letPass(SentCodes.wait);

  /// The emails of the server are so much older.
  Future<void> letPass(Duration time) =>
      _auth({'secondsPassed': time.inSeconds});

  /// Who answers on the page of Google from now on. Null refuses.
  Future<void> googleAnswers(String? email) => _auth({'google': email ?? ''});

  /// What the window of Google gives for [email]. With [carries] the token
  /// has the hash of another nonce. [fullName] and [name] are what Google
  /// says the person is called.
  static GoogleToken googleToken(
    String email, {
    String? carries,
    String? fullName,
    String? name,
  }) {
    const nonce = 'the nonce of this run';
    String part(Object value) =>
        base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
    final claims = {
      'email': email,
      'nonce': '${sha256.convert(utf8.encode(carries ?? nonce))}',
      'full_name': ?fullName,
      'name': ?name,
    };
    return (
      idToken: '${part({'alg': 'none'})}.${part(claims)}.x',
      nonce: nonce,
    );
  }

  /// No more emails go out in this hour.
  Future<void> spendEmails(bool spent) => _auth({'spent': spent});

  static Map<String, String> _asked(String email, CodeKind kind) => {
    'email': email,
    'kind': switch (kind) {
      CodeKind.confirm => 'signup',
      CodeKind.recover => 'recovery',
    },
  };

  Future<http.Response> _auth(Map<String, Object> change) =>
      http.post(Uri.parse('$_url/admin/auth'), body: jsonEncode(change));
}

/// Makes [account] a Member of [scope], as accepting an invitation will.
extension Members on TestServer {
  Future<void> addMember(String scope, String account) =>
      admin("insert into public.scope_members values ('$scope', '$account')");

  Future<void> removeMember(String scope, String account) => admin(
    "delete from public.scope_members "
    "where scope_id = '$scope' and account_id = '$account'",
  );
}
