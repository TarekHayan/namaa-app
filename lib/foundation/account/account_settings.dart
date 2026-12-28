import 'package:drift/drift.dart';
import 'package:namaa/foundation/account/account_settings.drift.dart';
import 'package:namaa/foundation/sync/synced_table.dart';
import 'package:uuid/uuid.dart';

/// What the user chose for all their devices. Each setting is a row of its own,
/// so choosing one never overwrites another.
@DataClassName('AccountSettingRow')
class AccountSettings extends Table with SyncedTable {
  TextColumn get value => text().nullable()();
}

@DriftAccessor(tables: [AccountSettings])
class AccountSettingsStore extends DatabaseAccessor<GeneratedDatabase>
    with $AccountSettingsStoreMixin {
  AccountSettingsStore(super.db, this._accountId);

  final String _accountId;

  /// Null while the user follows the language of each device.
  late final Stream<String?> language = _watch('language');

  Future<void> setLanguage(String? language) => _write('language', language);

  /// Every device computes the same id for the same setting.
  String _id(String name) => const Uuid().v5(_accountId, 'setting:$name');

  Stream<String?> _watch(String name) =>
      (select(accountSettings)..where((s) => s.id.equals(_id(name))))
          .watchSingleOrNull()
          .map((row) => row?.value)
          .distinct();

  Future<void> _write(String name, String? value) => into(accountSettings)
      .insertOnConflictUpdate(
        AccountSettingsCompanion.insert(
          id: Value(_id(name)),
          value: Value(value),
        ),
      );
}
