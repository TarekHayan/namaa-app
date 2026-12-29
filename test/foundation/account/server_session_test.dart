import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/foundation/account/server_session.dart';
import 'package:namaa/foundation/database/secret_store.dart';
import 'package:namaa/foundation/failure.dart';
import 'package:namaa/foundation/sync/sync_server.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/account_device.dart';
import '../../support/test_server.dart';

/// The place for secrets of a device where nothing works.
class _NoSecrets implements SecretStore {
  @override
  Future<String?> read(String name) => throw StateError('no secrets');

  @override
  Future<void> write(String name, String value) => read(name);

  @override
  Future<void> delete(String name) => read(name);
}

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

  int renewals() => device.line.calls.where((call) => call == 'token').length;

  test('the session is taken up without internet', () async {
    await device.start(offline: true);
    expect(device.session.accountId, me);
  });

  test('the session is kept among the secrets only', () async {
    await pumpEventQueue();
    expect(device.secrets.kept.keys, containsAll(['session', 'file-key-$me']));
    final settings = await SharedPreferencesAsync().getAll();
    expect('$settings', isNot(contains('token')));
  });

  test('a busy server does not cost the session', () async {
    await server.beBusy(100);
    addTearDown(() => server.beBusy(0));
    await expectLater(
      device.session.renew(),
      throwsA(predicate((e) => Failure.of(e!) == Failure.offline)),
    );
    expect(device.session.accountId, me);

    await server.beBusy(0);
    await device.session.renew();
    expect(device.session.accountId, me);
  });

  test('a session that the server calls old is renewed for real', () async {
    await device.session.renew();
    await server.expire(me);
    final asking = SyncServer(await device.session.start(), me);
    await expectLater(
      asking.pull({}),
      throwsA(predicate((e) => Failure.of(e!) == Failure.signInAgain)),
    );
    await device.session.renew();
    await asking.pull({});
  });

  test('the device hears of a session that has ended', () async {
    var ends = 0;
    device.session.endedByServer.listen((_) => ends++);
    await server.forget(me);
    final heard = device.session.changes.firstWhere(
      (_) => device.session.accountId == null,
    );
    await expectLater(
      device.session.renew(),
      throwsA(predicate((e) => Failure.of(e!) == Failure.signInAgain)),
    );
    await heard;
    await pumpEventQueue();
    expect(ends, 1);
    expect(device.session.isGone, isTrue);
  });

  test('a device whose clock is ahead is not renewed all the time', () async {
    await server.setDevicesAhead(const Duration(days: 2));
    addTearDown(() => server.setDevicesAhead(Duration.zero));
    await device.start();
    for (var i = 0; i < 5; i++) {
      await device.opened.sync.tryNow();
    }
    await device.session.renew();
    final before = renewals();
    for (var i = 0; i < 5; i++) {
      await device.opened.sync.tryNow();
    }
    expect(renewals(), before);
    expect(device.session.accountId, me);
    expect(device.heard.errors, isEmpty);
  });

  test('without a place for secrets the session lasts until the end', () async {
    await device.close();
    final session = ServerSession(
      server.environment,
      _NoSecrets(),
      device.heard,
    );
    await session.start();
    expect(session.accountId, isNull);
    await session.signIn(
      email: SigningIn.email(me),
      password: SigningIn.password,
    );
    expect(session.accountId, me);
    await session.signOut();
    expect(session.accountId, isNull);
    expect(device.heard.errors, isNotEmpty);
  });
}
