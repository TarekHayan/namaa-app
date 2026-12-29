import 'package:drift/drift.dart';
import 'package:namaa/foundation/sync/sync_tables.dart';
import 'package:namaa/foundation/sync/synced_table.dart';
import 'package:sqlite3/common.dart';

/// The tables of [db] that are synchronized.
Iterable<TableInfo> syncedTables(GeneratedDatabase db) =>
    db.allTables.whereType<SyncedTable>().cast();

/// The columns of [table] that travel, by the names they have on the server.
Iterable<String> syncedFields(TableInfo table) => table.$columns
    .map((column) => column.name)
    .where((name) => !SyncedTable.fixed.contains(name));

/// Creates and updates the tables of [db] with all that synchronizing them
/// needs. Writing in [onUpgrade] is not noted as an edit of the user.
///
/// It happens as a whole or not at all: the app can be killed at any moment,
/// and has to open again after that.
MigrationStrategy syncedMigration(
  GeneratedDatabase db, {
  OnUpgrade? onUpgrade,
}) => MigrationStrategy(
  onCreate: (m) => db.transaction(() async {
    await m.createAll();
    await db.customStatement('insert into sync_clock default values');
    await _finish(db);
  }),
  onUpgrade: (m, from, to) => db.transaction(() async {
    await _dropTriggers(db);
    await onUpgrade?.call(m, from, to);
    final kinds = [for (final table in syncedTables(db)) table.actualTableName];
    await db.customStatement(
      'delete from outbox where kind not in (${kinds.map((k) => "'$k'").join(', ')})',
    );
    // Everything is read again: what this version did not know before may be
    // on the server.
    await db.customStatement('update sync_scopes set cursor = 0');
    await _finish(db);
  }),
);

Future<void> _finish(GeneratedDatabase db) async {
  for (final table in syncedTables(db)) {
    _check(table);
    for (final trigger in syncTriggers(table)) {
      await db.customStatement(trigger);
    }
  }
  // Drift writes it too, but only after the changes are saved.
  await db.customStatement('pragma user_version = ${db.schemaVersion}');
}

/// The triggers write to the outbox, so whoever watches it has to hear.
StreamQueryUpdateRules syncedUpdateRules(GeneratedDatabase db) =>
    StreamQueryUpdateRules([
      for (final table in syncedTables(db))
        WritePropagation(
          on: TableUpdateQuery.onTable(table),
          result: const [TableUpdate('outbox')],
        ),
    ]);

/// What notes the edits of [table].
///
/// See [addAccountFunctions] for `now_ms()` and `account_id()`.
List<String> syncTriggers(TableInfo table) {
  final kind = table.actualTableName;
  final fields = syncedFields(table).toList();
  const quiet = '(select applying from sync_clock) = 0';
  const tick = 'update sync_clock set last = max(now_ms() + ahead, last + 1);';
  String note(String field, [String when = 'true']) =>
      "insert into outbox (kind, id, field, scope_id, time) "
      "select '$kind', new.id, '$field', new.scope_id, last "
      'from sync_clock where $when '
      'on conflict (kind, id, field) '
      'do update set time = excluded.time, refused = null;';
  String changed(String field) => 'new."$field" is not old."$field"';
  return [
    'create trigger sync_${kind}_insert after insert on "$kind" '
        'when $quiet begin '
        '$tick '
        'insert into sync_scopes (id, is_new) values (new.scope_id, 1) '
        'on conflict (id) do nothing; '
        '${note(Outbox.whole)} '
        'end',
    'create trigger sync_${kind}_update after update on "$kind" '
        'when $quiet and (${fields.map(changed).join(' or ')}) begin '
        '$tick '
        '${fields.map((field) => note(field, changed(field))).join(' ')} '
        // Smaller now, perhaps, so the whole record is tried again.
        "update outbox set refused = null where kind = '$kind' "
        'and id = new.id and refused is not null; '
        'end',
    'create trigger sync_${kind}_fixed before update of '
        '${SyncedTable.fixed.join(', ')} on "$kind" '
        'when $quiet and (${SyncedTable.fixed.map(changed).join(' or ')}) '
        "begin select raise(abort, 'the id, scope and author stay'); end",
    if (!(table as SyncedTable).shareable)
      'create trigger sync_${kind}_private before insert on "$kind" '
          'when $quiet and new.scope_id is not account_id() '
          "begin select raise(abort, 'this table is private'); end",
    'create trigger sync_${kind}_delete before delete on "$kind" '
        'when $quiet '
        "begin select raise(abort, 'mark it deleted instead'); end",
  ];
}

/// What the tables and the triggers need from the file.
void addAccountFunctions(
  CommonDatabase raw,
  String accountId, {
  int Function() now = deviceClock,
}) => raw
  // Without it a row that replaces another one deletes it unnoticed.
  ..execute('pragma recursive_triggers = on')
  ..createFunction(
    functionName: 'account_id',
    argumentCount: const AllowedArgumentCount(0),
    deterministic: true,
    directOnly: false,
    function: (_) => accountId,
  )
  ..createFunction(
    functionName: 'now_ms',
    argumentCount: const AllowedArgumentCount(0),
    directOnly: false,
    function: (_) => now(),
  );

/// Milliseconds since 1970.
int deviceClock() => DateTime.now().millisecondsSinceEpoch;

Future<void> _dropTriggers(GeneratedDatabase db) async {
  final triggers = await db
      .customSelect(
        "select name from sqlite_master "
        "where type = 'trigger' and name like 'sync\\_%' escape '\\'",
      )
      .get();
  for (final trigger in triggers) {
    await db.customStatement('drop trigger "${trigger.read<String>('name')}"');
  }
}

/// A table that breaks a rule of [SyncedTable] stops the developer at once.
void _check(TableInfo table) {
  for (final column in table.$columns) {
    if (column.type == DriftSqlType.blob) {
      throw StateError(
        '${column.name} of ${table.actualTableName}: bytes do not travel.',
      );
    }
    if (column.name == 'id' || column.$nullable) continue;
    if (column.defaultValue != null) continue;
    throw StateError(
      'Column ${column.name} of ${table.actualTableName} needs a database '
      'default, or has to accept null.',
    );
  }
}
