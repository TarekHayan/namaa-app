import 'package:drift/drift.dart';
import 'package:namaa/app/namaa_database.drift.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft_store.dart';
import 'package:namaa/foundation/account/account_settings.dart';
import 'package:namaa/foundation/sync/sync_schema.dart';
import 'package:namaa/foundation/sync/sync_tables.dart';

/// Everything one account keeps on this device. A Section adds its tables here
/// and nothing else.
///
/// A change of any table raises [schemaVersion] and adds its step to
/// [migration].
@DriftDatabase(
  tables: [SyncClock, Outbox, SyncScopes, AccountSettings, OnboardingDrafts],
)
class NamaaDatabase extends $NamaaDatabase {
  NamaaDatabase(super.executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => syncedMigration(
    this,
    onUpgrade: (m, from, to) async {
      // `sync_clock.complete` came while the version stayed 1, so a file of
      // version 1 may have it or not.
      if (from < 2) {
        final columns = await customSelect('pragma table_info(sync_clock)')
            .get();
        if (columns.every((c) => c.read<String>('name') != 'complete')) {
          await m.addColumn(syncClock, syncClock.complete);
        }
      }
      if (from < 3) await m.createTable(onboardingDrafts);
    },
  );

  @override
  StreamQueryUpdateRules get streamUpdateRules => syncedUpdateRules(this);
}
