// dart format width=80
// ignore_for_file: type=lint
import 'package:drift/drift.dart' as i0;
import 'package:namaa/foundation/sync/sync_tables.drift.dart' as i1;
import 'package:namaa/foundation/account/account_settings.drift.dart' as i2;
import 'package:namaa/core/onboarding/logic/onboarding_draft_store.drift.dart'
    as i3;

abstract class $NamaaDatabase extends i0.GeneratedDatabase {
  $NamaaDatabase(i0.QueryExecutor e) : super(e);
  $NamaaDatabaseManager get managers => $NamaaDatabaseManager(this);
  late final i1.$SyncClockTable syncClock = i1.$SyncClockTable(this);
  late final i1.$OutboxTable outbox = i1.$OutboxTable(this);
  late final i1.$SyncScopesTable syncScopes = i1.$SyncScopesTable(this);
  late final i2.$AccountSettingsTable accountSettings = i2
      .$AccountSettingsTable(this);
  late final i3.$OnboardingDraftsTable onboardingDrafts = i3
      .$OnboardingDraftsTable(this);
  @override
  Iterable<i0.TableInfo<i0.Table, Object?>> get allTables =>
      allSchemaEntities.whereType<i0.TableInfo<i0.Table, Object?>>();
  @override
  List<i0.DatabaseSchemaEntity> get allSchemaEntities => [
    syncClock,
    outbox,
    syncScopes,
    accountSettings,
    onboardingDrafts,
  ];
  @override
  i0.DriftDatabaseOptions get options =>
      const i0.DriftDatabaseOptions(storeDateTimeAsText: true);
}

class $NamaaDatabaseManager {
  final $NamaaDatabase _db;
  $NamaaDatabaseManager(this._db);
  i1.$$SyncClockTableTableManager get syncClock =>
      i1.$$SyncClockTableTableManager(_db, _db.syncClock);
  i1.$$OutboxTableTableManager get outbox =>
      i1.$$OutboxTableTableManager(_db, _db.outbox);
  i1.$$SyncScopesTableTableManager get syncScopes =>
      i1.$$SyncScopesTableTableManager(_db, _db.syncScopes);
  i2.$$AccountSettingsTableTableManager get accountSettings =>
      i2.$$AccountSettingsTableTableManager(_db, _db.accountSettings);
  i3.$$OnboardingDraftsTableTableManager get onboardingDrafts =>
      i3.$$OnboardingDraftsTableTableManager(_db, _db.onboardingDrafts);
}
