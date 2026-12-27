import 'package:drift/drift.dart';
import 'package:namaa/app/namaa_database.drift.dart';
import 'package:namaa/foundation/account/account_settings.dart';
import 'package:namaa/foundation/sync/sync_schema.dart';
import 'package:namaa/foundation/sync/sync_tables.dart';

/// Everything one account keeps on this device. A Section adds its tables here
/// and nothing else.
@DriftDatabase(tables: [SyncClock, Outbox, SyncScopes, AccountSettings])
class NamaaDatabase extends $NamaaDatabase {
  NamaaDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => syncedMigration(this);

  @override
  StreamQueryUpdateRules get streamUpdateRules => syncedUpdateRules(this);
}
