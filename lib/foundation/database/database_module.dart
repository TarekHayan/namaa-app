import 'dart:io';

import 'package:injectable/injectable.dart';
import 'package:namaa/foundation/database/account_files.dart';
import 'package:namaa/foundation/database/secret_store.dart';
import 'package:namaa/foundation/database/system_secrets.dart';
import 'package:namaa/foundation/errors/error_reporter.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

@module
abstract class DatabaseModule {
  @lazySingleton
  SecretStore get secrets => Platform.isLinux
      ? LinuxSecrets(const SystemSecrets(), getApplicationSupportDirectory)
      : const SystemSecrets();

  @lazySingleton
  AccountFiles files(SecretStore secrets, ErrorReporter reporter) =>
      AccountFiles(
        () async => Directory(
          p.join((await getApplicationSupportDirectory()).path, 'accounts'),
        ),
        secrets,
        reporter,
      );
}
