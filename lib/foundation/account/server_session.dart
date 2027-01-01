import 'dart:async';

import 'package:http/http.dart';
import 'package:injectable/injectable.dart';
import 'package:namaa/foundation/account/plain_email.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:namaa/foundation/account/steady_line.dart';
import 'package:namaa/foundation/database/secret_store.dart';
import 'package:namaa/foundation/environment.dart';
import 'package:namaa/foundation/errors/error_reporter.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// By what the server knows this device. It says nothing about which account is
/// open here: an account opens without the server.
@lazySingleton
class ServerSession implements SyncSession {
  ServerSession(
    this._environment,
    this._secrets,
    this._reporter, {
    @ignoreParam Client? line,
  }) : _line = SteadyLine(line);

  final NamaaEnvironment _environment;
  final SecretStore _secrets;
  final ErrorReporter _reporter;
  final SteadyLine _line;

  Future<SupabaseClient>? _starting;
  _SavedSession? _saved;
  final _endings = StreamController<void>.broadcast();
  bool _ended = false;

  /// Speaks up once when the server has ended the session of this device.
  Stream<void> get endedByServer => _endings.stream;

  /// Whether it is certain that this device has no session any more: the
  /// server ended it, or the secrets answered that none is kept. Secrets that
  /// do not answer are no such answer.
  bool get isGone =>
      accountId == null && (_ended || (_saved?.answeredNone ?? false));

  /// Takes up the saved session. It needs no internet.
  Future<SupabaseClient> start() => _starting ??= _start();

  Future<SupabaseClient> _start() async {
    final keeper = _saved = _SavedSession(_secrets, _reporter);
    final server = await Supabase.initialize(
      url: _environment.serverUrl,
      publishableKey: _environment.serverKey,
      httpClient: _line,
      authOptions: FlutterAuthClientOptions(
        localStorage: keeper,
        pkceAsyncStorage: keeper,
        // No way of signing in comes back through a link: Google comes back
        // to an address that the app itself listens on.
        detectSessionInUri: false,
      ),
      postgrestOptions: const PostgrestClientOptions(
        requestTimeout: Duration(seconds: 30),
      ),
      debug: false,
    );
    // [SteadyLine] lets only the server's own refusal of a renewal through.
    server.client.auth.onAuthStateChange.listen((change) {
      if (change.signOutReason == SignOutReason.sessionExpired) _tellEnd();
    }, onError: (_) {});
    return server.client;
  }

  void _tellEnd() {
    _ended = true;
    _endings.add(null);
  }

  GoTrueClient get _auth => Supabase.instance.client.auth;

  @override
  String? get accountId => _auth.currentUser?.id;

  /// The email of [accountId].
  String? get email => _auth.currentUser?.email;

  /// The whole name of [accountId], in one piece, as Google gave it.
  String? get fullName {
    final data = _auth.currentUser?.userMetadata;
    for (final name in [data?['full_name'], data?['name']]) {
      if (name is String && name.trim().isNotEmpty) return name;
    }
    return null;
  }

  @override
  Stream<void> get changes =>
      _auth.onAuthStateChange
      // A refresh that fails is tried again by the client.
      .handleError((_) {});

  /// Answers with the id of the account.
  Future<String> signIn({
    required String email,
    required String password,
  }) async {
    await start();
    final answer = await _auth.signInWithPassword(
      email: plainEmail(email),
      password: password,
    );
    return answer.user!.id;
  }

  /// The page where Google asks the person, which sends the browser [back]
  /// with a code. It keeps what [takeCode] needs.
  Future<Uri> googlePage(Uri back) async {
    await start();
    final answer = await _auth.getOAuthSignInUrl(
      provider: OAuthProvider.google,
      redirectTo: '$back',
      // Or a browser with one account would not ask which one.
      queryParams: {'prompt': 'select_account'},
    );
    return Uri.parse(answer.url);
  }

  /// Signs in with the code that the browser brought, and answers with the id
  /// of the account.
  Future<String> takeCode(String code) async {
    await start();
    final answer = await _auth.exchangeCodeForSession(code);
    return answer.session.user.id;
  }

  /// Signs in with the token that the window of Google gave, which carries the
  /// hash of [nonce], and answers with the id of the account.
  Future<String> takeToken(String idToken, String nonce) async {
    await start();
    final answer = await _auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      nonce: nonce,
    );
    return answer.user!.id;
  }

  /// Makes an account. Its email has to be confirmed with the code that the
  /// server sends.
  Future<void> signUp({required String email, required String password}) async {
    await start();
    final answer = await _auth.signUp(
      email: plainEmail(email),
      password: password,
    );
    // Under some settings the server hides in this way that the email is taken.
    if (answer.user?.identities?.isEmpty ?? false) {
      throw SignInProblem.emailTaken;
    }
  }

  /// Sends another code to confirm an email.
  Future<void> sendCode(String email) async {
    await start();
    await _auth.resend(type: OtpType.signup, email: plainEmail(email));
  }

  /// Sends the code of a forgotten password.
  Future<void> sendRecovery(String email) async {
    await start();
    await _auth.resetPasswordForEmail(plainEmail(email));
  }

  /// Signs this device in with a code, and answers with the id of the account.
  Future<String> verify(CodeKind kind, String email, String code) async {
    await start();
    final answer = await _auth.verifyOTP(
      type: switch (kind) {
        CodeKind.confirm => OtpType.signup,
        CodeKind.recover => OtpType.recovery,
      },
      email: plainEmail(email),
      token: code,
    );
    return answer.user!.id;
  }

  Future<void> savePassword(String password) async {
    await start();
    try {
      await _auth.updateUser(UserAttributes(password: password));
    } on AuthApiException catch (e) {
      // It is the password already, as after a try whose answer was lost.
      if (e.code != 'same_password') rethrow;
    }
  }

  /// Ends the sessions of all the other devices of the account.
  Future<void> endOthers() async {
    await start();
    await _auth.signOut(scope: SignOutScope.others);
  }

  @override
  Future<void> renew() async {
    _line.doubt();
    await _auth.refreshSession();
  }

  @override
  Future<void> end() async {
    if (_auth.currentSession == null) return;
    await signOut();
    _tellEnd();
  }

  /// Ends the session of this device only. The device forgets it at once, and
  /// the server hears of it when there is internet.
  Future<void> signOut() async {
    await start();
    if (_auth.currentSession == null) return;
    unawaited(_auth.signOut().then<void>((_) {}, onError: (_) {}));
  }
}

/// Keeps the session among the secrets. By itself the client would write it
/// where every program can read it.
class _SavedSession extends LocalStorage implements GotrueAsyncStorage {
  _SavedSession(this._secrets, this._reporter);

  final SecretStore _secrets;
  final ErrorReporter _reporter;
  String? _saved;
  bool _taken = false;

  /// The secrets were read at the start and have no session.
  bool answeredNone = false;

  static const _name = 'session';

  @override
  Future<void> initialize() => _try(() async {
    _saved = await _secrets.read(_name);
    answeredNone = _saved == null;
  });

  /// The client takes the session up, and right after that once more. Then it
  /// would bring back one that has ended meanwhile, so it gets it only once.
  @override
  Future<bool> hasAccessToken() async => !_taken && _saved != null;

  @override
  Future<String?> accessToken() async {
    _taken = true;
    return _saved;
  }

  @override
  Future<void> persistSession(String session) async {
    if (session == _saved) return;
    _saved = session;
    await setItem(key: _name, value: session);
  }

  @override
  Future<void> removePersistedSession() async {
    _saved = null;
    await removeItem(key: _name);
  }

  // A session that cannot be read or saved costs a sign-in, and nothing else.

  @override
  Future<String?> getItem({required String key}) =>
      _try(() => _secrets.read(key));

  @override
  Future<void> setItem({required String key, required String value}) =>
      _try(() => _secrets.write(key, value));

  @override
  Future<void> removeItem({required String key}) =>
      _try(() => _secrets.delete(key));

  Future<T?> _try<T>(Future<T?> Function() work) async {
    try {
      return await work();
    } on Object catch (e, stack) {
      _reporter.report(e, stack);
      return null;
    }
  }
}
