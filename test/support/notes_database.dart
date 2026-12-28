import 'package:drift/drift.dart';
import 'package:namaa/foundation/account/account_settings.dart';
import 'package:namaa/foundation/sync/sync_schema.dart';
import 'package:namaa/foundation/sync/sync_tables.dart';
import 'package:namaa/foundation/sync/synced_table.dart';

import 'notes_database.drift.dart';

/// Stands for the table of a Section.
class Notes extends Table with SyncedTable {
  @override
  bool get shareable => true;
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get body => text().nullable()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  RealColumn get weight => real().withDefault(const Constant(0))();

  /// Came with the second version of the app.
  TextColumn get mood => text().nullable()();
}

@DriftDatabase(tables: [SyncClock, Outbox, SyncScopes, AccountSettings, Notes])
class NotesDatabase extends $NotesDatabase {
  NotesDatabase(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => syncedMigration(
    this,
    onUpgrade: (m, _, _) => m.addColumn(notes, notes.mood),
  );

  @override
  StreamQueryUpdateRules get streamUpdateRules => syncedUpdateRules(this);
}
