import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/foundation/database/secret_store.dart';
import 'package:namaa/foundation/database/system_secrets.dart';
import 'package:path/path.dart' as p;

import '../../support/memory_secrets.dart';

/// A keyring that is there, or not.
class _Keyring extends MemorySecrets {
  bool answers = true;

  T _ask<T>(T Function() work) =>
      answers ? work() : throw PlatformException(code: 'Libsecret error');

  @override
  Future<String?> read(String name) async => _ask(() => kept[name]);

  @override
  Future<void> write(String name, String value) async =>
      _ask(() => kept[name] = value);

  @override
  Future<void> delete(String name) async => _ask(() => kept.remove(name));
}

void main() {
  late Directory folder;
  late _Keyring keyring;
  late SecretStore secrets;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('namaa_secrets_');
    addTearDown(() => folder.deleteSync(recursive: true));
    keyring = _Keyring();
    secrets = LinuxSecrets(keyring, () async => folder);
  });

  File file(String name) => File(p.join(folder.path, 'secrets', name));

  test('the keyring keeps the secrets where there is one', () async {
    expect(await secrets.read('key'), isNull);
    await secrets.write('key', 'one');
    expect(keyring.kept, {'key': 'one'});
    expect(file('key').existsSync(), isFalse);
    expect(await secrets.read('key'), 'one');
    await secrets.delete('key');
    expect(await secrets.read('key'), isNull);
  });

  test('a file keeps them where there is no keyring', () async {
    keyring.answers = false;
    expect(await secrets.read('key'), isNull);
    await secrets.write('key', 'one');
    await secrets.write('key', 'two');
    expect(await secrets.read('key'), 'two');
    if (!Platform.isWindows) {
      expect(file('key').statSync().modeString(), 'rw-------');
    }
    await secrets.delete('key');
    expect(await secrets.read('key'), isNull);
    expect(file('key').existsSync(), isFalse);
  });

  test('a secret moves into the keyring when one comes', () async {
    keyring.answers = false;
    await secrets.write('key', 'one');
    keyring.answers = true;
    expect(await secrets.read('key'), 'one');
    await secrets.write('key', 'two');
    expect(keyring.kept, {'key': 'two'});
    expect(file('key').existsSync(), isFalse);
    expect(await secrets.read('key'), 'two');
  });

  test('a keyring that does not answer is not an empty one', () async {
    await secrets.write('key', 'one');
    keyring.answers = false;
    await expectLater(secrets.read('key'), throwsA(isA<PlatformException>()));
    await expectLater(secrets.delete('key'), throwsA(isA<PlatformException>()));
  });
}
