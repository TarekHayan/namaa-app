import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/foundation/account/account_settings.dart';
import 'package:namaa/foundation/sync/sync_server.dart' show Json;
import 'package:namaa/foundation/sync/synchronizer.dart';
import 'package:uuid/uuid.dart';

import '../../server/server_rules.dart' show pull, push;
import '../../support/notes_database.drift.dart';
import '../../support/test_device.dart';
import '../../support/test_server.dart';

/// The real device code against the real SQL.
void main() {
  late LocalServer server;
  late String me, friend;
  late TestDevice phone, computer;

  setUpAll(() async => server = await LocalServer.start());
  tearDownAll(() => server.stop());

  setUp(() async {
    me = await server.account();
    friend = await server.account();
    phone = TestDevice(server, me);
    computer = TestDevice(server, me);
  });

  /// A scope of [phone] that [friend] is a Member of.
  Future<String> share() async {
    final scope = const Uuid().v4();
    await phone.add('shared', scope: scope);
    await phone.sync.run();
    await server.addMember(scope, friend);
    return scope;
  }

  test('what is written on one device appears on the other', () async {
    final id = await phone.add('bread');
    await phone.sync.run();
    await computer.sync.run();
    expect(await computer.titles(), ['bread']);
    expect((await computer.note(id)).createdBy, me);

    await computer.edit(
      id,
      const NotesCompanion(
        title: Value('خبز'),
        body: Value('from the bakery'),
        done: Value(true),
        weight: Value(2),
      ),
    );
    await computer.sync.run();
    await phone.sync.run();
    expect(await phone.note(id), await computer.note(id));
    expect((await phone.note(id)).title, 'خبز');

    await phone.edit(id, const NotesCompanion(deleted: Value(true)));
    await phone.sync.run();
    await computer.sync.run();
    expect(await computer.titles(), isEmpty);

    await phone.edit(id, const NotesCompanion(deleted: Value(false)));
    await phone.sync.run();
    await computer.sync.run();
    expect(await computer.titles(), ['خبز']);
    expect(await phone.unsent(), 0);
    expect(await computer.unsent(), 0);
  });

  test('two devices edit different fields offline, and both stay', () async {
    final id = await phone.add('bread');
    await phone.sync.run();
    await computer.sync.run();
    await phone.edit(id, const NotesCompanion(title: Value('milk')));
    await computer.edit(id, const NotesCompanion(body: Value('two')));
    await phone.sync.run();
    await computer.sync.run();
    await phone.sync.run();
    for (final device in [phone, computer]) {
      final note = await device.note(id);
      expect((note.title, note.body), ('milk', 'two'));
    }
  });

  test('editing while a push is on its way loses nothing', () async {
    final id = await phone.add('bread');
    phone.line.meanwhile = () =>
        phone.edit(id, const NotesCompanion(title: Value('milk')));
    await phone.sync.run();
    expect((await phone.note(id)).title, 'milk');
    await computer.sync.run();
    expect(await computer.titles(), ['milk']);
  });

  test('typing on while the same field is on its way loses nothing', () async {
    final id = await phone.add('b');
    await phone.sync.run();
    await phone.edit(id, const NotesCompanion(title: Value('bre')));
    phone.line.meanwhile = () =>
        phone.edit(id, const NotesCompanion(title: Value('bread')));
    await phone.sync.run();
    expect(await phone.titles(), ['bread']);
    await computer.sync.run();
    expect(await computer.titles(), ['bread']);
  });

  test('editing while a pull is on its way loses nothing', () async {
    final id = await phone.add('bread');
    await phone.sync.run();
    await computer.sync.run();
    await computer.edit(
      id,
      const NotesCompanion(title: Value('eggs'), body: Value('six')),
    );
    await computer.sync.run();
    phone.line.meanwhile = () =>
        phone.edit(id, const NotesCompanion(title: Value('milk')));
    await phone.sync.run();
    final note = await phone.note(id);
    expect((note.title, note.body), ('milk', 'six'));
    await phone.sync.run();
    await computer.sync.run();
    expect(await computer.titles(), ['milk']);
  });

  test('a lost answer is sent again', () async {
    await phone.add('bread');
    phone.line.loseAnswer = true;
    await expectLater(phone.sync.run(), throwsA(isA<Object>()));
    expect(await phone.unsent(), 1);
    await phone.sync.run();
    expect(await phone.unsent(), 0);
    await computer.sync.run();
    expect(await computer.titles(), ['bread']);
  });

  test('what was sent does not come back', () async {
    final id = await phone.add('bread');
    await phone.sync.run();
    await phone.edit(id, const NotesCompanion(title: Value('milk')));
    phone.line.calls.clear();
    var written = 0;
    phone.db
        .tableUpdates(TableUpdateQuery.onTable(phone.db.notes))
        .listen((_) => written++);
    await phone.sync.run();
    await pumpEventQueue();
    expect(phone.line.calls, ['sync_push', 'sync_pull']);
    expect(written, 1, reason: 'the answer of the push only');
  });

  test('many changes go in several parcels, in order', () async {
    await phone.db.batch((batch) {
      batch.insertAll(phone.db.notes, [
        for (var i = 0; i < 450; i++)
          NotesCompanion.insert(title: Value('note $i')),
      ]);
    });
    await phone.sync.run();
    expect(phone.line.calls.where((c) => c == 'sync_push'), hasLength(3));
    await computer.sync.run();
    expect(await computer.titles(), hasLength(450));
  });

  test('large records go in smaller parcels', () async {
    for (var i = 0; i < 30; i++) {
      await phone.add('$i ${'x' * 60000}');
    }
    await phone.sync.run();
    expect(phone.line.calls.where((c) => c == 'sync_push'), hasLength(2));
    await computer.sync.run();
    expect(await computer.titles(), hasLength(30));
  });

  group('refusing', () {
    test('a refused change waits, and the others go on', () async {
      final large = await phone.add('x' * 70000);
      await phone.add('bread');
      await phone.sync.run();
      expect(phone.heard.errors.single, isA<ChangeRefused>());
      await computer.sync.run();
      expect(await computer.titles(), ['bread']);
      expect(await phone.unsent(), 1);

      // It is not sent again and again.
      phone.line.calls.clear();
      await phone.sync.run();
      expect(phone.line.calls, ['sync_pull']);

      // Now it is small enough.
      await phone.edit(large, const NotesCompanion(title: Value('small')));
      await phone.sync.run();
      expect(await phone.unsent(), 0);
      await computer.sync.run();
      expect(await computer.titles(), ['bread', 'small']);
    });

    test('the refused ones are tried again when the app starts', () async {
      await phone.add('x' * 70000);
      await phone.sync.run();
      await phone.sync.retryRefused();
      phone.line.calls.clear();
      await phone.sync.run();
      expect(phone.line.calls, ['sync_push', 'sync_pull']);
    });

    test('a letter that no database takes is left out', () async {
      final id = await phone.add('br\u0000ead');
      await phone.add('milk');
      await phone.sync.run();
      expect(await phone.unsent(), 0);
      expect((await phone.note(id)).title, 'bread');
      await computer.sync.run();
      expect(await computer.titles(), ['bread', 'milk']);
      expect(phone.heard.errors, isEmpty);
    });

    test('a value that cannot be sent stands in nobody\'s way', () async {
      final id = await phone.add('endless');
      await phone.edit(
        id,
        const NotesCompanion(weight: Value(double.infinity)),
      );
      await phone.add('bread');
      await phone.sync.run();
      expect(phone.heard.errors.single, isA<ChangeRefused>());
      await computer.sync.run();
      expect(await computer.titles(), ['bread']);
    });
  });

  group('scopes', () {
    test('a Member sees the shared scope and nothing private', () async {
      await phone.add('private');
      await share();
      final other = TestDevice(server, friend);
      await other.sync.run();
      expect(await other.titles(), ['shared']);
    });

    test('a scope the user left disappears with its unsent edits', () async {
      final scope = await share();
      final other = TestDevice(server, friend);
      await other.sync.run();
      final mine = await other.add('of the friend', scope: scope);
      await other.sync.run();
      await other.add('private');
      await other.edit(mine, const NotesCompanion(title: Value('too late')));
      await server.removeMember(scope, friend);

      await other.sync.run();
      expect(await other.titles(), ['private']);
      expect(await other.unsent(), 0);
      expect(
        (await other.db.select(other.db.syncScopes).get()).single.id,
        friend,
      );

      await phone.sync.run();
      expect(await phone.titles(), ['of the friend', 'shared']);
      expect((await phone.note(mine)).createdBy, friend);
    });

    test('the private scope is never taken for a left one', () async {
      await phone.add('bread');
      final edited = await phone.add('milk');
      await phone.sync.run();
      await server.admin("delete from public.scopes where id = '$me'");

      await phone.edit(edited, const NotesCompanion(title: Value('eggs')));
      await phone.sync.run();
      await phone.sync.run();
      expect(await phone.titles(), ['bread', 'eggs']);
      await computer.sync.run();
      expect(await computer.titles(), ['bread', 'eggs']);
      expect(await phone.unsent(), 0);
    });

    test('a private table is out of reach for the other Members', () async {
      final scope = await share();
      final id = const Uuid().v5(me, 'setting:language');
      await push(server.client(friend), [
        {
          'scope': scope,
          'kind': 'account_settings',
          'id': id,
          'base': 1,
          'fields': {'value': 'xx', 'deleted': 0},
        },
      ]);
      await phone.sync.run();
      expect(await phone.db.select(phone.db.accountSettings).get(), isEmpty);
    });

    test('a row cannot be pulled over into another scope', () async {
      final scope = await share();
      final id = await phone.add('private');
      await phone.sync.run();
      await push(server.client(friend), [
        {
          'scope': scope,
          'kind': 'notes',
          'id': id,
          'base': DateTime.now().millisecondsSinceEpoch,
          'fields': {'title': 'taken', 'deleted': 1},
        },
      ]);
      await phone.sync.run();
      final note = await phone.note(id);
      expect((note.title, note.scopeId, note.deleted), ('private', me, false));
    });
  });

  group('other versions of the app', () {
    test('unknown tables and fields do no harm', () async {
      final id = await phone.add('bread');
      await phone.sync.run();
      await push(server.client(me), [
        {
          'scope': me,
          'kind': 'planets',
          'id': const Uuid().v4(),
          'base': 1,
          'fields': {'name': 'Mars'},
        },
        {
          'scope': me,
          'kind': 'notes',
          'id': id,
          'times': {'color': 5},
          'fields': {'color': 'red'},
        },
      ]);
      await phone.sync.run();
      await phone.edit(id, const NotesCompanion(title: Value('milk')));
      await phone.sync.run();
      final records = (await pull(server.client(me)))['records'] as List;
      final note = records.singleWhere((r) => r['id'] == id)['data'] as Json;
      expect((note['title'], note['color']), ('milk', 'red'));
      expect(phone.heard.errors, isEmpty);
    });

    test('a value that this version cannot read is left out', () async {
      final id = const Uuid().v4();
      await push(
        server.client(me),
        [
          {
            'scope': me,
            'kind': 'notes',
            'id': id,
            'base': 1,
            'fields': {
              'title': null,
              'body': 7,
              'done': 'perhaps',
              'weight': 3,
              'deleted': 0,
            },
          },
        ],
        newScopes: [me],
      );
      await phone.sync.run();
      final note = await phone.note(id);
      expect((note.title, note.body, note.done), ('', null, false));
      expect(note.weight, 3);
      expect(phone.heard.errors, hasLength(3));
      expect(phone.heard.errors, everyElement(isA<ValueRefused>()));
    });
  });

  test('an account setting travels, and choosing twice is one row', () async {
    final onPhone = AccountSettingsStore(phone.db, me);
    final onComputer = AccountSettingsStore(computer.db, me);
    await onPhone.setLanguage('en');
    await onComputer.setLanguage('ar');
    await phone.sync.run();
    await computer.sync.run();
    await phone.sync.run();
    expect(await onPhone.language.first, 'ar');
    expect(await onComputer.language.first, 'ar');
    expect(
      jsonEncode((await pull(server.client(me)))['records']),
      contains('"value":"ar"'),
    );
    await onPhone.setLanguage(null);
    await phone.sync.run();
    await computer.sync.run();
    expect(await onComputer.language.first, isNull);
  });

  test('a choice made while the one of the other arrives stays', () async {
    final onPhone = AccountSettingsStore(phone.db, me);
    final onComputer = AccountSettingsStore(computer.db, me);
    await onComputer.setLanguage('ar');
    await computer.sync.run();
    phone.line.meanwhile = () => onPhone.setLanguage('en');
    await phone.sync.run();
    expect(await onPhone.language.first, 'en');
    await phone.sync.run();
    await computer.sync.run();
    expect(await onComputer.language.first, 'en');
  });

  group('a wrong clock', () {
    late int world;

    setUp(() async {
      world = DateTime.utc(2026, 12, 25).millisecondsSinceEpoch;
      addTearDown(() => server.setNow(null));
    });

    Future<void> at(int seconds) async {
      world += seconds * 1000;
      await server.setNow(DateTime.fromMillisecondsSinceEpoch(world));
    }

    for (final (name, error) in [
      ('ahead', const Duration(days: 365)),
      ('behind', const Duration(days: -365)),
    ]) {
      test('a year $name: the later edit still wins', () async {
        await at(0);
        final wrong = TestDevice(
          server,
          me,
          now: () => world + error.inMilliseconds,
        );
        final right = TestDevice(server, me, now: () => world);
        final id = await wrong.add('first');
        await at(10);
        await wrong.sync.run();
        await right.sync.run();

        // Both offline. The right one is the later.
        await at(10);
        await wrong.edit(id, const NotesCompanion(title: Value('earlier')));
        await at(10);
        await right.edit(id, const NotesCompanion(title: Value('later')));
        await at(10);
        await right.sync.run();
        await wrong.sync.run();
        await right.sync.run();
        expect(await wrong.titles(), ['later']);
        expect(await right.titles(), ['later']);

        // And the other way around.
        await at(10);
        await right.edit(id, const NotesCompanion(title: Value('earlier')));
        await at(10);
        await wrong.edit(id, const NotesCompanion(title: Value('later still')));
        await at(10);
        await wrong.sync.run();
        await right.sync.run();
        await wrong.sync.run();
        expect(await wrong.titles(), ['later still']);
        expect(await right.titles(), ['later still']);
      });
    }

    test('one that jumps ahead while an answer is lost wins nothing', () async {
      await at(0);
      var error = Duration.zero;
      final jumps = TestDevice(
        server,
        me,
        now: () => world + error.inMilliseconds,
      );
      final right = TestDevice(server, me, now: () => world);
      final id = await jumps.add('first');
      await jumps.sync.run();
      await right.sync.run();

      error = const Duration(hours: 1);
      await at(10);
      await jumps.edit(id, const NotesCompanion(title: Value('earlier')));
      await at(10);
      jumps.line.loseAnswer = true;
      await expectLater(jumps.sync.run(), throwsA(isA<Object>()));
      await at(10);
      await right.edit(id, const NotesCompanion(title: Value('later')));
      await right.sync.run();
      await at(10);
      await jumps.sync.run();
      await right.sync.run();
      expect(await jumps.titles(), ['later']);
      expect(await right.titles(), ['later']);
    });

    test('the edits that wait for the next parcel keep their order', () async {
      await at(0);
      var error = Duration.zero;
      final jumps = TestDevice(
        server,
        me,
        now: () => world + error.inMilliseconds,
        mostRecords: 1,
      );
      final right = TestDevice(server, me, now: () => world);
      await jumps.add('first');
      final id = await jumps.add('second');
      await jumps.sync.run();
      await right.sync.run();

      error = const Duration(hours: 1);
      await at(10);
      await jumps.add('third');
      await jumps.edit(id, const NotesCompanion(title: Value('earlier')));
      await at(10);
      await right.edit(id, const NotesCompanion(title: Value('later')));
      await right.sync.run();
      await at(10);
      await jumps.sync.run();
      expect(await jumps.titles(), ['first', 'later', 'third']);
    });

    test('an edit from before it was put right is as old as it is', () async {
      await at(0);
      final wrong = TestDevice(
        server,
        me,
        now: () => world + const Duration(days: 365).inMilliseconds,
      );
      final right = TestDevice(server, me, now: () => world);
      final id = await wrong.add('first');
      wrong.line.meanwhile = () async {
        await wrong.edit(id, const NotesCompanion(title: Value('earlier')));
        wrong.line.cut = true;
      };
      await expectLater(wrong.sync.run(), throwsA(isA<Object>()));

      await at(3600);
      await right.sync.run();
      await right.edit(id, const NotesCompanion(title: Value('later')));
      await right.sync.run();
      await at(3600);
      wrong.line.cut = false;
      await wrong.sync.run();
      await right.sync.run();
      expect(await wrong.titles(), ['later']);
      expect(await right.titles(), ['later']);
    });

    test(
      'put right while edits wait: they do not stay in the future',
      () async {
        await at(0);
        var error = const Duration(days: 365);
        final device = TestDevice(
          server,
          me,
          now: () => world + error.inMilliseconds,
        );
        final id = await device.add('first');
        error = Duration.zero;
        device.line.meanwhile = () =>
            device.edit(id, const NotesCompanion(body: Value('meanwhile')));
        await device.sync.run();
        await at(10);
        await device.edit(id, const NotesCompanion(title: Value('second')));
        final waiting = await device.db.select(device.db.outbox).get();
        expect(waiting.single.time, world);
      },
    );
  });
}
