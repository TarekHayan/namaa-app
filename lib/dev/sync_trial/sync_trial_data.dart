import 'dart:io';

import 'package:drift/drift.dart';
import 'package:namaa/dev/sync_trial/sync_trial_data.drift.dart';
import 'package:namaa/foundation/account/account_settings.dart';
import 'package:namaa/foundation/database/account_files.dart';
import 'package:namaa/foundation/database/secret_store.dart';
import 'package:namaa/foundation/errors/error_reporter.dart';
import 'package:namaa/foundation/sync/sync_schema.dart';
import 'package:namaa/foundation/sync/sync_tables.dart';
import 'package:namaa/foundation/sync/synced_table.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Stands for the first table of a Section.
class TrialNotes extends Table with SyncedTable {
  @override
  bool get shareable => true;
  TextColumn get title => text().withDefault(const Constant(''))();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();
}

@DriftDatabase(
  tables: [SyncClock, Outbox, SyncScopes, AccountSettings, TrialNotes],
)
class TrialDatabase extends $TrialDatabase {
  TrialDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => syncedMigration(this);

  @override
  StreamQueryUpdateRules get streamUpdateRules => syncedUpdateRules(this);

  /// What the scope has, the oldest first.
  Stream<List<TrialNote>> notes(String scope) =>
      (select(trialNotes)
            ..where((n) => n.scopeId.equals(scope) & n.deleted.not())
            ..orderBy([
              (n) => OrderingTerm(expression: n.createdAt),
              (n) => OrderingTerm(expression: n.id),
            ]))
          .watch();

  /// The scopes that the account shares with others, also when all their notes
  /// are deleted.
  Stream<List<String>> sharedScopes(String account) =>
      (selectOnly(trialNotes, distinct: true)
            ..addColumns([trialNotes.scopeId])
            ..where(trialNotes.scopeId.equals(account).not()))
          .map((row) => row.read(trialNotes.scopeId)!)
          .watch();

  Future<void> add(String scope, String title) => into(trialNotes).insert(
    TrialNotesCompanion.insert(
      scopeId: Value(scope),
      title: Value(title),
      createdAt: Value(DateTime.now().millisecondsSinceEpoch),
    ),
  );

  Future<void> change(TrialNote note, TrialNotesCompanion change) =>
      (update(trialNotes)..where((n) => n.id.equals(note.id))).write(change);
}

/// Apart from the files of the real app, which has no such table.
AccountFiles trialFiles(SecretStore secrets, ErrorReporter reporter) =>
    AccountFiles(
      () async => Directory(
        p.join((await getApplicationSupportDirectory()).path, 'sync-trial'),
      ),
      secrets,
      reporter,
    );
