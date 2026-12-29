import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/foundation/database/account_files.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../support/heard_errors.dart';
import '../../support/memory_secrets.dart';
import '../../support/notes_database.dart';
import '../../support/notes_database.drift.dart';
import '../../support/old_notes_database.dart';
import '../../support/old_notes_database.drift.dart';

/// SQLite as most systems have it: it does not know the word cipher.
class _PlainSqlite extends Fake implements Database {
  @override
  ResultSet select(String sql, [List<Object?> parameters = const []]) =>
      ResultSet(const [], null, const []);
}

class _FailingUpdate extends NotesDatabase {
  _FailingUpdate(super.executor);

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (_, _, _) => throw StateError('a mistake of the developer'),
  );
}

/// The app is killed at the statement after [_left] others.
class _Killed extends NotesDatabase {
  _Killed(super.executor, this._left);

  int _left;

  @override
  Future<void> customStatement(String statement, [List<Object?>? args]) =>
      _left-- == 0
      ? throw StateError('killed')
      : super.customStatement(statement, args);
}

/// The app is killed when everything is done, and nobody has said so yet.
class _KilledAtTheEnd extends NotesDatabase {
  _KilledAtTheEnd(super.executor);

  @override
  MigrationStrategy get migration {
    final usual = super.migration;
    return MigrationStrategy(
      onCreate: usual.onCreate,
      onUpgrade: usual.onUpgrade,
      beforeOpen: (details) async {
        await usual.beforeOpen?.call(details);
        throw StateError('killed');
      },
    );
  }
}

void main() {
  // The app has one open at a time.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory folder;
  late MemorySecrets secrets;
  late HeardErrors heard;
  late AccountFiles files;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('namaa_files_');
    secrets = MemorySecrets();
    heard = HeardErrors();
    files = AccountFiles(() async => folder, secrets, heard);
    addTearDown(() => folder.delete(recursive: true));
  });

  Future<void> add(NotesDatabase db, String title) =>
      db.into(db.notes).insert(NotesCompanion.insert(title: Value(title)));

  Future<List<String>> titles(NotesDatabase db) async => [
    for (final note in await db.select(db.notes).get()) note.title,
  ];

  /// Uses the file of [account] once and closes it, as one start of the app.
  Future<R> start<R>(
    String account,
    Future<R> Function(NotesDatabase) use,
  ) async {
    final db = await files.open(account, NotesDatabase.new);
    try {
      return await use(db);
    } finally {
      await db.close();
    }
  }

  test('what was saved is there after closing', () async {
    await start('a', (db) => add(db, 'bread'));
    expect(await start('a', titles), ['bread']);
    expect(heard.errors, isEmpty);
  });

  test('two accounts on one device never see each other', () async {
    final a = await files.open('a', NotesDatabase.new);
    final b = await files.open('b', NotesDatabase.new);
    await add(a, 'of a');
    await add(b, 'of b');
    expect(await titles(a), ['of a']);
    expect(await titles(b), ['of b']);
    expect((await a.select(a.notes).getSingle()).createdBy, 'a');
    await a.close();
    await b.close();
    expect(secrets.kept, hasLength(2));
    expect(secrets.kept.values.toSet(), hasLength(2));
    expect(File(p.join(folder.path, 'a.db')).existsSync(), isTrue);
    expect(File(p.join(folder.path, 'b.db')).existsSync(), isTrue);
  });

  test('the words cannot be read in the files', () async {
    final db = await files.open('a', NotesDatabase.new);
    await add(db, 'a-very-private-thought');
    // Before closing, so the newest pages are still in the second file.
    final all = [
      for (final file in folder.listSync().whereType<File>())
        if (!file.path.endsWith('-shm')) latin1.decode(file.readAsBytesSync()),
    ];
    await db.close();
    expect(all.join(), isNot(contains('a-very-private-thought')));
    expect(all.join(), isNot(contains('SQLite format 3')));
  });

  test('a build of SQLite that cannot encrypt is refused', () {
    expect(() => unlockFile(_PlainSqlite(), '00'), throwsStateError);
  });

  test('without its key an account starts anew, with one report', () async {
    await start('a', (db) => add(db, 'bread'));
    secrets.kept.clear();
    expect(await start('a', titles), isEmpty);
    expect(heard.errors, [isA<LostKey>()]);
    await start('a', (db) => add(db, 'milk'));
    expect(await start('a', titles), ['milk']);
    expect(heard.errors, hasLength(1));
  });

  for (final (name, damage) in <(String, void Function(File))>[
    ('is not a database', (file) => file.writeAsStringSync('x' * 9000)),
    (
      'has another key',
      (file) => file.writeAsBytesSync(
        file.readAsBytesSync().reversed.toList(),
        flush: true,
      ),
    ),
  ]) {
    test('a file that $name starts anew, with one report', () async {
      await start('a', (db) => add(db, 'bread'));
      damage(File(p.join(folder.path, 'a.db')));
      expect(await start('a', titles), isEmpty);
      expect(heard.errors, hasLength(1));
      expect(await start('a', titles), isEmpty);
      expect(heard.errors, hasLength(1));
    });
  }

  test('a mistake in an update never costs the user the file', () async {
    final old = await files.open('a', OldNotesDatabase.new);
    await old
        .into(old.oldNotes)
        .insert(OldNotesCompanion.insert(title: const Value('bread')));
    await old.close();
    await expectLater(
      files.open('a', _FailingUpdate.new),
      throwsA(isA<Object>()),
    );
    expect(await start('a', titles), ['bread']);
  });

  for (final (name, before) in <(String, Future<void> Function())>[
    ('the first start', () async {}),
    (
      'an update',
      () async {
        final old = await files.open('a', OldNotesDatabase.new);
        await old
            .into(old.oldNotes)
            .insert(OldNotesCompanion.insert(title: const Value('bread')));
        await old.close();
      },
    ),
  ]) {
    test('the app can be killed anywhere in $name', () async {
      Future<void> usable() => start('a', (db) async {
        await add(db, 'milk');
        expect(await titles(db), contains('milk'));
        expect(await db.select(db.outbox).get(), isNotEmpty);
        if (name == 'an update') expect(await titles(db), contains('bread'));
      });

      var kills = 0;
      for (var finished = false; !finished; kills++) {
        await before();
        try {
          final db = await files.open('a', (file) => _Killed(file, kills));
          await db.close();
          finished = true;
        } on Object catch (e) {
          expect('$e', contains('killed'));
        }
        await usable();
        for (final file in folder.listSync()) {
          await file.delete();
        }
        secrets.kept.clear();
      }
      expect(kills, greaterThan(5));

      await before();
      await expectLater(
        files.open('a', _KilledAtTheEnd.new),
        throwsA(isA<Object>()),
      );
      await usable();
      expect(heard.errors, isEmpty);
    });
  }

  test('damage that shows later starts anew the next time', () async {
    await start('a', (db) async {
      for (var i = 0; i < 100; i++) {
        await add(db, '$i ${'x' * 2000}');
      }
    });
    final file = File(p.join(folder.path, 'a.db'));
    final bytes = file.readAsBytesSync();
    bytes.fillRange(bytes.length ~/ 2, bytes.length ~/ 2 + 4096, 7);
    file.writeAsBytesSync(bytes, flush: true);

    await start('a', (db) async {
      await expectLater(titles(db), throwsA(isA<Object>()));
    });
    expect(heard.errors, isEmpty);
    expect(await start('a', titles), isEmpty);
    expect(heard.errors, hasLength(1));
    await start('a', (db) => add(db, 'milk'));
    expect(await start('a', titles), ['milk']);
    expect(heard.errors, hasLength(1));
  });

  test(
    'an update keeps the data, reads all again and notes new fields',
    () async {
      final old = await files.open('a', OldNotesDatabase.new);
      await old
          .into(old.oldNotes)
          .insert(
            OldNotesCompanion.insert(
              id: const Value('1'),
              title: const Value('bread'),
            ),
          );
      await old.delete(old.outbox).go();
      await old.customStatement(
        'update sync_scopes set cursor = 40, is_new = 0',
      );
      await old.customStatement('update sync_clock set complete = 1');
      await old.close();

      await start('a', (db) async {
        expect(await titles(db), ['bread']);
        expect((await db.select(db.syncScopes).getSingle()).cursor, 0);
        final clock = await db
            .customSelect('select complete from sync_clock')
            .getSingle();
        expect(clock.read<bool>('complete'), isTrue);
        expect(await db.select(db.outbox).get(), isEmpty);
        await db
            .update(db.notes)
            .write(const NotesCompanion(mood: Value('happy')));
        expect((await db.select(db.outbox).getSingle()).field, 'mood');
      });
    },
  );
}
