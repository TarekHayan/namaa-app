import 'package:namaa/foundation/database/secret_store.dart';

/// Secrets for the time of one test.
class MemorySecrets implements SecretStore {
  final Map<String, String> kept = {};

  @override
  Future<String?> read(String name) async => kept[name];

  @override
  Future<void> write(String name, String value) async => kept[name] = value;

  @override
  Future<void> delete(String name) async => kept.remove(name);
}
