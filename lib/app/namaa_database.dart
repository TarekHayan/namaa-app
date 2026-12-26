import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:namaa/app/namaa_database.drift.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_settings.dart';
import 'package:namaa/foundation/account/server_session.dart';
import 'package:namaa/foundation/database/account_files.dart';
import 'package:namaa/foundation/errors/error_reporter.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';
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

@module
abstract class AccountModule {
  @lazySingleton
  AccountCubit account(
    DeviceSettingsCubit settings,
    ServerSession session,
    AccountFiles files,
    ErrorReporter reporter,
  ) => AccountCubit(
    settings: settings,
    session: session,
    files: files,
    build: NamaaDatabase.new,
    reporter: reporter,
  );
}
