import 'package:drift/drift.dart';
import 'package:namaa/foundation/account/account_settings.dart';
import 'package:namaa/foundation/sync/sync_schema.dart';
import 'package:namaa/foundation/sync/sync_tables.dart';
import 'package:namaa/foundation/sync/synced_table.dart';

import 'old_notes_database.drift.dart';

/// The table of `notes_database.dart` before the update.
@DataClassName('OldNote')
class OldNotes extends Table with SyncedTable {
  @override
  bool get shareable => true;
  @override
  String get tableName => 'notes';
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get body => text().nullable()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  RealColumn get weight => real().withDefault(const Constant(0))();
}

@DriftDatabase(
  tables: [SyncClock, Outbox, SyncScopes, AccountSettings, OldNotes],
)
class OldNotesDatabase extends $OldNotesDatabase {
  OldNotesDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => syncedMigration(this);

  @override
  StreamQueryUpdateRules get streamUpdateRules => syncedUpdateRules(this);
}
