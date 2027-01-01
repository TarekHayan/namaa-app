import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/foundation/sync/sync_server.dart' show Json;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../support/test_server.dart';

/// What the server promises, asked the way a device asks. The same tests run on
/// the local server and on staging.
///
/// Times are small numbers: only their order counts.
void serverRules(TestServer Function() findServer) {
  late TestServer server;
  late String me, friend, shared;
  late TestClient mine, friends;

  setUp(() async {
    server = findServer();
    me = await server.account();
    friend = await server.account();
    mine = server.client(me);
    friends = server.client(friend);
    shared = const Uuid().v4();
    await push(mine, [], newScopes: [shared]);
    await server.addMember(shared, friend);
  });

  /// A new note, as the device that made it sends it.
  Json created(String id, {String? scope, int at = 100, Json? fields}) => {
    'scope': scope ?? shared,
    'kind': 'notes',
    'id': id,
    'base': at,
    'fields': fields ?? {'title': 'bread', 'day': 'Sunday', 'deleted': 0},
  };

  /// One edited field.
  Json edited(
    String id,
    String field,
    Object? value,
    int at, {
    String? scope,
  }) => {
    'scope': scope ?? shared,
    'kind': 'notes',
    'id': id,
    'times': {field: at},
    'fields': {field: value},
  };

  /// The note as every device will read it.
  Future<Json> read(String id) async {
    final answer = await pull(friends);
    final records = (answer['records'] as List).cast<Json>();
    return records.singleWhere((r) => r['id'] == id)['data'] as Json;
  }

  group('merging (plan §21)', () {
    late String note;

    setUp(() async {
      note = const Uuid().v4();
      await push(mine, [created(note)]);
    });

    test('different fields: both changes are kept', () async {
      await push(mine, [edited(note, 'title', 'milk', 200)]);
      await push(friends, [edited(note, 'day', 'Monday', 150)]);
      expect(await read(note), {
        'title': 'milk',
        'day': 'Monday',
        'deleted': 0,
      });
    });

    test('the same field: the later edit wins', () async {
      await push(mine, [edited(note, 'title', 'milk', 200)]);
      await push(friends, [edited(note, 'title', 'eggs', 300)]);
      expect((await read(note))['title'], 'eggs');
    });

    test('later means when it was made, not when it arrived', () async {
      await push(friends, [edited(note, 'title', 'eggs', 300)]);
      await push(mine, [edited(note, 'title', 'milk', 200)]);
      expect((await read(note))['title'], 'eggs');
    });

    test('the answer is the record as it now stands', () async {
      await push(friends, [edited(note, 'title', 'eggs', 300)]);
      final answer = await push(mine, [edited(note, 'title', 'milk', 200)]);
      expect(answer['records'], [
        {
          'scope': shared,
          'kind': 'notes',
          'id': note,
          'by': me,
          'data': {'title': 'eggs', 'day': 'Sunday', 'deleted': 0},
        },
      ]);
    });

    test('of two edits at the same time one wins for everybody', () async {
      await push(mine, [edited(note, 'title', 'milk', 200)]);
      final answer = await push(friends, [edited(note, 'title', 'eggs', 200)]);
      expect((answer['records'] as List).single['data']['title'], 'milk');
      expect((await read(note))['title'], 'milk');
    });

    test('a deletion beats an edit, even a later one', () async {
      await push(mine, [edited(note, 'deleted', 1, 200)]);
      await push(friends, [edited(note, 'title', 'eggs', 300)]);
      expect((await read(note))['deleted'], 1);
    });

    test('a deletion can be taken back, with nothing lost', () async {
      await push(mine, [edited(note, 'deleted', 1, 200)]);
      await push(friends, [edited(note, 'title', 'eggs', 300)]);
      await push(mine, [edited(note, 'deleted', 0, 400)]);
      expect(await read(note), {
        'title': 'eggs',
        'day': 'Sunday',
        'deleted': 0,
      });
    });

    test('a value can become nothing', () async {
      await push(mine, [edited(note, 'day', null, 200)]);
      expect(await read(note), {'title': 'bread', 'day': null, 'deleted': 0});
    });

    test('sending the same again changes nothing', () async {
      final change = edited(note, 'title', 'milk', 200);
      await push(mine, [change]);
      final before = await pull(friends);
      final answer = await push(mine, [change]);
      expect((answer['records'] as List).single['data']['title'], 'milk');
      expect((await pull(friends))['cursors'], before['cursors']);
      expect((await pull(friends))['records'], before['records']);
    });

    test('sending a creation again does not undo what came after', () async {
      await push(friends, [edited(note, 'title', 'eggs', 300)]);
      await push(mine, [created(note)]);
      expect((await read(note))['title'], 'eggs');
    });

    test('a time from the future is moved back to now', () async {
      final year = DateTime.now().add(const Duration(days: 365));
      await push(mine, [
        edited(note, 'title', 'milk', year.millisecondsSinceEpoch),
      ]);
      final now = (await pull(mine))['now'] as int;
      await push(friends, [edited(note, 'title', 'eggs', now + 1000)]);
      // Moved to now too, which is after the first one.
      expect((await read(note))['title'], 'eggs');
    });

    test('a time from a clock that is ahead is moved back as much', () async {
      final now = (await pull(mine))['now'] as int;
      const hour = 3600000;
      final change = edited(note, 'title', 'milk', now + hour - 5000);
      await push(mine, [change], clock: now + hour);
      await push(friends, [edited(note, 'title', 'eggs', now - 2000)]);
      expect((await read(note))['title'], 'eggs');
      // Sending it again later does not make it later.
      await push(mine, [change], clock: now + hour + 1000);
      expect((await read(note))['title'], 'eggs');
    });

    test('a record that two devices created is one', () async {
      final today = const Uuid().v4();
      await push(friends, [
        created(today, at: 200, fields: {'title': 'later', 'extra': 1}),
      ]);
      await push(mine, [
        created(today, at: 100, fields: {'title': 'earlier', 'day': 'Sunday'}),
      ]);
      expect(await read(today), {
        'title': 'later',
        'extra': 1,
        'day': 'Sunday',
      });
    });

    test('a field of a newer version lives next to the others', () async {
      await push(mine, [edited(note, 'mood', 'happy', 50)]);
      await push(friends, [edited(note, 'title', 'eggs', 200)]);
      await push(mine, [edited(note, 'mood', 'calm', 60)]);
      expect(await read(note), {
        'title': 'eggs',
        'day': 'Sunday',
        'deleted': 0,
        'mood': 'calm',
      });
    });
  });

  group('refusing', () {
    test('the bad ones are named and the others are kept', () async {
      final good = const Uuid().v4();
      final unknown = const Uuid().v4();
      final large = const Uuid().v4();
      final foreign = const Uuid().v4();
      final answer = await push(mine, [
        edited(unknown, 'title', 'x', 100),
        created(large, fields: {'title': 'x' * 70000}),
        created(foreign, scope: const Uuid().v4()),
        created('not-an-id'),
        created(const Uuid().v4(), fields: {'Title; drop': 'x'}),
        created(
          const Uuid().v4(),
          fields: {
            'title': {'a': 1},
          },
        ),
        {...created(const Uuid().v4()), 'kind': 'NOTES'},
        {...created(const Uuid().v4()), 'base': 'yesterday'},
        'nonsense',
        created(good),
      ]);
      expect(
        {for (final r in answer['refused'] as List) r['id']: r['reason']},
        {
          unknown: 'unknown_record',
          large: 'too_large',
          foreign: 'not_a_member',
          'not-an-id': 'bad_shape',
          for (final r in answer['refused'] as List)
            if (![unknown, large, foreign].contains(r['id']))
              r['id']: 'bad_shape',
        },
      );
      expect(answer['refused'], hasLength(9));
      expect((answer['records'] as List).single['id'], good);
      expect((await read(good))['title'], 'bread');
      expect((await pull(friends))['records'], hasLength(1));
    });

    test('a record that grows too large keeps what it had', () async {
      final note = const Uuid().v4();
      await push(mine, [
        created(note, fields: {'title': 'x' * 40000}),
      ]);
      final answer = await push(mine, [edited(note, 'body', 'y' * 40000, 200)]);
      expect((answer['refused'] as List).single['reason'], 'too_large');
      expect((await read(note)).keys, ['title']);
    });

    test('more than 200 changes at once', () async {
      await expectLater(
        push(mine, [for (var i = 0; i < 201; i++) created(const Uuid().v4())]),
        throwsA(isA<PostgrestException>()),
      );
    });
  });

  group('reading', () {
    test('page by page, nothing is skipped and nothing comes twice', () async {
      final private = List.generate(7, (_) => const Uuid().v4());
      final common = List.generate(8, (_) => const Uuid().v4());
      await push(
        mine,
        [for (final id in private) created(id, scope: me)],
        newScopes: [me],
      );
      await push(friends, [for (final id in common) created(id)]);
      var cursors = <String, dynamic>{};
      final seen = <String>[];
      var pages = 0;
      for (var more = true; more; pages++) {
        final answer = await pull(mine, cursors: cursors, page: 4);
        cursors = answer['cursors'] as Json;
        more = answer['more'] as bool;
        seen.addAll([
          for (final r in answer['records'] as List) r['id'] as String,
        ]);
      }
      expect(seen, unorderedEquals([...private, ...common]));
      expect(pages, 4);
      final after = await pull(mine, cursors: cursors);
      expect(after['records'], isEmpty);
      expect(after['more'], false);
    });

    test('only what changed since the last time', () async {
      final a = const Uuid().v4(), b = const Uuid().v4();
      await push(mine, [created(a), created(b)]);
      final cursors = (await pull(friends))['cursors'] as Json;
      await push(mine, [edited(b, 'title', 'milk', 200)]);
      final answer = await pull(friends, cursors: cursors);
      expect((answer['records'] as List).single['id'], b);
    });

    test('from the start, when the server went back to an old copy', () async {
      await push(mine, [created(const Uuid().v4())]);
      final answer = await pull(friends, cursors: {shared: 1000});
      expect(answer['records'], hasLength(1));
    });
  });

  group('access', () {
    late String note;

    setUp(() async {
      note = const Uuid().v4();
      await push(mine, [created(note)]);
    });

    /// What [caller] sees of the shared scope in the tables themselves.
    Future<List<Object?>> seenBy(SupabaseClient caller) async => [
      ...await caller.from('scopes').select().eq('id', shared),
      ...await caller.from('scope_members').select().eq('scope_id', shared),
      ...await caller.from('records').select().eq('scope_id', shared),
    ];

    /// Neither the functions nor the tables let this caller do anything.
    Future<void> shutOut(TestClient caller, {required bool known}) async {
      if (known) {
        final answer = await push(
          caller,
          [edited(note, 'title', 'stolen', 900), created(const Uuid().v4())],
          newScopes: [shared],
        );
        expect(answer['records'], isEmpty);
        expect(
          [for (final r in answer['refused'] as List) r['reason']],
          ['not_a_member', 'not_a_member'],
        );
        final read = await pull(caller, cursors: {shared: 0});
        expect(read['records'], isEmpty);
        expect((read['cursors'] as Json).keys, isNot(contains(shared)));
        expect(await seenBy(caller), isEmpty);
      } else {
        await expectLater(push(caller, []), refused);
        await expectLater(pull(caller), refused);
        for (final table in ['scopes', 'scope_members', 'records']) {
          await expectLater(caller.from(table).select(), refused);
        }
      }
      final kept = (await pull(mine))['records'] as List;
      expect(kept.map((r) => r['data']['title']), ['bread']);
    }

    test('an account that is not a Member is shut out', () async {
      expect(await seenBy(friends), isNotEmpty);
      await server.removeMember(shared, friend);
      await shutOut(friends, known: true);
    });

    test('a removed Member leaves their work with the others', () async {
      final theirs = const Uuid().v4();
      await push(friends, [created(theirs)]);
      await server.removeMember(shared, friend);
      final answer = await push(friends, [edited(note, 'title', 'x', 900)]);
      expect((answer['refused'] as List).single['reason'], 'not_a_member');
      final kept = (await pull(mine))['records'] as List;
      expect(
        {for (final r in kept) r['id']: r['by']},
        {note: me, theirs: friend},
      );
      expect(kept.first['data']['title'], 'bread');
    });

    test('a caller without an account is shut out', () async {
      await shutOut(server.client(), known: false);
    });

    test('nobody asks in the name of another account', () async {
      final theirs = const Uuid().v4();
      await expectLater(
        push(
          mine,
          [created(const Uuid().v4(), scope: theirs)],
          newScopes: [theirs],
          account: friend,
        ),
        refused,
      );
      await expectLater(pull(mine, account: friend), refused);
      expect((await pull(mine))['cursors'], isNot(contains(theirs)));
    });

    test('not even a Member writes to the tables directly', () async {
      final other = const Uuid().v4();
      final member = {'scope_id': shared, 'account_id': friend};
      for (final write in <Future<Object?> Function()>[
        () => mine.from('scope_members').insert(member),
        () => mine.from('scope_members').delete().eq('scope_id', shared),
        () => mine.from('scopes').update({'version': 0}).eq('id', shared),
        () => mine.from('scopes').insert({'id': other, 'owner_id': me}),
        () => mine.from('records').update({'version': 0}).eq('id', note),
        () => mine.from('records').delete().eq('id', note),
      ]) {
        await expectLater(write(), refused);
      }
    });

    test('the private scope of another account cannot be taken', () async {
      await push(friends, [], newScopes: [me]);
      final answer = await push(
        mine,
        [created(const Uuid().v4(), scope: me)],
        newScopes: [me],
      );
      expect(answer['refused'], isEmpty);
      expect((await pull(friends))['cursors'], isNot(contains(me)));
    });
  });

  group('a session that has ended', () {
    Future<void> end(String session) =>
        server.admin("delete from auth.sessions where id = '$session'");

    Future<void> refusedAsEnded(TestClient client) async {
      await expectLater(push(client, []), sessionEnded);
      await expectLater(pull(client), sessionEnded);
    }

    test('is refused by both, and another device is not', () async {
      final device = await server.signInDevice(me);
      final other = await server.signInDevice(me);
      await push(device.client, []);
      await pull(device.client);

      await end(device.session);
      await refusedAsEnded(device.client);
      await push(other.client, []);
      await pull(other.client);
    });

    test('is one whose time is over, too', () async {
      final device = await server.signInDevice(me);
      await server.admin(
        "update auth.sessions set not_after = now() - interval '1 minute' "
        "where id = '${device.session}'",
      );
      await refusedAsEnded(device.client);
    });

    test('is told to the open devices of the account, without data', () async {
      final device = await server.signInDevice(me);
      final told =
          // The id of the message itself is no data.
          "select payload = jsonb_build_object('id', id) as empty "
          "from realtime.messages where topic = 'account:$me' "
          "and event = 'session_ended' order by inserted_at";
      final before = await server.admin(told);
      await end(device.session);
      final after = await server.admin(told);
      expect(after.skip(before.length).map((m) => m['empty']), [true]);
    });
  });

  test('the Members are told of a change, and only of a change', () async {
    final note = const Uuid().v4();
    final before = await server.admin(messagesTo([me, friend]));
    await push(mine, [created(note), created(const Uuid().v4())]);
    await push(mine, [created(note)]);
    await push(mine, [created(const Uuid().v4(), scope: me)], newScopes: [me]);
    final after = await server.admin(messagesTo([me, friend]));
    expect(
      after.skip(before.length).map((m) => '${m['topic']} ${m['scope']}'),
      unorderedEquals([
        'account:$me $shared',
        'account:$friend $shared',
        'account:$me $me',
      ]),
    );
  });

  test('an account is told when a scope comes and when it goes', () async {
    final before = await server.admin(messagesTo([me, friend]));
    await server.removeMember(shared, friend);
    await server.addMember(shared, friend);
    final after = await server.admin(messagesTo([me, friend]));
    expect(
      after.skip(before.length).map((m) => '${m['topic']} ${m['scope']}'),
      ['account:$friend $shared', 'account:$friend $shared'],
    );
  });

  test('30 days after a deletion only the mark is left', () async {
    final old = const Uuid().v4(), recent = const Uuid().v4();
    final kept = const Uuid().v4();
    final now = (await pull(mine))['now'] as int;
    int daysAgo(int days) => now - Duration(days: days).inMilliseconds;
    await push(mine, [
      for (final id in [old, recent, kept]) created(id, at: daysAgo(90)),
    ]);
    await push(mine, [
      edited(old, 'deleted', 1, daysAgo(31)),
      edited(recent, 'deleted', 1, daysAgo(29)),
    ]);
    await server.admin('select private.empty_deleted()');
    expect(await read(old), {'deleted': 1});
    expect((await read(recent))['title'], 'bread');
    expect((await read(kept))['title'], 'bread');

    // An edit that arrives late does not make it look whole.
    await push(friends, [edited(old, 'title', 'milk', now - 1)]);
    expect(await read(old), {'deleted': 1});

    // Taking it back asks the device for the whole record.
    final undo = await push(mine, [edited(old, 'deleted', 0, now)]);
    expect((undo['refused'] as List).single['reason'], 'unknown_record');
    await push(mine, [created(old, at: now)]);
    expect((await read(old))['title'], 'bread');
  });
}

String messagesTo(List<String> accounts) =>
    "select topic, payload ->> 'scope' as scope from realtime.messages "
    "where topic in (${accounts.map((a) => "'account:$a'").join(', ')}) "
    'order by inserted_at';

final refused = throwsA(
  isA<PostgrestException>().having((e) => e.code, 'code', '42501'),
);

final sessionEnded = throwsA(
  isA<PostgrestException>()
      .having((e) => e.code, 'code', 'PT401')
      .having((e) => e.message, 'message', 'session_ended'),
);

Future<Json> push(
  TestClient client,
  List<Object?> changes, {
  List<String> newScopes = const [],
  String? account,
  int? clock,
}) => client.rpc<Json>(
  'sync_push',
  params: {
    'account': account ?? client.account,
    'clock': clock ?? DateTime.now().millisecondsSinceEpoch,
    'new_scopes': newScopes,
    'changes': changes,
  },
);

Future<Json> pull(
  TestClient client, {
  Json cursors = const {},
  int page = 500,
  String? account,
}) => client.rpc<Json>(
  'sync_pull',
  params: {
    'account': account ?? client.account,
    'cursors': cursors,
    'page': page,
  },
);
