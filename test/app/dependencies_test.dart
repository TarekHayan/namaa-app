import 'dart:convert';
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

/// The session of that person, as the device keeps it. Without one the account
/// would close, as it does when the server has ended the session.
String _session() {
  String part(Object it) => base64Url.encode(utf8.encode(jsonEncode(it)));
  final ends = DateTime.now().add(const Duration(hours: 1));
  final pass = [
    part({'alg': 'HS256', 'typ': 'JWT'}),
    part({'sub': _someone, 'exp': ends.millisecondsSinceEpoch ~/ 1000}),
    part('unsigned'),
  ];
  return jsonEncode({
    'access_token': pass.join('.'),
    'refresh_token': 'refresh',
    'token_type': 'bearer',
    'expires_in': 3600,
    'user': {
      'id': _someone,
      'aud': 'authenticated',
      'app_metadata': <String, Object>{},
      'user_metadata': <String, Object>{},
      'created_at': '2026-12-29T00:00:00Z',
    },
  });
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  test('the parts of the app fit together, down to the file', () async {
    final device = Directory.systemTemp.createTempSync('namaa');
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => device.path,
    );
    FlutterSecureStorage.setMockInitialValues({'session': _session()});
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
