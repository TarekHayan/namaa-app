import 'dart:async';
import 'dart:io';
import 'dart:ui' show Color, FontWeight;

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show Response, get;
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/browser_return.dart';
import 'package:namaa/foundation/account/google_window.dart';
import 'package:namaa/foundation/account/plain_email.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:namaa/foundation/account/account_settings.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart'
    show
        AuthClientOptions,
        AuthException,
        AuthFlowType,
        OtpType,
        SignOutScope,
        SupabaseClient,
        UserAttributes;
import 'package:uuid/uuid.dart';

import '../../support/account_device.dart';
import '../../support/notes_database.dart';
import '../../support/notes_database.drift.dart';
import '../../support/test_device.dart';
import '../../support/test_server.dart';

void main() {
  late LocalServer server;
  late AccountDevice device;
  late String me;

  setUpAll(() async => server = await LocalServer.start());
  tearDownAll(() => server.stop());
  setUp(() async {
    me = await server.account();
    device = AccountDevice(server);
  });

  const colors = (
    background: Color(0xFFFFFFFF),
    title: Color(0xFF111111),
    text: Color(0xFF5A5A5A),
  );
  const page = ReturnPage(
    title: 'Back',
    text: 'Close',
    language: 'en',
    rightToLeft: false,
    light: colors,
    dark: colors,
    titleFont: (size: 30, height: 1.4, weight: FontWeight.w500),
    textFont: (size: 16, height: 1.75, weight: FontWeight.w400),
  );

  Future<GoogleAnswer> google() =>
      device.account.signInWithGoogleInBrowser(page);

  Matcher failed(SignInProblem problem) => isA<GoogleFailed>().having(
    (answer) => answer.problem,
    'problem',
    problem,
  );

  group('with Google', () {
    setUp(() => server.googleAnswers(SigningIn.email(me)));

    /// The browser shows the page and the person does nothing there.
    Future<Future<GoogleAnswer>> waiting() async {
      final opened = Completer<void>();
      device.browser = (_) async {
        opened.complete();
        return true;
      };
      final answer = google();
      await opened.future;
      return answer;
    }

    test('a new person gets an account, and it opens', () async {
      final email = '${const Uuid().v4()}@gmail.invalid';
      await server.googleAnswers(email);
      await device.start();
      expect(await google(), isA<GoogleWorked>());
      await device.ready();
      expect(device.session.email, email);
      expect(device.opened.id, device.session.accountId);
      expect(device.heard.errors, isEmpty);
    });

    test('the email of an account opens that account', () async {
      await device.start();
      expect(await google(), isA<GoogleWorked>());
      await device.ready();
      expect(device.opened.id, me);
      final asked = device.pages.single.queryParameters;
      expect(asked['provider'], 'google');
      expect(asked['prompt'], 'select_account');
      expect(asked['redirect_to'], startsWith('http://127.0.0.1:'));
    });

    test('refused on the page of Google', () async {
      await server.googleAnswers(null);
      await device.start();
      expect(await google(), isA<GoogleCancelled>());
      expect(device.account.state, isA<SignedOut>());
      expect(device.heard.errors, isEmpty);
    });

    test('given up before the code, and a password works after', () async {
      await device.start();
      final answer = await waiting();
      expect(device.account.cancelGoogle(), isTrue);
      expect(await answer, isA<GoogleCancelled>());
      expect(device.account.state, isA<SignedOut>());
      expect(await device.signIn(me), isNull);
      expect(device.heard.errors, isEmpty);
    });

    test('the wait holds up nothing else', () async {
      await device.start();
      final answer = await waiting();
      expect(await device.signIn(me), isNull);
      device.account.cancelGoogle();
      expect(await answer, isA<GoogleCancelled>());
      expect(device.opened.id, me);
    });

    test('given up while the code is taken, nobody stays signed in', () async {
      await device.start();
      device.line.meanwhile = () async => device.account.cancelGoogle();
      expect(await google(), isA<GoogleCancelled>());
      expect(device.account.state, isA<SignedOut>());
      expect(device.session.accountId, isNull);
      expect(device.settings.state.accountId, isNull);
      expect(device.heard.errors, isEmpty);
    });

    test('started again while a given up try takes its code', () async {
      await device.start();
      Future<GoogleAnswer>? second;
      device.line.meanwhile = () async {
        device.account.cancelGoogle();
        final asked = Completer<void>();
        final follow = device.browser;
        device.browser = (address) {
          asked.complete();
          return follow(address);
        };
        second = google();
        // Long enough for a try that does not wait to ask for its page.
        await Future.any([
          asked.future,
          Future<void>.delayed(const Duration(seconds: 1)),
        ]);
      };
      expect(await google(), isA<GoogleCancelled>());
      expect(await second, isA<GoogleWorked>());
      await device.ready();
      expect(device.opened.id, me);
      expect(device.heard.errors, isEmpty);
    });

    test('opening again shows the same page', () async {
      await device.start();
      final answer = await waiting();
      expect(await device.account.openGoogleAgain(), isFalse);
      device.browser = (_) async => true;
      expect(await device.account.openGoogleAgain(), isTrue);
      expect(device.pages.toSet(), hasLength(1));
      expect(device.pages, hasLength(3));
      device.account.cancelGoogle();
      expect(await answer, isA<GoogleCancelled>());
    });

    test('a browser that does not open is our trouble', () async {
      await device.start();
      for (final browser in <Future<bool> Function(Uri)>[
        (_) async => false,
        (_) async => throw StateError('none'),
      ]) {
        device.browser = browser;
        expect(await google(), failed(SignInProblem.unexpected));
      }
      expect(device.account.state, isA<SignedOut>());
      expect(device.heard.errors, hasLength(2));
    });

    test('a code that the server does not take', () async {
      await device.start();
      device.browser = (address) async {
        final back = Uri.parse(address.queryParameters['redirect_to']!);
        await get(back.replace(query: 'code=made-up'));
        return true;
      };
      expect(await google(), isA<GoogleFailed>());
      expect(device.account.state, isA<SignedOut>());
    });

    test('no internet for the code', () async {
      await device.start();
      device.line.cut = true;
      expect(await google(), failed(SignInProblem.offline));
    });
  });

  group('with Google in its window', () {
    late String email;

    setUp(() async {
      email = SigningIn.email(me);
      device.window = () async => SigningIn.googleToken(email);
      await device.start();
    });

    Future<GoogleAnswer> window() => device.account.signInWithGoogleInWindow();

    test('an account that exists opens', () async {
      expect(await window(), isA<GoogleWorked>());
      await device.ready();
      expect(device.opened.id, me);
      expect(device.heard.errors, isEmpty);
    });

    test('a new person gets an account, and it opens', () async {
      email = '${const Uuid().v4()}@gmail.invalid';
      expect(await window(), isA<GoogleWorked>());
      await device.ready();
      expect(device.opened.id, isNot(me));
      expect(device.heard.errors, isEmpty);
    });

    test('says once that an account was chosen, before the server', () async {
      device.line.calls.clear();
      final asked = <List<String>>[];
      final answer = device.account.signInWithGoogleInWindow(
        onChosen: () => asked.add([...device.line.calls]),
      );
      expect(await answer, isA<GoogleWorked>());
      expect(asked, [isNot(contains('token'))]);
      expect(device.line.calls, contains('token'));
    });

    test('a window that was closed or failed chose nothing', () async {
      var chosen = 0;
      for (final window in <AskGoogle>[
        () async => null,
        () async => throw StateError('no'),
      ]) {
        device.window = window;
        await device.account.signInWithGoogleInWindow(onChosen: () => chosen++);
      }
      expect(chosen, 0);
    });

    test('closed by the person', () async {
      device.window = () async => null;
      expect(await window(), isA<GoogleCancelled>());
      expect(device.account.state, isA<SignedOut>());
      expect(device.heard.errors, isEmpty);
    });

    test('a failure of Google\'s package', () async {
      device.window = () async => throw StateError('no');
      expect(await window(), failed(SignInProblem.unexpected));
      expect(device.account.state, isA<SignedOut>());
      expect(device.heard.errors, hasLength(1));
    });

    test('no connection while Google is asked', () async {
      device.window = () async => throw SignInProblem.offline;
      expect(await window(), failed(SignInProblem.offline));
      expect(device.heard.errors, isEmpty);
    });

    test('no connection to the server', () async {
      device.line.cut = true;
      expect(await window(), failed(SignInProblem.offline));
    });

    test('a token that the server refuses', () async {
      device.window = () async => (idToken: 'not a token', nonce: 'x');
      expect(await window(), failed(SignInProblem.unexpected));
      expect(device.account.state, isA<SignedOut>());
    });

    test('a nonce that the token does not carry', () async {
      device.window = () async =>
          SigningIn.googleToken(email, carries: 'another');
      expect(await window(), failed(SignInProblem.unexpected));
      expect(device.account.state, isA<SignedOut>());
    });

    test('two quick presses open one window', () async {
      final closed = Completer<void>();
      device.window = () async {
        await closed.future;
        return null;
      };
      final answers = [window(), window()];
      closed.complete();
      expect(await Future.wait(answers), everyElement(isA<GoogleCancelled>()));
      expect(device.windows, 1);
    });

    test('the open window holds up nothing, and nothing opens over '
        'somebody else', () async {
      final closed = Completer<void>();
      final other = await server.account();
      device.window = () async {
        await closed.future;
        return SigningIn.googleToken(email);
      };
      final answer = window();
      expect(await device.signIn(other), isNull);
      closed.complete();
      expect(await answer, isA<GoogleCancelled>());
      expect(device.opened.id, other);
    });

    test('nothing opens once the app has closed', () async {
      final closed = Completer<void>();
      device.window = () async {
        await closed.future;
        return SigningIn.googleToken(email);
      };
      final account = device.account;
      final answer = window();
      await account.close();
      closed.complete();
      expect(await answer, isA<GoogleCancelled>());
      expect(account.state, isA<SignedOut>());
    });
  });

  test('a new device has nobody signed in', () async {
    await device.start();
    expect(device.account.state, isA<SignedOut>());
    expect(device.heard.errors, isEmpty);
  });

  test('signing in opens the account, here and after a restart', () async {
    await device.start();
    expect(await device.signIn(me), isNull);
    expect(device.opened.id, me);
    await device.opened.settings.setLanguage('en');

    await device.start(offline: true);
    expect(device.opened.id, me);
    expect(await device.opened.settings.language.first, 'en');
    expect(device.heard.errors, isEmpty);
  });

  test('opening an account is remembered, also after signing out', () async {
    await device.start();
    expect(device.settings.state.signedInBefore, isFalse);
    await device.signIn(me, password: 'wrong');
    expect(device.settings.state.signedInBefore, isFalse);
    await device.signIn(me);
    expect(device.settings.state.signedInBefore, isTrue);
    await device.account.signOut();
    expect(device.settings.state.signedInBefore, isTrue);
  });

  test('the state says whether an account was open here', () async {
    SignedOut out() => device.account.state as SignedOut;
    await device.start();
    expect(out().usedBefore, isFalse);
    expect(out().byServer, isFalse);
    await device.signIn(me);
    await device.account.signOut();
    expect(out().usedBefore, isTrue);
    expect(out().byServer, isFalse);
    await device.start();
    expect(out().usedBefore, isTrue);
    expect(out().byServer, isFalse);
  });

  test('a language chosen signed out stays on the device', () async {
    final other = TestDevice(server, me);
    await AccountSettingsStore(other.db, me).setLanguage('ar');
    await other.sync.run();

    await device.start();
    await device.account.chooseLanguage('en');
    expect(device.settings.state.language, 'en');
    expect(await server.admin(languageOf(me)), [
      {'language': 'ar'},
    ]);

    await device.signIn(me);
    expect(device.settings.state.language, 'ar');
    expect(await device.opened.settings.language.first, 'ar');
    expect(device.heard.errors, isEmpty);
  });

  test('a language chosen signed in is the one of the account', () async {
    await device.start();
    await device.signIn(me);
    await device.account.chooseLanguage('en');
    expect(device.settings.state.language, 'en');
    expect(await device.opened.settings.language.first, 'en');
    await device.opened.sync.tryNow();
    expect(await server.admin(languageOf(me)), [
      {'language': 'en'},
    ]);

    await device.start(offline: true);
    expect(device.settings.state.language, 'en');
    expect(await device.opened.settings.language.first, 'en');
    expect(device.heard.errors, isEmpty);
  });

  test('signing in says why it did not work', () async {
    await device.start();
    expect(await device.signIn(me, password: 'wrong'), SignInProblem.wrong);
    device.line.cut = true;
    expect(await device.signIn(me), SignInProblem.offline);
    expect(device.account.state, isA<SignedOut>());
    expect(device.heard.errors, isEmpty);
  });

  test('two presses open the account once', () async {
    await device.start();
    final answers = await Future.wait([device.signIn(me), device.signIn(me)]);
    expect(answers, [null, null]);
    expect(await device.opened.settings.language.first, isNull);
    expect(device.heard.errors, isEmpty);
  });

  test('what was not sent before signing out goes out later', () async {
    await device.start();
    await device.signIn(me);
    await device.opened.sync.tryNow();
    device.line.cut = true;
    await device.opened.settings.setLanguage('en');
    await device.account.signOut();
    expect(device.account.state, isA<SignedOut>());
    expect(device.settings.state.accountId, isNull);
    expect(device.session.accountId, isNull);

    await device.start();
    expect(device.account.state, isA<SignedOut>());
    await device.signIn(me);
    await device.opened.sync.tryNow();
    expect(await server.admin(languageOf(me)), [
      {'language': 'en'},
    ]);
  });

  test('the other account of the same device sees nothing', () async {
    final other = await server.account();
    await device.start();
    await device.signIn(me);
    await device.opened.settings.setLanguage('en');
    await device.settings.stream.firstWhere((s) => s.language == 'en');
    final mine = device.db;

    // Without signing out first, as after a session that has ended.
    expect(await device.signIn(other), isNull);
    expect(device.opened.id, other);
    // An account without a language takes the one that was used here.
    expect(await device.opened.settings.language.first, 'en');
    expect(device.settings.state.language, 'en');
    await expectLater(
      mine.customSelect('select 1').get(),
      throwsA(isA<StateError>()),
    );

    await device.account.signOut();
    await device.signIn(me);
    expect(await device.opened.settings.language.first, 'en');
  });

  test('another account that signs in during a round takes nothing', () async {
    final other = await server.account();
    final device = AccountDevice(server, build: NotesDatabase.new);
    await device.start();
    await device.signIn(me);
    await device.opened.sync.tryNow();
    final db = device.opened.db as NotesDatabase;
    final shared = const Uuid().v4();
    await db
        .into(db.notes)
        .insert(
          NotesCompanion.insert(
            title: const Value('mine'),
            scopeId: Value(shared),
          ),
        );
    // The moment before the first account is closed.
    device.line.meanwhile = () => device.session.signIn(
      email: SigningIn.email(other),
      password: SigningIn.password,
    );
    await device.opened.sync.tryNow();
    expect(device.session.accountId, other);
    expect((await db.select(db.notes).getSingle()).title, 'mine');
    final scopes = await db.select(db.syncScopes).get();
    expect(scopes.map((s) => s.id), contains(shared));
    expect(scopes.map((s) => s.id), isNot(contains(other)));
  });

  test('the language of the account is the language of the app', () async {
    await device.start();
    await device.signIn(me);
    await device.opened.settings.setLanguage('en');
    await device.settings.stream.firstWhere((s) => s.language == 'en');

    await device.account.signOut();
    expect(device.settings.state.language, 'en');
    await device.start();
    expect(device.settings.state.language, 'en');
  });

  test('the language of the other device comes, its theme does not', () async {
    final other = TestDevice(server, me);
    await AccountSettingsStore(other.db, me).setLanguage('ar');
    await other.sync.run();

    await device.start();
    await device.settings.change((s) => s.copyWith(theme: ThemeMode.dark));
    await device.signIn(me);
    expect(device.settings.state.language, 'ar');
    await device.opened.settings.setLanguage('en');
    await device.opened.sync.tryNow();
    await other.sync.run();
    expect(await AccountSettingsStore(other.db, me).language.first, 'en');
    expect(device.settings.state.theme, ThemeMode.dark);
    expect(
      await server.admin(
        'select kind, data from public.records '
        "where scope_id = '$me'",
      ),
      [
        {
          'kind': 'account_settings',
          'data': {'value': 'en', 'deleted': 0},
        },
      ],
    );
  });

  test('signing out ends the session of this device only', () async {
    await device.start();
    await device.signIn(me);
    final before = await server.sessionsOf(me);
    final other = SupabaseClient(
      server.environment.serverUrl,
      server.environment.serverKey,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(other.dispose);
    await other.auth.signInWithPassword(
      email: SigningIn.email(me),
      password: SigningIn.password,
    );
    expect(await server.sessionsOf(me), before + 1);
    await device.account.signOut();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(await server.sessionsOf(me), before);
    await other.auth.refreshSession();
  });

  test('a file that does not open now can be tried again', () async {
    await device.start();
    await device.signIn(me);
    await device.opened.settings.setLanguage('en');
    await device.close();

    // A folder cannot be opened as a file.
    final file = File(p.join(device.folder.path, '$me.db'));
    final aside = file.renameSync('${file.path}.aside');
    final wall = Directory(file.path)..createSync();
    await device.start();
    expect(device.account.state, isA<AccountFailed>());
    expect(device.heard.errors, hasLength(1));

    wall.deleteSync();
    aside.renameSync(file.path);
    await device.account.open();
    expect(await device.opened.settings.language.first, 'en');
  });

  test('a session without an account is dropped', () async {
    await device.start();
    await device.session.signIn(
      email: SigningIn.email(me),
      password: SigningIn.password,
    );
    await pumpEventQueue();
    expect(device.secrets.kept.keys, contains('session'));

    // The app was closed before the account opened.
    await device.start();
    await pumpEventQueue();
    expect(device.account.state, isA<SignedOut>());
    expect(device.session.accountId, isNull);
    expect(device.secrets.kept.keys, isNot(contains('session')));
  });

  const password = 'a good password';
  String newEmail() => '${const Uuid().v4()}@people.test';
  final myEmail = SigningIn.email;

  Future<String> code(String email, [CodeKind kind = CodeKind.confirm]) =>
      server.latestCode(email, kind);

  Future<void> aMinuteLater() async {
    await server.letTheMinutePass();
    device.now = device.now.add(SentCodes.wait);
  }

  Future<SignInProblem?> create(String email, [String secret = password]) =>
      device.account.createAccount(email: email, password: secret);

  Future<SignInProblem?> confirm(
    String email,
    String code, [
    String secret = password,
  ]) => device.account.confirmEmail(email: email, code: code, password: secret);

  Future<SignInProblem?> signInWith(String email, String secret) =>
      device.account.signIn(email: email, password: secret);

  /// Another device, signed in to [email] on the same server.
  Future<SupabaseClient> otherDevice(String email, String secret) async {
    final other = SupabaseClient(
      server.environment.serverUrl,
      server.environment.serverKey,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(other.dispose);
    await other.auth.signInWithPassword(email: email, password: secret);
    return other;
  }

  /// Asks for the code of a forgotten password and types it in.
  Future<void> recover(String email) async {
    expect(await device.account.sendCode(CodeKind.recover, email), isNull);
    expect(
      await device.account.confirmRecovery(
        email: email,
        code: await code(email, CodeKind.recover),
      ),
      isNull,
    );
  }

  /// Cuts the line right after the server has answered to [call].
  void cutAfter(String call) => device.line.onAnswer = () {
    if (device.line.calls.last == call) device.line.cut = true;
  };

  void mend() {
    device.line
      ..onAnswer = null
      ..cut = false;
  }

  test('a new account opens after its code', () async {
    final email = newEmail();
    await device.start();
    expect(await create(email), isNull);
    expect(device.account.state, isA<SignedOut>());

    expect(await confirm(email, await code(email)), isNull);
    await device.ready();
    expect(device.opened.id, device.session.accountId);
    expect(device.settings.state.accountId, device.opened.id);

    await device.account.signOut();
    expect(await signInWith(email, password), isNull);
    expect(device.heard.errors, isEmpty);
  });

  test('the password of a stranger who came first stops working', () async {
    final email = newEmail();
    await device.start();
    await create(email, 'the stranger');
    await aMinuteLater();
    expect(await create(email), isNull);
    expect(await confirm(email, await code(email)), isNull);
    await device.account.signOut();

    expect(await signInWith(email, 'the stranger'), SignInProblem.wrong);
    expect(await signInWith(email, password), isNull);
  });

  test('a password that was not saved is saved without the code', () async {
    final email = newEmail();
    await device.start();
    await create(email);
    final sent = await code(email);
    cutAfter('verify');
    expect(await confirm(email, sent), SignInProblem.offline);
    expect(device.account.state, isA<SignedOut>());

    mend();
    expect(await confirm(email, sent), isNull);
    await device.ready();
    expect(device.opened.id, device.session.accountId);
    expect(device.line.calls.where((c) => c == 'verify'), hasLength(1));
    expect(device.heard.errors, isEmpty);
  });

  test('a taken email is told, however the server says it', () async {
    await device.start();
    expect(await create(myEmail(me)), SignInProblem.emailTaken);
    await server.hideTakenEmails(true);
    addTearDown(() => server.hideTakenEmails(false));
    expect(await create(myEmail(me)), SignInProblem.emailTaken);
    expect(device.account.state, isA<SignedOut>());
    expect(device.heard.errors, isEmpty);
  });

  test('an account that was not confirmed gets a new code', () async {
    final email = newEmail();
    await device.start();
    await create(email);
    await device.start();
    expect(await signInWith(email, password), SignInProblem.notConfirmed);

    await aMinuteLater();
    expect(await device.account.sendCode(CodeKind.confirm, email), isNull);
    expect(await server.codesSentTo(email, CodeKind.confirm), 2);
    expect(await confirm(email, await code(email)), isNull);
    await device.ready();
  });

  test('a wrong code is told, and an old one', () async {
    final email = newEmail();
    await device.start();
    await create(email);
    expect(await confirm(email, 'nothing'), SignInProblem.wrongCode);
    device.now = device.now.add(SentCodes.lasts + SentCodes.wait);
    expect(await confirm(email, 'nothing'), SignInProblem.oldCode);
    expect(device.account.state, isA<SignedOut>());
    expect(device.heard.errors, isEmpty);
  });

  test('a leaked password asks nothing of our server', () async {
    device.leaked.add(password);
    await device.start();
    expect(await create(newEmail()), SignInProblem.leakedPassword);
    expect(device.line.calls, isEmpty);
    expect(device.heard.errors, isEmpty);
  });

  test('a password that the server finds weak is told', () async {
    await device.start();
    expect(await create(newEmail(), 'short'), SignInProblem.weakPassword);
    expect(device.heard.errors, isEmpty);
  });

  /// What the real server says to more than 72 bytes. The local one takes any
  /// length.
  void refuseAsTooLong(String call) =>
      device.line.strange = (request) => request.url.pathSegments.last == call
      ? Response(
          '{"code":"validation_failed",'
          '"message":"Password cannot be longer than 72 characters"}',
          400,
          headers: {'x-supabase-api-version': '2024-01-01'},
          request: request,
        )
      : null;

  test('a password that is too long is told', () async {
    await device.start();
    refuseAsTooLong('signup');
    expect(
      await create(newEmail(), '${'a' * 71}1#'),
      SignInProblem.longPassword,
    );

    device.line.strange = null;
    await recover(myEmail(me));
    refuseAsTooLong('user');
    expect(
      await device.account.chooseNewPassword('${'a' * 71}1#'),
      SignInProblem.longPassword,
    );
    expect(device.account.state, isA<SignedOut>());
    expect(device.heard.errors, isEmpty);
  });

  /// The rest of the server's minute, 18 seconds after the email. The test
  /// itself may take a second or two of it.
  final rest = allOf(
    greaterThanOrEqualTo(const Duration(seconds: 39)),
    lessThanOrEqualTo(const Duration(seconds: 42)),
  );

  test('a new account after a restart waits for the rest', () async {
    final email = newEmail();
    await device.start();
    await create(email);
    // A restarted app does not know of the minute.
    await device.start();
    await server.letPass(const Duration(seconds: 18));
    expect(await create(email), isNull);
    expect(device.account.codes.untilNext(CodeKind.confirm, email), rest);
    expect(await server.codesSentTo(email, CodeKind.confirm), 1);
    expect(device.heard.errors, isEmpty);
  });

  test('a forgotten password after a restart does the same', () async {
    final email = myEmail(me);
    await device.start();
    await device.account.sendCode(CodeKind.recover, email);
    await device.start();
    await server.letPass(const Duration(seconds: 18));
    expect(await device.account.sendCode(CodeKind.recover, email), isNull);
    expect(device.account.codes.untilNext(CodeKind.recover, email), rest);
    expect(await server.codesSentTo(email, CodeKind.recover), 1);
    // The same for an email without an account.
    expect(await device.account.sendCode(CodeKind.recover, newEmail()), isNull);
    expect(device.heard.errors, isEmpty);
  });

  test('the limit of the hour is told', () async {
    final email = newEmail();
    await server.spendEmails(true);
    addTearDown(() => server.spendEmails(false));
    await device.start();
    expect(await create(email), SignInProblem.tooMany);
    expect(
      device.account.codes.untilNext(CodeKind.confirm, email),
      Duration.zero,
    );
    expect(device.heard.errors, isEmpty);
  });

  test('a code waits until the password of its account is saved', () async {
    final email = newEmail();
    await device.start();
    await create(email);
    final sent = await code(email);
    cutAfter('verify');
    expect(await confirm(email, sent), SignInProblem.offline);
    expect(
      device.account.codes.untilNext(CodeKind.confirm, email),
      SentCodes.wait,
    );

    mend();
    expect(await confirm(email, sent), isNull);
    await device.ready();
    expect(
      device.account.codes.untilNext(CodeKind.confirm, email),
      Duration.zero,
    );
  });

  test('without internet the screens are told so', () async {
    final email = newEmail();
    await device.start();
    device.line.cut = true;
    expect(await create(email), SignInProblem.offline);
    expect(
      await device.account.sendCode(CodeKind.recover, email),
      SignInProblem.offline,
    );
    expect(await confirm(email, '123456'), SignInProblem.offline);
    expect(
      device.account.codes.untilNext(CodeKind.confirm, email),
      Duration.zero,
    );
    expect(device.heard.errors, isEmpty);
  });

  test('within the minute nothing more is sent', () async {
    final email = newEmail();
    await device.start();
    await create(email);
    expect(await create(' ${email.toUpperCase()}'), isNull);
    expect(await device.account.sendCode(CodeKind.confirm, email), isNull);
    expect(await server.codesSentTo(email, CodeKind.confirm), 1);
    expect(
      device.account.codes.untilNext(CodeKind.confirm, email),
      SentCodes.wait,
    );
  });

  test('a code that was used is not waited for', () async {
    final email = newEmail();
    await device.start();
    await create(email);
    await confirm(email, await code(email));
    await device.account.signOut();
    expect(await create(email), SignInProblem.emailTaken);
  });

  test('a forgotten password does not tell who has an account', () async {
    await device.start();
    expect(await device.account.sendCode(CodeKind.recover, newEmail()), isNull);
  });

  test('the account stays closed until the new password', () async {
    await device.start();
    await recover(myEmail(me));
    expect(device.account.state, isA<SignedOut>());
    expect(device.settings.state.accountId, isNull);

    expect(await device.account.chooseNewPassword(password), isNull);
    await device.ready();
    expect(device.opened.id, me);
    await device.account.signOut();
    expect(await signInWith(myEmail(me), password), isNull);
    expect(device.heard.errors, isEmpty);
  });

  test('a new password ends the other sessions only', () async {
    final other = await otherDevice(myEmail(me), SigningIn.password);
    final before = await server.sessionsOf(me);
    expect(before, 1);
    await device.start();
    await recover(myEmail(me));
    expect(await device.account.chooseNewPassword(password), isNull);

    expect(await server.sessionsOf(me), 1);
    await expectLater(
      other.auth.refreshSession(),
      throwsA(isA<AuthException>()),
    );
    await device.session.renew();
  });

  test('the old password as the new one still ends the others', () async {
    final email = newEmail();
    await device.start();
    await create(email);
    await confirm(email, await code(email));
    await device.ready();
    final id = device.opened.id;
    await device.account.signOut();
    final other = await otherDevice(email, password);

    await recover(email);
    expect(await device.account.chooseNewPassword(password), isNull);
    expect(device.opened.id, id);
    await expectLater(
      other.auth.refreshSession(),
      throwsA(isA<AuthException>()),
    );
    expect(device.heard.errors, isEmpty);
  });

  test('a new password that did not get through can be tried again', () async {
    await device.start();
    await recover(myEmail(me));
    cutAfter('user');
    expect(
      await device.account.chooseNewPassword(password),
      SignInProblem.offline,
    );
    expect(device.account.state, isA<SignedOut>());

    mend();
    expect(await device.account.chooseNewPassword(password), isNull);
    await device.ready();
    expect(device.opened.id, me);
  });

  test('a recovery that another device ended starts over', () async {
    final email = myEmail(me);
    await device.start();
    await recover(email);
    await aMinuteLater();

    final other = SupabaseClient(
      server.environment.serverUrl,
      server.environment.serverKey,
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
    );
    addTearDown(other.dispose);
    await other.auth.resetPasswordForEmail(email);
    await other.auth.verifyOTP(
      type: OtpType.recovery,
      email: email,
      token: await code(email, CodeKind.recover),
    );
    await other.auth.updateUser(UserAttributes(password: 'the other one'));
    await other.auth.signOut(scope: SignOutScope.others);

    expect(
      await device.account.chooseNewPassword(password),
      SignInProblem.wrongCode,
    );
    expect(device.session.accountId, isNull);
    expect(device.account.state, isA<SignedOut>());
    expect(await server.sessionsOf(me), 1);
    expect(device.heard.errors, isEmpty);
  });

  test('closing the app in a recovery leaves nobody signed in', () async {
    await device.start();
    await recover(myEmail(me));
    await pumpEventQueue();

    await device.start();
    await pumpEventQueue();
    expect(device.account.state, isA<SignedOut>());
    expect(device.session.accountId, isNull);
    expect(
      await device.account.chooseNewPassword(password),
      SignInProblem.wrongCode,
    );
  });

  test('leaving a recovery signs this device out', () async {
    await device.start();
    await recover(myEmail(me));
    await device.account.leaveRecovery();
    expect(device.session.accountId, isNull);
    expect(
      await device.account.chooseNewPassword(password),
      SignInProblem.wrongCode,
    );
    expect(device.account.state, isA<SignedOut>());
    expect(device.heard.errors, isEmpty);
  });

  test('the file closes after its places, with what they wrote', () async {
    await device.start();
    await device.signIn(me);
    final account = device.opened..entered();
    final db = device.db;
    var closed = false;
    unawaited(device.account.signOut().then((_) => closed = true));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(device.account.state, isA<SignedOut>());
    expect(closed, isFalse);

    final last = db.transaction(() async {
      await account.settings.setLanguage('ar');
      await db.customSelect('select 1').get();
      await account.settings.setLanguage('en');
    });
    account.left();
    await last;
    await pumpEventQueue();
    await device.signIn(me);
    expect(await device.opened.settings.language.first, 'en');
  });

  group('one mailbox of Gmail', () {
    late String dotted, plain, other;

    setUp(() async {
      final name = const Uuid().v4().substring(0, 8);
      dotted = 'ahmed.$name@gmail.com';
      plain = 'ahmed$name@gmail.com';
      other = ' A.hmed$name@Gmail.com ';
      await device.start();
    });

    /// Makes an account that opens, and signs out of it.
    Future<String> made(String email) async {
      expect(await create(email), isNull);
      expect(await confirm(email, await code(plainEmail(email))), isNull);
      await device.ready();
      final id = device.opened.id;
      await device.account.signOut();
      return id;
    }

    /// Signs in with Google, and answers with the id of the account.
    Future<String> withGoogle(String email) async {
      await server.googleAnswers(email);
      expect(await google(), isA<GoogleWorked>());
      await device.ready();
      final id = device.opened.id;
      await device.account.signOut();
      return id;
    }

    test('made with dots, Google without them opens it', () async {
      final id = await made(dotted);
      expect(await withGoogle(plain), id);
      expect(device.heard.errors, isEmpty);
    });

    test('made without dots, Google with them opens it', () async {
      final id = await made(plain);
      expect(await withGoogle(dotted), id);
      expect(await withGoogle(dotted), id);
      expect(await signInWith(plain, password), isNull);
      expect(device.heard.errors, isEmpty);
    });

    test('after Google, the email is taken in every spelling', () async {
      await withGoogle(dotted);
      expect(await create(dotted), SignInProblem.emailTaken);
      expect(await create(plain), SignInProblem.emailTaken);
      expect(device.heard.errors, isEmpty);
    });

    test('the password works in another spelling', () async {
      final id = await made(dotted);
      expect(await signInWith(other, password), isNull);
      await device.ready();
      expect(device.opened.id, id);
    });

    test('the codes work in another spelling', () async {
      expect(await create(dotted), isNull);
      expect(await confirm(other, await code(plain)), isNull);
      await device.ready();
      final id = device.opened.id;
      await device.account.signOut();

      await aMinuteLater();
      expect(await device.account.sendCode(CodeKind.recover, other), isNull);
      expect(
        await device.account.confirmRecovery(
          email: dotted,
          code: await code(plain, CodeKind.recover),
        ),
        isNull,
      );
      expect(await device.account.chooseNewPassword('${password}2'), isNull);
      await device.ready();
      expect(device.opened.id, id);
      expect(device.heard.errors, isEmpty);
    });

    test('the wait for a code is one for every spelling', () async {
      await create(dotted);
      expect(await create(plain), isNull);
      expect(await device.account.sendCode(CodeKind.confirm, other), isNull);
      expect(await server.codesSentTo(plain, CodeKind.confirm), 1);
      expect(
        device.account.codes.untilNext(CodeKind.confirm, plain),
        SentCodes.wait,
      );
    });

    test('at another domain the dots make two accounts', () async {
      final name = const Uuid().v4();
      final first = await made('a.$name@people.test');
      expect(await made('a$name@people.test'), isNot(first));
    });

    test('Google takes over an account that was never confirmed', () async {
      await create(plain, 'the stranger 1#');
      final id =
          (await server.admin(
                "select id::text as id from auth.users where email = '$plain'",
              )).single['id']
              as String;
      expect(await withGoogle(dotted), id);
      expect(await signInWith(plain, 'the stranger 1#'), SignInProblem.wrong);
    });
  });
}

String languageOf(String account) =>
    "select data ->> 'value' as language from public.records "
    "where scope_id = '$account' and kind = 'account_settings'";
