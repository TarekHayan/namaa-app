import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/app/namaa_database.dart';
import 'package:namaa/foundation/account/account_settings.dart';
import 'package:namaa/foundation/sync/sync_schema.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

const _account = '6f1c2b9a-3d4e-4f5a-8b6c-7d8e9f0a1b2c';

/// The tables of version 3: each column as `name type notnull default`.
const _version3 = <String, List<String>>{
  'account_settings': [
    'id TEXT 1 null',
    'scope_id TEXT 1 (account_id())',
    'created_by TEXT 1 (account_id())',
    'deleted INTEGER 1 0',
    'value TEXT 0 null',
  ],
  'onboarding_drafts': [
    'id INTEGER 1 0',
    'step TEXT 1 null',
    'first_name TEXT 1 null',
    'family_name TEXT 1 null',
    'gender TEXT 0 null',
    'day TEXT 1 null',
    'month TEXT 1 null',
    'year TEXT 1 null',
  ],
  'outbox': [
    'kind TEXT 1 null',
    'id TEXT 1 null',
    'field TEXT 1 null',
    'scope_id TEXT 1 null',
    'time INTEGER 1 null',
    'refused TEXT 0 null',
  ],
  'sync_clock': [
    'id INTEGER 1 0',
    'ahead INTEGER 1 0',
    'last INTEGER 1 0',
    'applying INTEGER 1 0',
    'complete INTEGER 1 0',
  ],
  'sync_scopes': ['id TEXT 1 null', 'cursor INTEGER 1 0', 'is_new INTEGER 1 0'],
};

void main() {
  // The app has one open at a time.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory folder;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('namaa_database_');
    addTearDown(() => folder.delete(recursive: true));
  });

  File file(String name) => File(p.join(folder.path, '$name.db'));

  NamaaDatabase open(String name) => NamaaDatabase(
    NativeDatabase(
      file(name),
      setup: (raw) => addAccountFunctions(raw, _account),
    ),
  );

  R onRaw<R>(String name, R Function(Database raw) use) {
    final raw = sqlite3.open(file(name).path);
    addAccountFunctions(raw, _account);
    try {
      return use(raw);
    } finally {
      raw.close();
    }
  }

  Future<bool> complete(NamaaDatabase db) async {
    final clock = await db
        .customSelect('select complete from sync_clock')
        .getSingle();
    return clock.read<bool>('complete');
  }

  List<String> columns(Database raw, String table) => [
    for (final c in raw.select('pragma table_info("$table")'))
      '${c['name']} ${c['type']} ${c['notnull']} ${c['dflt_value']}',
  ];

  List<String> names(Database raw, String type) => [
    for (final row in raw.select(
      'select name from sqlite_master where type = ? order by name',
      [type],
    ))
      row['name'] as String,
  ];

  Map<String, List<String>> tables(Database raw) => {
    for (final table in names(raw, 'table')) table: columns(raw, table),
  };

  /// Everything the file is made of.
  Object shape(String name) => onRaw(
    name,
    (raw) => {
      'tables': tables(raw),
      'indexes': names(raw, 'index'),
      'triggers': names(raw, 'trigger'),
    },
  );

  /// A file of version 1 with a language that was not sent yet.
  Future<void> makeVersion1(String name, {required bool withComplete}) async {
    final db = open(name);
    await AccountSettingsStore(db, _account).setLanguage('ar');
    await db.customStatement('update sync_clock set complete = 1');
    await db.close();
    onRaw(name, (raw) {
      if (!withComplete) {
        raw.execute('alter table sync_clock drop column complete');
      }
      raw.execute('drop table onboarding_drafts');
      raw.execute('pragma user_version = 1');
    });
  }

  for (final withComplete in [false, true]) {
    final shapeName = withComplete ? 'with' : 'without';
    test('a version 1 file $shapeName `complete` is upgraded', () async {
      await makeVersion1('old', withComplete: withComplete);

      final db = open('old');
      expect(await complete(db), withComplete);
      expect(await AccountSettingsStore(db, _account).language.first, 'ar');
      expect(await db.select(db.outbox).get(), hasLength(1));
      await db.close();
      expect(onRaw('old', (raw) => raw.userVersion), 3);
    });
  }

  test('a version 2 file with an unsent edit opens with everything', () async {
    var db = open('old');
    await AccountSettingsStore(db, _account).setLanguage('ar');
    await db.customStatement('update sync_clock set complete = 1');
    final unsent = await db.select(db.outbox).get();
    await db.close();
    onRaw('old', (raw) {
      raw.execute('drop table onboarding_drafts');
      raw.execute('pragma user_version = 2');
    });

    db = open('old');
    expect(await AccountSettingsStore(db, _account).language.first, 'ar');
    expect(await db.select(db.outbox).get(), unsent);
    expect(unsent, hasLength(1));
    expect(await complete(db), isTrue);
    expect(await db.select(db.onboardingDrafts).get(), isEmpty);
    await db.close();
    expect(onRaw('old', (raw) => raw.userVersion), 3);

    db = open('new');
    await complete(db);
    await db.close();
    expect(shape('old'), shape('new'));
  });

  test('an upgraded file is the same as a new one', () async {
    await makeVersion1('old', withComplete: false);
    for (final name in ['old', 'new']) {
      final db = open(name);
      await complete(db);
      await db.close();
    }
    expect(shape('old'), shape('new'));
  });

  test('the tables are those of version 3', () async {
    final db = open('new');
    await complete(db);
    await db.close();
    expect(
      onRaw('new', tables),
      _version3,
      reason:
          'A table changed. Raise NamaaDatabase.schemaVersion, add the upgrade '
          'step to its migration, and only then update this literal.',
    );
  });
}
