// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:get_it/get_it.dart' as _i174;
import 'package:go_router/go_router.dart' as _i583;
import 'package:injectable/injectable.dart' as _i526;
import 'package:namaa/app/account_module.dart' as _i943;
import 'package:namaa/app/navigation/namaa_router.dart' as _i942;
import 'package:namaa/foundation/account/account_cubit.dart' as _i202;
import 'package:namaa/foundation/account/leaked_passwords.dart' as _i865;
import 'package:namaa/foundation/account/sent_codes.dart' as _i145;
import 'package:namaa/foundation/account/server_session.dart' as _i426;
import 'package:namaa/foundation/database/account_files.dart' as _i237;
import 'package:namaa/foundation/database/database_module.dart' as _i574;
import 'package:namaa/foundation/database/secret_store.dart' as _i34;
import 'package:namaa/foundation/environment.dart' as _i1013;
import 'package:namaa/foundation/errors/error_reporter.dart' as _i712;
import 'package:namaa/foundation/settings/device_settings_cubit.dart' as _i1024;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final databaseModule = _$DatabaseModule();
    final accountModule = _$AccountModule();
    final navigationModule = _$NavigationModule();
    gh.lazySingleton<_i865.LeakedPasswords>(() => _i865.LeakedPasswords());
    gh.lazySingleton<_i145.SentCodes>(() => _i145.SentCodes());
    gh.lazySingleton<_i34.SecretStore>(() => databaseModule.secrets);
    gh.lazySingleton<_i426.ServerSession>(
      () => _i426.ServerSession(
        gh<_i1013.NamaaEnvironment>(),
        gh<_i34.SecretStore>(),
        gh<_i712.ErrorReporter>(),
      ),
    );
    await gh.singletonAsync<_i1024.DeviceSettingsCubit>(
      () => _i1024.DeviceSettingsCubit.load(gh<_i712.ErrorReporter>()),
      preResolve: true,
    );
    gh.lazySingleton<_i237.AccountFiles>(
      () => databaseModule.files(
        gh<_i34.SecretStore>(),
        gh<_i712.ErrorReporter>(),
      ),
    );
    gh.lazySingleton<_i202.AccountCubit>(
      () => accountModule.account(
        gh<_i1024.DeviceSettingsCubit>(),
        gh<_i426.ServerSession>(),
        gh<_i237.AccountFiles>(),
        gh<_i712.ErrorReporter>(),
        gh<_i865.LeakedPasswords>(),
        gh<_i145.SentCodes>(),
      ),
    );
    gh.lazySingleton<_i583.GoRouter>(
      () => navigationModule.router(
        gh<_i202.AccountCubit>(),
        gh<_i1024.DeviceSettingsCubit>(),
      ),
    );
    return this;
  }
}

class _$DatabaseModule extends _i574.DatabaseModule {}

class _$AccountModule extends _i943.AccountModule {}

class _$NavigationModule extends _i942.NavigationModule {}
