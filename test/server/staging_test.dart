import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/foundation/account/server_session.dart';
import 'package:namaa/foundation/failure.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';
import 'package:namaa/foundation/sync/sync_server.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../support/heard_errors.dart';
import '../support/memory_secrets.dart';
import '../support/notes_database.drift.dart';
import '../support/staging_server.dart';
import '../support/test_device.dart';
import '../support/test_server.dart';
import 'server_rules.dart';

/// What only the real server can show. It takes some minutes and needs
/// internet, so it runs when it is asked for:
/// `NAMAA_STAGING=1 flutter test test/server/staging_test.dart`
void main() {
  if (Platform.environment['NAMAA_STAGING'] != '1') {
    test('the trial server', () {}, skip: 'Asked for with NAMAA_STAGING=1');
    return;
  }

  late StagingServer server;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The binding would answer every request by itself.
    HttpOverrides.global = null;
    server = await StagingServer.start();
  });
  tearDownAll(() => server.stop());

  group('the rules', () => serverRules(() => server));

  group('at the same moment', () {
    test('no change is lost and no version is skipped', () async {
      final me = await server.account(), friend = await server.account();
      final scopes = [const Uuid().v4(), const Uuid().v4()];
      final notes = [for (var i = 0; i < 4; i++) const Uuid().v4()];
      final mine = server.client(me), friends = server.client(friend);
      await push(mine, [
        for (final (i, note) in notes.indexed)
          {
            'scope': scopes[i % 2],
            'kind': 'notes',
            'id': note,
            'base': 100,
            'fields': {'title': '', 'body': ''},
          },
      ], newScopes: scopes);
      for (final scope in scopes) {
        await server.addMember(scope, friend);
      }

      // Every push touches both scopes, half of them in the other order.
      List<Object?> edits(int time) => [
        for (final (i, note)
            in time.isEven ? notes.indexed : notes.indexed.toList().reversed)
          {
            'scope': scopes[i % 2],
            'kind': 'notes',
            'id': note,
            'times': {time % 3 == 0 ? 'title' : 'body': 1000 + time},
            'fields': {time % 3 == 0 ? 'title' : 'body': '$time'},
          },
      ];
      final read = <String, Json>{};
      Json cursors = {};
      Future<void> take() async {
        final answer = await pull(friends, cursors: cursors);
        cursors = answer['cursors'] as Json;
        for (final record in (answer['records'] as List).cast<Json>()) {
          read[record['id'] as String] = record['data'] as Json;
        }
      }

      var pushing = true;
      final reading = () async {
        while (pushing) {
          await take();
        }
      }();
      final answers = await Future.wait([
        for (var time = 0; time < 40; time++)
          push(time % 4 < 2 ? mine : friends, edits(time)),
      ]);
      pushing = false;
      await reading;
      await take();

      for (final answer in answers) {
        expect(answer['refused'], isEmpty);
      }
      expect(read, {
        for (final note in notes) note: {'title': '39', 'body': '38'},
      });
    });
  });

  group('the news', () {
    test('goes to the Members, and to nobody else', () async {
      final me = await server.account(), friend = await server.account();
      final shared = const Uuid().v4();
      await push(server.client(me), [], newScopes: [me, shared]);
      await server.addMember(shared, friend);

      final heard = <String, List<ServerNews>>{};
      for (final (name, account, channel) in [
        ('me', me, me),
        ('friend', friend, friend),
        ('spy', friend, me),
      ]) {
        final news = heard[name] = [];
        final listening = SyncServer(
          server.client(account),
          channel,
        ).news().listen(news.add);
        addTearDown(listening.cancel);
      }
      // A server that was asleep can refuse the first try.
      await _until(
        () =>
            heard['me']!.lastOrNull is Connected &&
            heard['friend']!.lastOrNull is Connected &&
            heard['spy']!.isNotEmpty,
        'every channel has answered',
      );

      Json note(String scope) => {
        'scope': scope,
        'kind': 'notes',
        'id': const Uuid().v4(),
        'base': 100,
        'fields': {'title': 'bread'},
      };
      await push(server.client(me), [note(shared)]);
      await push(server.client(me), [note(me)]);
      await server.removeMember(shared, friend);
      List<(String, int?)> changes(String name) => [
        for (final news in heard[name]!)
          if (news case ScopeChanged(:final scope, :final version))
            (scope, version),
      ];
      await _until(() => changes('friend').length >= 2, 'the friend has heard');
      await _until(() => changes('me').length >= 2, 'I have heard');
      await Future<void>.delayed(const Duration(seconds: 2));
      expect(changes('me'), unorderedEquals([(shared, 1), (me, 1)]));
      expect(changes('friend'), [(shared, 1), (shared, null)]);
      expect(heard['spy'], everyElement(isA<Disconnected>()));
    });

    test('brings an edit to the other devices by itself', () async {
      final me = await server.account(), friend = await server.account();
      final shared = const Uuid().v4();
      await push(server.client(me), [], newScopes: [shared]);
      await server.addMember(shared, friend);
      final devices = [
        for (final account in [me, me, friend]) TestDevice(server, account),
      ];
      for (final device in devices) {
        final cubit = SyncCubit(
          synchronizer: device.sync,
          server: SyncServer(server.client(device.account), device.account),
          session: _SignedIn(device.account),
          reporter: device.heard,
        );
        addTearDown(cubit.close);
        await _until(
          () => cubit.state.stage == SyncStage.upToDate,
          'a device is up to date',
        );
      }
      // The channels join a moment after the first round.
      await Future<void>.delayed(const Duration(seconds: 3));

      final note = await devices.first.add('bread', scope: shared);
      for (final device in devices) {
        await _untilTitles(device, ['bread']);
      }
      await devices.last.edit(note, const NotesCompanion(title: Value('milk')));
      for (final device in devices) {
        await _untilTitles(device, ['milk']);
      }
      for (final device in devices) {
        expect(device.heard.errors, isEmpty);
      }
    });
  });

  group('signing in', () {
    late HeardErrors heard;
    late ServerSession session;
    late String me;

    setUp(() async {
      me = await server.account();
      await server.account();
      heard = HeardErrors();
      session = ServerSession(server.environment, MemorySecrets(), heard);
      await session.start();
      addTearDown(() => Supabase.instance.dispose());
    });

    test('works, lasts through a renewal, and ends', () async {
      expect(session.accountId, isNull);
      final id = await session.signIn(
        email: server.emailOf(me),
        password: server.passwordOf(me),
      );
      expect(id, me);
      final client = await session.start();
      final before = client.auth.currentSession!.accessToken;
      await session.renew();
      expect(client.auth.currentSession!.accessToken, isNot(before));
      expect((await SyncServer(client, me).pull({})).cursors, isEmpty);
      await session.signOut();
      expect(session.accountId, isNull);
      expect(heard.errors, isEmpty);
    });

    test('a wrong password is said as such', () async {
      final wrong = session.signIn(
        email: server.emailOf(me),
        password: '${server.passwordOf(me)}?',
      );
      await expectLater(wrong, _fails(Failure.notAllowed));
    });

    test('a session that the server does not know has ended', () async {
      final client = await session.start();
      await session.signIn(
        email: server.emailOf(me),
        password: server.passwordOf(me),
      );
      final ended = session.changes.firstWhere(
        (_) => session.accountId == null,
      );
      await expectLater(
        // It has the form of a real one, or the server would not look for it.
        client.auth.refreshSession('unknown12345'),
        _fails(Failure.signInAgain),
      );
      await ended;
    });

    test('a token that is not good is named', () async {
      final client = TestClient(
        server.environment.serverUrl,
        server.environment.serverKey,
        account: me,
        accessToken: () async => '${server.tokenOf(me)}x',
      );
      addTearDown(client.dispose);
      await expectLater(pull(client), _fails(Failure.signInAgain));
      await expectLater(pull(server.client()), _fails(Failure.notAllowed));
    });
  });
}

Matcher _fails(Failure failure) =>
    throwsA(predicate((e) => Failure.of(e!) == failure, '$failure'));

Future<void> _until(bool Function() done, String what) async {
  final time = Stopwatch()..start();
  while (!done()) {
    if (time.elapsed > const Duration(seconds: 20)) fail('waited until $what');
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

Future<void> _untilTitles(TestDevice device, List<String> titles) async {
  final time = Stopwatch()..start();
  while ('${await device.titles()}' != '$titles') {
    if (time.elapsed > const Duration(seconds: 20)) {
      fail('it has ${await device.titles()}, not $titles');
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

class _SignedIn implements SyncSession {
  _SignedIn(this.accountId);

  @override
  final String accountId;

  @override
  Stream<void> get changes => const Stream.empty();

  @override
  Future<void> renew() async {}

  @override
  Future<void> end() async {}
}
