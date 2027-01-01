import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show Response;
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthClientOptions, SupabaseClient, UserAttributes;

import '../../support/account_device.dart';
import '../../support/test_server.dart';

/// A device that the server signed out closes, and only that one.
void main() {
  late LocalServer server;
  late AccountDevice device;
  late String me;

  setUpAll(() async => server = await LocalServer.start());
  tearDownAll(() => server.stop());
  setUp(() async {
    me = await server.account();
    device = AccountDevice(server);
    await device.start();
    expect(await device.signIn(me), isNull);
    await device.opened.sync.tryNow();
  });

  Future<void> expectOut() async {
    await device.out();
    await pumpEventQueue();
    expect(device.settings.state.accountId, isNull);
    expect(device.settings.state.endedByServer, isTrue);
    expect(device.session.accountId, isNull);
    expect(device.secrets.kept.keys, isNot(contains('session')));
    expect(device.secrets.kept.keys, contains('file-key-$me'));
    expect(device.heard.errors, isEmpty);
  }

  void expectOpen() {
    expect(device.account.state, isA<Onboarding>());
    expect(device.settings.state.endedByServer, isFalse);
    expect(device.session.accountId, me);
  }

  test('told while online, it is out within moments', () async {
    await server.forget(me);
    device.tellSessionEnded();
    await expectOut();
  });

  test('told while its session lives, it stays and has asked', () async {
    device.line.calls.clear();
    device.tellSessionEnded();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(device.line.calls, contains('sync_pull'));
    expectOpen();
  });

  test('not told, it is out at its next request', () async {
    await server.forget(me);
    expectOpen();
    await device.opened.sync.tryNow();
    await expectOut();
  });

  test('a pass that is over too, at the refusal of the renewal', () async {
    await server.expire(me);
    await server.forget(me);
    await device.opened.sync.tryNow();
    await expectOut();
    expect(device.line.calls, contains('token'));
  });

  test('offline it stays open and works, and what waits goes later', () async {
    device.line.cut = true;
    await server.forget(me);
    await device.opened.sync.tryNow();
    await device.opened.settings.setLanguage('en');
    expect(device.opened.sync.state.stage, SyncStage.waiting);
    expectOpen();

    device.line.cut = false;
    await device.opened.sync.tryNow();
    await expectOut();

    await device.signIn(me);
    expect(device.settings.state.endedByServer, isFalse);
    await device.opened.sync.tryNow();
    expect(device.opened.sync.state, (stage: SyncStage.upToDate, unsent: 0));
    expect(
      await server.admin(
        "select data ->> 'value' as language from public.records "
        "where scope_id = '$me' and kind = 'account_settings'",
      ),
      [
        {'language': 'en'},
      ],
    );
  });

  final strange = {
    'a page that wants a sign-in': Response('<html>', 401),
    'a page that forbids': Response('<html>', 403),
    'a 401 without our code': Response('{"message":"no"}', 401),
    'a 403 without our code': Response('{"message":"no"}', 403),
    'our code with other words': Response(
      '{"code":"PT401","message":"no"}',
      401,
    ),
    'our words with another code': Response(
      '{"code":"401","message":"session_ended"}',
      401,
    ),
    'a page that answers well': Response('<html>', 200),
    'a redirect': Response('', 302, headers: {'location': '/portal'}),
    'a server that fails': Response('<html>', 500),
    'a gateway that waited': Response('', 504),
  };
  for (final MapEntry(key: what, value: answer) in strange.entries) {
    test('$what does not close it', () async {
      device.line.strange = (_) => answer;
      await device.opened.sync.tryNow();
      await pumpEventQueue();
      expectOpen();
      expect(device.secrets.kept.keys, contains('session'));

      device.line.strange = null;
      await device.opened.sync.tryNow();
      expect(device.opened.sync.state.stage, SyncStage.upToDate);
    }, timeout: const Timeout(Duration(minutes: 1)));
  }

  for (final what in [
    'a page that forbids',
    'a 401 without our code',
    'a redirect',
  ]) {
    test('a renewal answered by $what keeps the session', () async {
      device.line.strange = (_) => strange[what];
      await expectLater(device.session.renew(), throwsA(anything));
      await pumpEventQueue();
      expectOpen();
      expect(device.secrets.kept.keys, contains('session'));

      device.line.strange = null;
      await device.session.renew();
      expectOpen();
    }, timeout: const Timeout(Duration(minutes: 1)));
  }

  /// Another device that changes the password of the account.
  Future<void> changeElsewhere(String password) async {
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
    await other.auth.updateUser(UserAttributes(password: password));
    expect(await server.sessionsOf(me), 1);
  }

  test('a new password on another device closes this one', () async {
    await changeElsewhere('a good password');
    await device.opened.sync.tryNow();
    await expectOut();
  });

  test('a new password here closes the other, and not this one', () async {
    await device.account.signOut();
    final other = await server.signInDevice(me);
    final email = SigningIn.email(me);
    await device.account.sendCode(CodeKind.recover, email);
    await device.account.confirmRecovery(
      email: email,
      code: await server.latestCode(email, CodeKind.recover),
    );
    expect(await device.account.chooseNewPassword('a good password'), isNull);
    await device.ready();
    await device.opened.sync.tryNow();
    expectOpen();
    await expectLater(
      other.client.rpc<Object?>(
        'sync_pull',
        params: {'account': me, 'cursors': <String, int>{}},
      ),
      throwsA(anything),
    );
  });

  test('closed in the middle, the next start finishes it', () async {
    // The session is gone from the secrets, and the account still set.
    await pumpEventQueue();
    await device.close();
    device.secrets.kept.remove('session');
    await device.start(offline: true);
    await expectOut();
  });

  test('secrets that do not answer close nothing', () async {
    device.secrets.unreadable.add('session');
    await device.start();
    expect(device.opened.id, me);
    expect(device.settings.state.endedByServer, isFalse);
    expect(device.opened.sync.state.stage, SyncStage.signInAgain);
  });

  test('ended while the app was closed, it is out after the start', () async {
    await device.close();
    await server.forget(me);
    await device.start();
    await expectOut();
  });

  Future<void> speakEnglish() async {
    await device.opened.settings.setLanguage('en');
    await device.settings.stream.firstWhere((s) => s.language == 'en');
    await device.opened.sync.tryNow();
  }

  test('signed out by the server, the language stays', () async {
    await speakEnglish();
    await server.forget(me);
    device.tellSessionEnded();
    await expectOut();
    expect(device.settings.state.language, 'en');
  });

  test('also when it was signed out while the app was closed', () async {
    await speakEnglish();
    await pumpEventQueue();
    await device.close();
    // The app was closed in the middle of being signed out.
    device.secrets.kept.remove('session');
    await device.start(offline: true);
    await expectOut();
    expect(device.settings.state.language, 'en');
  });

  test('the word stays over restarts until somebody enters', () async {
    await server.forget(me);
    await device.opened.sync.tryNow();
    await expectOut();
    await device.start();
    expect(device.account.state, isA<SignedOut>());
    expect(device.settings.state.endedByServer, isTrue);

    await device.signIn(me);
    expect(device.settings.state.endedByServer, isFalse);
    await device.account.signOut();
    expect(device.settings.state.endedByServer, isFalse);
    await device.start();
    expect(device.settings.state.endedByServer, isFalse);
  });

  /// What the state says to whoever signs in next.
  void expectSignedOut({required bool byServer, required bool usedBefore}) {
    final state = device.account.state as SignedOut;
    expect(state.byServer, byServer, reason: 'byServer');
    expect(state.usedBefore, usedBefore, reason: 'usedBefore');
  }

  test('the state says that the server signed it out, also later', () async {
    await server.forget(me);
    await device.opened.sync.tryNow();
    await expectOut();
    expectSignedOut(byServer: true, usedBefore: true);
    await device.start();
    expectSignedOut(byServer: true, usedBefore: true);

    await device.signIn(me);
    await device.account.signOut();
    expectSignedOut(byServer: false, usedBefore: true);
  });

  test('the state says so when it ended while the app was closed', () async {
    await device.close();
    await server.forget(me);
    await device.start();
    await expectOut();
    expectSignedOut(byServer: true, usedBefore: true);
  });

  test('a recovery that is left says nothing', () async {
    await device.account.signOut();
    final email = SigningIn.email(me);
    await device.account.sendCode(CodeKind.recover, email);
    await device.account.confirmRecovery(
      email: email,
      code: await server.latestCode(email, CodeKind.recover),
    );
    await device.account.leaveRecovery();
    await pumpEventQueue();
    expect(device.settings.state.endedByServer, isFalse);
  });

  test('it closes also while the account is getting ready', () async {
    await device.account.signOut();
    final other = await server.account();
    device.line.strange = (request) =>
        request.url.path.contains('/rpc/') ? Response('', 503) : null;
    await device.enter(other);
    expect(device.account.state, isA<GettingReady>());

    await server.forget(other);
    device.line.strange = null;
    await device.waiting.sync.tryNow();
    await device.out();
    expect(device.settings.state.endedByServer, isTrue);
  });
}
