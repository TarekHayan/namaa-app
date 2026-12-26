/// Keeps the few secrets of the app where other programs do not read them: the
/// keys of the files of the accounts, and the session.
abstract interface class SecretStore {
  /// Null when there is none. Throws when the device cannot say, so a secret
  /// that only waits for a password is never taken for lost.
  Future<String?> read(String name);

  Future<void> write(String name, String value);

  Future<void> delete(String name);
}
