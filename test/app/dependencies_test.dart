import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:namaa/app/dependencies.dart';
import 'package:namaa/app/namaa_database.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/environment.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/heard_errors.dart';

/// Who used the app last on this device.
const _someone = '6f1f2f0a-3c57-4b0e-9c0a-2f8a5f0f4a11';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  test('the parts of the app fit together, down to the file', () async {
    final device = Directory.systemTemp.createTempSync('namaa');
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => device.path,
    );
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({'device.account': _someone});
    final heard = HeardErrors();

    await prepareDependencies(
      const NamaaEnvironment(serverUrl: 'http://127.0.0.1:1', serverKey: 'key'),
      heard,
    );
    addTearDown(dependencies.reset);
    expect(dependencies<GoRouter>(), isNotNull);
    final account = dependencies<AccountCubit>();
    await account.open();

    final opened = (account.state as GettingReady).account;
    expect(opened.db, isA<NamaaDatabase>());
    expect(File('${device.path}/accounts/$_someone.db').existsSync(), isTrue);
    expect(
      await const FlutterSecureStorage().read(key: 'file-key-$_someone'),
      isNotNull,
    );
    expect(dependencies<DeviceSettingsCubit>().state.accountId, _someone);
    expect(heard.errors, isEmpty);

    await account.signOut();
    await Supabase.instance.dispose();
    device.deleteSync(recursive: true);
  });
}
