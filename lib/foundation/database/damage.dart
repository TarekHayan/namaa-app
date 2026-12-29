import 'package:drift/drift.dart';
import 'package:drift/isolate.dart';
import 'package:sqlite3/sqlite3.dart';

/// Whether [error] says that the file cannot be read, and not that somebody
/// asked it for something wrong.
bool isDamage(Object error) {
  final cause = error is DriftRemoteException ? error.remoteCause : error;
  return cause is DamagedFile ||
      cause is SqliteException &&
          const {
            SqlError.SQLITE_NOTADB,
            SqlError.SQLITE_CORRUPT,
          }.contains(cause.resultCode);
}

/// A part of the file that is not read at the start is damaged.
class DamagedFile implements Exception {
  const DamagedFile();

  @override
  String toString() => 'An account file is damaged; starting anew.';
}

/// Speaks up when a question to the file runs into damage.
class DamageWatch extends QueryInterceptor {
  DamageWatch(this._onDamage);

  final void Function() _onDamage;

  Future<T> _watch<T>(Future<T> answer) =>
      answer.onError((Object error, stack) {
        if (isDamage(error)) _onDamage();
        return Future.error(error, stack);
      });

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _watch(super.runSelect(executor, statement, args));

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _watch(super.runInsert(executor, statement, args));

  @override
  Future<int> runUpdate(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _watch(super.runUpdate(executor, statement, args));

  @override
  Future<int> runDelete(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _watch(super.runDelete(executor, statement, args));

  @override
  Future<void> runCustom(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _watch(super.runCustom(executor, statement, args));

  @override
  Future<void> runBatched(
    QueryExecutor executor,
    BatchedStatements statements,
  ) => _watch(super.runBatched(executor, statements));
}
