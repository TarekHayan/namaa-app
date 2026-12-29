import 'package:drift/drift.dart';

/// The one row that gives every edit its time.
@DataClassName('SyncClockRow')
class SyncClock extends Table {
  IntColumn get id => integer().withDefault(const Constant(0))();

  /// What the server's clock is ahead of this device's, in milliseconds.
  IntColumn get ahead => integer().withDefault(const Constant(0))();

  /// The latest time that was given or seen. The next edit is later.
  IntColumn get last => integer().withDefault(const Constant(0))();

  /// The synchronization is writing what the server said: these are not edits
  /// of the user.
  BoolColumn get applying => boolean().withDefault(const Constant(false))();

  /// All that the server had for the account has arrived here once.
  BoolColumn get complete => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// The fields that were changed here and are not on the server yet.
@DataClassName('OutboxRow')
class Outbox extends Table {
  TextColumn get kind => text()();
  TextColumn get id => text()();

  /// The changed field, or [whole] for a new record.
  TextColumn get field => text()();
  TextColumn get scopeId => text()();
  IntColumn get time => integer()();

  /// Why the server did not take it. It is tried again when the app starts.
  TextColumn get refused => text().nullable()();

  @override
  Set<Column> get primaryKey => {kind, id, field};

  static const whole = '*';
}

/// The scopes on this device, and how far each was read. It belongs to the
/// synchronization, which changes it without telling the streams: a Section
/// knows its scopes from its own records.
@DataClassName('SyncScopeRow')
class SyncScopes extends Table {
  TextColumn get id => text()();
  IntColumn get cursor => integer().withDefault(const Constant(0))();

  /// It was created here and the server has not heard of it.
  BoolColumn get isNew => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}
