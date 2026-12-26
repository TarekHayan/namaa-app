import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:namaa/foundation/database/secret_store.dart';
import 'package:path/path.dart' as p;

/// The place each system has for secrets: the keychain of Apple, the keystore
/// of Android, the data protection of Windows and the keyring of Linux.
class SystemSecrets implements SecretStore {
  const SystemSecrets();

  static const _system = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
    // The newer keychain of the Mac asks for a provisioning profile, without
    // which the app would not start on another Mac.
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
    wOptions: WindowsOptions(useBackwardCompatibility: false),
  );

  @override
  Future<String?> read(String name) => _system.read(key: name);

  @override
  Future<void> write(String name, String value) =>
      _system.write(key: name, value: value);

  @override
  Future<void> delete(String name) => _system.delete(key: name);
}

/// The keyring of Linux, or a file that only the user can read on a computer
/// that has none.
class LinuxSecrets implements SecretStore {
  LinuxSecrets(this._keyring, this._folder);

  final SecretStore _keyring;
  final Future<Directory> Function() _folder;

  @override
  Future<String?> read(String name) async {
    final own = await _file(name);
    if (own.existsSync()) return own.readAsString();
    try {
      return await _keyring.read(name);
    } on PlatformException {
      // A keyring that was used before has the secret, and does not say it.
      if ((await _wasUsed).existsSync()) rethrow;
      return null;
    }
  }

  @override
  Future<void> write(String name, String value) async {
    final own = await _file(name);
    try {
      await _keyring.write(name, value);
    } on PlatformException {
      own.parent.createSync(recursive: true);
      if (!own.existsSync()) {
        own.createSync();
        await Process.run('chmod', ['600', own.path]);
      }
      return own.writeAsStringSync(value, flush: true);
    }
    (await _wasUsed).createSync(recursive: true);
    if (own.existsSync()) own.deleteSync();
  }

  @override
  Future<void> delete(String name) async {
    final own = await _file(name);
    if (own.existsSync()) own.deleteSync();
    try {
      await _keyring.delete(name);
    } on PlatformException {
      if ((await _wasUsed).existsSync()) rethrow;
    }
  }

  Future<File> _file(String name) async =>
      File(p.join((await _folder()).path, 'secrets', name));

  Future<File> get _wasUsed => _file('keyring-was-used');
}
