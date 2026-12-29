import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/foundation/sync/sync_schema.dart';
import 'package:namaa/foundation/sync/sync_tables.drift.dart';

import '../../support/notes_database.dart';
import '../../support/notes_database.drift.dart';

void main() {
  late NotesDatabase db;
  late int now;

  setUp(() {
    now = 1000;
    db = NotesDatabase(
      NativeDatabase.memory(
        setup: (raw) => addAccountFunctions(raw, 'me', now: () => now),
      ),
    );
    addTearDown(db.close);
  });

  /// What waits to be sent: the record, the field and the time.
  Future<List<(String, String, int)>> outbox() async {
    final rows = await (db.select(
      db.outbox,
    )..orderBy([(o) => OrderingTerm(expression: o.time)])).get();
    return [for (final row in rows) (row.id, row.field, row.time)];
  }

  Future<void> sent() => db.delete(db.outbox).go();

  NotesCompanion note(String id, {String title = 'a'}) =>
      NotesCompanion.insert(id: Value(id), title: Value(title));

  Future<void> edit(String id, NotesCompanion change) =>
      (db.update(db.notes)..where((n) => n.id.equals(id))).write(change);

  test('a new row belongs to the account, and is noted as a whole', () async {
    final id =
        (await db
                .into(db.notes)
                .insertReturning(const NotesCompanion(title: Value('bread'))))
            .id;
    final row = await db.select(db.notes).getSingle();
    expect(row.scopeId, 'me');
    expect(row.createdBy, 'me');
    expect(row.deleted, false);
    expect(await outbox(), [(id, '*', 1000)]);
    final scope = await db.select(db.syncScopes).getSingle();
    expect((scope.id, scope.isNew, scope.cursor), ('me', true, 0));
  });

  test('an edit notes exactly the fields that changed', () async {
    await db.into(db.notes).insert(note('1'));
    await sent();
    now = 2000;
    await edit(
      '1',
      const NotesCompanion(
        title: Value('a'),
        body: Value('new'),
        done: Value(true),
      ),
    );
    expect(await outbox(), [('1', 'body', 2000), ('1', 'done', 2000)]);
  });

  test('writing the same again is not an edit', () async {
    await db.into(db.notes).insert(note('1'));
    await sent();
    await edit('1', const NotesCompanion(title: Value('a')));
    expect(await outbox(), isEmpty);
  });

  test('a value can become nothing, and nothing a value', () async {
    await db.into(db.notes).insert(note('1'));
    await sent();
    await edit('1', const NotesCompanion(body: Value('x')));
    await sent();
    await edit('1', const NotesCompanion(body: Value(null)));
    expect((await outbox()).single.$2, 'body');
  });

  test('every way to write is noted', () async {
    /// The one record and field that a write noted.
    Future<(String, String)> noted(Future<void> Function() write) async {
      await sent();
      await write();
      final (id, field, _) = (await outbox()).single;
      return (id, field);
    }

    await db.batch(
      (b) => b.insertAll(db.notes, [note('1'), note('2'), note('3')]),
    );
    await sent();
    await db.update(db.notes).write(const NotesCompanion(done: Value(true)));
    expect({for (final (id, _, _) in await outbox()) id}, {'1', '2', '3'});
    expect(
      await noted(
        () => db.into(db.notes).insertOnConflictUpdate(note('1', title: 'b')),
      ),
      ('1', 'title'),
    );
    expect(
      await noted(
        () => db.customStatement("update notes set title = 'c' where id = '2'"),
      ),
      ('2', 'title'),
    );
    expect(
      await noted(
        () => db
            .into(db.notes)
            .insert(note('4'), mode: InsertMode.insertOrIgnore),
      ),
      ('4', '*'),
    );
  });

  test('a later edit of the same field replaces the earlier one', () async {
    await db.into(db.notes).insert(note('1'));
    await sent();
    now = 2000;
    await edit('1', const NotesCompanion(title: Value('b')));
    now = 3000;
    await db.customStatement(
      "update or ignore notes set title = 'c' where id = '1'",
    );
    expect(await outbox(), [('1', 'title', 3000)]);
  });

  test('times only go forward, even when the clock goes back', () async {
    await db.into(db.notes).insert(note('1'));
    now = 500;
    await edit('1', const NotesCompanion(title: Value('b')));
    await edit('1', const NotesCompanion(body: Value('c')));
    expect(await outbox(), [
      ('1', '*', 1000),
      ('1', 'title', 1001),
      ('1', 'body', 1002),
    ]);
  });

  test('the time is the clock of the server', () async {
    await db
        .update(db.syncClock)
        .write(const SyncClockCompanion(ahead: Value(50)));
    await db.into(db.notes).insert(note('1'));
    expect((await outbox()).single.$3, 1050);
  });

  test('what is taken back was never an edit', () async {
    await expectLater(
      db.transaction(() async {
        await db.into(db.notes).insert(note('1'));
        throw const FormatException();
      }),
      throwsFormatException,
    );
    expect(await outbox(), isEmpty);
    expect(await db.select(db.syncScopes).get(), isEmpty);
  });

  test('a row cannot be really deleted', () async {
    await db.into(db.notes).insert(note('1'));
    await expectLater(
      db.delete(db.notes).go(),
      throwsA(
        isA<Object>().having((e) => '$e', 'text', contains('mark it deleted')),
      ),
    );
    expect(await db.select(db.notes).get(), hasLength(1));
  });

  test('a row cannot be replaced by a new one', () async {
    await db.into(db.notes).insert(note('1', title: 'bread'));
    await expectLater(
      db
          .into(db.notes)
          .insert(note('1', title: 'milk'), mode: InsertMode.insertOrReplace),
      throwsA(isA<Object>()),
    );
    expect((await db.select(db.notes).getSingle()).title, 'bread');
  });

  test('the id, the scope and the author stay', () async {
    await db.into(db.notes).insert(note('1'));
    for (final change in const [
      NotesCompanion(id: Value('2')),
      NotesCompanion(scopeId: Value('other')),
      NotesCompanion(createdBy: Value('other')),
    ]) {
      await expectLater(edit('1', change), throwsA(isA<Object>()));
    }
  });

  test('what the synchronization writes is not an edit', () async {
    await db
        .update(db.syncClock)
        .write(const SyncClockCompanion(applying: Value(true)));
    await db.into(db.notes).insert(note('1'));
    await edit('1', const NotesCompanion(title: Value('b')));
    await db.delete(db.notes).go();
    expect(await outbox(), isEmpty);
    expect(await db.select(db.syncScopes).get(), isEmpty);
  });

  test('whoever watches the outbox hears of every edit', () async {
    final counts = db.outbox.count().watchSingle();
    final heard = expectLater(counts, emitsInOrder([0, 1, 2]));
    await pumpEventQueue();
    await db.into(db.notes).insert(note('1'));
    await pumpEventQueue();
    await edit('1', const NotesCompanion(title: Value('b')));
    await heard;
  });
}
