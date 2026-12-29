import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

/// What every synchronized table has.
///
/// A Section writes to such a table with Drift as usual: triggers note each
/// changed field, and the synchronization sends it. Its rules:
///
/// - The names of the table and of its columns are a promise to older versions
///   of the app: they are never changed or given a new meaning.
/// - Every column of its own can be null or has a database default, because a
///   record from an older version comes without it.
/// - A row is never really deleted: its [deleted] mark is set, and taken back
///   to undo. It is not replaced by another one either: to write a row that may
///   exist, use `insertOnConflictUpdate`.
/// - A record that two devices can both create gets an id computed from what it
///   is. It holds one thing only, because creating it writes all its fields.
/// - A count is kept as rows that are added up, never as one number.
/// - An enum has an answer for a name that a newer version added.
/// - A row can arrive before the one it points to.
mixin SyncedTable on Table {
  TextColumn get id => text().clientDefault(const Uuid().v4)();

  /// Who can reach the row: the Members of this scope. Without one the row
  /// belongs to the account alone.
  TextColumn get scopeId => text().withDefault(ownAccount)();

  /// The account that created it.
  TextColumn get createdBy => text().withDefault(ownAccount)();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};

  /// Whether the rows can be in a scope that has other Members. A table that
  /// says nothing is private: its rows are in the scope of the account.
  bool get shareable => false;

  /// The columns that never change and are not fields of the record.
  static const fixed = {'id', 'scope_id', 'created_by'};
}

/// The id of the account whose file this is.
const ownAccount = CustomExpression<String>("(account_id())");
