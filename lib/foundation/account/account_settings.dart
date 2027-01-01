import 'package:drift/drift.dart';
import 'package:namaa/foundation/account/about_user.dart';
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

  /// Who the user is. The four answers are read together.
  late final Stream<AboutUser> about =
      (select(accountSettings)..where((s) => s.id.isIn(_aboutNames.map(_id))))
          .watch()
          .map(_about)
          .distinct();

  /// Saves the four answers together. An answer that is left out takes back a
  /// saved one, but not one that this version cannot read.
  Future<void> saveAbout(AboutUser about) => transaction(() async {
    final rows = await (select(
      accountSettings,
    )..where((s) => s.id.isIn(_aboutNames.map(_id)))).get();
    final stored = {for (final row in rows) row.id: row.value};
    final saved = _about(rows);
    final answers = [
      (_firstName, _name(about.firstName), saved.firstName),
      (_familyName, _name(about.familyName), saved.familyName),
      (_gender, about.gender?.name, saved.gender),
      (_birthDate, about.birthDate?.toString(), saved.birthDate),
    ];
    for (final (name, value, readable) in answers) {
      if (value == null ? readable == null : value == stored[_id(name)]) {
        continue;
      }
      await _write(name, value);
    }
  });

  static const _firstName = 'first_name';
  static const _familyName = 'family_name';
  static const _gender = 'gender';
  static const _birthDate = 'birth_date';
  static const _aboutNames = [_firstName, _familyName, _gender, _birthDate];

  AboutUser _about(List<AccountSettingRow> rows) {
    final values = {for (final row in rows) row.id: row.value};
    return AboutUser(
      firstName: _name(values[_id(_firstName)]),
      familyName: _name(values[_id(_familyName)]),
      gender: Gender.values.asNameMap()[values[_id(_gender)]],
      birthDate: BirthDate.tryParse(values[_id(_birthDate)]),
    );
  }

  /// A blank name is a missing one.
  static String? _name(String? name) =>
      name == null || name.trim().isEmpty ? null : name;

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
