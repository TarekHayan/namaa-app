import 'package:namaa/foundation/database/secret_store.dart';

/// Secrets for the time of one test.
class MemorySecrets implements SecretStore {
  final Map<String, String> kept = {};

  /// Names that cannot be read now.
  final Set<String> unreadable = {};

  @override
  Future<String?> read(String name) async =>
      unreadable.contains(name) ? throw StateError('no secrets') : kept[name];

  @override
  Future<void> write(String name, String value) async => kept[name] = value;

  @override
  Future<void> delete(String name) async => kept.remove(name);
}
