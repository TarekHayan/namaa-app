import 'package:injectable/injectable.dart';
import 'package:namaa/app/namaa_database.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/leaked_passwords.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/account/server_session.dart';
import 'package:namaa/foundation/database/account_files.dart';
import 'package:namaa/foundation/errors/error_reporter.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';

/// Gives the accounts the database of the app, which the foundation does not
/// know.
@module
abstract class AccountModule {
  @lazySingleton
  AccountCubit account(
    DeviceSettingsCubit settings,
    ServerSession session,
    AccountFiles files,
    ErrorReporter reporter,
    LeakedPasswords leaked,
    SentCodes codes,
  ) => AccountCubit(
    settings: settings,
    session: session,
    files: files,
    build: NamaaDatabase.new,
    reporter: reporter,
    leaked: leaked,
    codes: codes,
  );
}
