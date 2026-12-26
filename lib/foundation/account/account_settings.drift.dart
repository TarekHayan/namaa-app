// dart format width=80
// ignore_for_file: type=lint
import 'package:drift/drift.dart' as i0;
import 'package:drift/src/runtime/api/runtime_api.dart' as i1;
import 'package:namaa/foundation/account/account_settings.drift.dart' as i2;
import 'package:drift/internal/modular.dart' as i3;
import 'package:namaa/foundation/account/account_settings.dart' as i4;
import 'package:uuid/uuid.dart' as i5;
import 'package:namaa/foundation/sync/synced_table.dart' as i6;
import 'package:drift/src/runtime/query_builder/query_builder.dart' as i7;

typedef $$AccountSettingsTableCreateCompanionBuilder =
    i2.AccountSettingsCompanion Function({
      i0.Value<String> id,
      i0.Value<String> scopeId,
      i0.Value<String> createdBy,
      i0.Value<bool> deleted,
      i0.Value<String?> value,
      i0.Value<int> rowid,
    });
typedef $$AccountSettingsTableUpdateCompanionBuilder =
    i2.AccountSettingsCompanion Function({
      i0.Value<String> id,
      i0.Value<String> scopeId,
      i0.Value<String> createdBy,
      i0.Value<bool> deleted,
      i0.Value<String?> value,
      i0.Value<int> rowid,
    });

class $$AccountSettingsTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i2.$AccountSettingsTable> {
  $$AccountSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get scopeId => $composableBuilder(
    column: $table.scopeId,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => i0.ColumnFilters(column),
  );
}

class $$AccountSettingsTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i2.$AccountSettingsTable> {
  $$AccountSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get scopeId => $composableBuilder(
    column: $table.scopeId,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => i0.ColumnOrderings(column),
  );
}

class $$AccountSettingsTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i2.$AccountSettingsTable> {
  $$AccountSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  i0.GeneratedColumn<String> get scopeId =>
      $composableBuilder(column: $table.scopeId, builder: (column) => column);

  i0.GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  i0.GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  i0.GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AccountSettingsTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i2.$AccountSettingsTable,
          i2.AccountSettingRow,
          i2.$$AccountSettingsTableFilterComposer,
          i2.$$AccountSettingsTableOrderingComposer,
          i2.$$AccountSettingsTableAnnotationComposer,
          $$AccountSettingsTableCreateCompanionBuilder,
          $$AccountSettingsTableUpdateCompanionBuilder,
          (
            i2.AccountSettingRow,
            i0.BaseReferences<
              i0.GeneratedDatabase,
              i2.$AccountSettingsTable,
              i2.AccountSettingRow
            >,
          ),
          i2.AccountSettingRow,
          i0.PrefetchHooks Function()
        > {
  $$AccountSettingsTableTableManager(
    i0.GeneratedDatabase db,
    i2.$AccountSettingsTable table,
  ) : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              i2.$$AccountSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              i2.$$AccountSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => i2
              .$$AccountSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                i0.Value<String> id = const i0.Value.absent(),
                i0.Value<String> scopeId = const i0.Value.absent(),
                i0.Value<String> createdBy = const i0.Value.absent(),
                i0.Value<bool> deleted = const i0.Value.absent(),
                i0.Value<String?> value = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i2.AccountSettingsCompanion(
                id: id,
                scopeId: scopeId,
                createdBy: createdBy,
                deleted: deleted,
                value: value,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                i0.Value<String> id = const i0.Value.absent(),
                i0.Value<String> scopeId = const i0.Value.absent(),
                i0.Value<String> createdBy = const i0.Value.absent(),
                i0.Value<bool> deleted = const i0.Value.absent(),
                i0.Value<String?> value = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i2.AccountSettingsCompanion.insert(
                id: id,
                scopeId: scopeId,
                createdBy: createdBy,
                deleted: deleted,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<i2.$AccountSettingsTable, i2.AccountSettingRow>(
                    table,
                  ),
                  i0.BaseReferences<
                    i0.GeneratedDatabase,
                    i2.$AccountSettingsTable,
                    i2.AccountSettingRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AccountSettingsTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i2.$AccountSettingsTable,
      i2.AccountSettingRow,
      i2.$$AccountSettingsTableFilterComposer,
      i2.$$AccountSettingsTableOrderingComposer,
      i2.$$AccountSettingsTableAnnotationComposer,
      $$AccountSettingsTableCreateCompanionBuilder,
      $$AccountSettingsTableUpdateCompanionBuilder,
      (
        i2.AccountSettingRow,
        i0.BaseReferences<
          i0.GeneratedDatabase,
          i2.$AccountSettingsTable,
          i2.AccountSettingRow
        >,
      ),
      i2.AccountSettingRow,
      i0.PrefetchHooks Function()
    >;

mixin $AccountSettingsStoreMixin on i0.DatabaseAccessor<i1.GeneratedDatabase> {
  i2.$AccountSettingsTable get accountSettings =>
      i3.ReadDatabaseContainer(attachedDatabase)
          .resultSet<i2.$AccountSettingsTable>('account_settings');
  AccountSettingsStoreManager get managers => AccountSettingsStoreManager(this);
}

class AccountSettingsStoreManager {
  final $AccountSettingsStoreMixin _db;
  AccountSettingsStoreManager(this._db);
  i2.$$AccountSettingsTableTableManager get accountSettings =>
      i2.$$AccountSettingsTableTableManager(
        _db.attachedDatabase,
        _db.accountSettings,
      );
}

class $AccountSettingsTable extends i4.AccountSettings
    with i0.TableInfo<$AccountSettingsTable, i2.AccountSettingRow> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountSettingsTable(this.attachedDatabase, [this._alias]);
  static const i0.VerificationMeta _idMeta = const i0.VerificationMeta('id');
  @override
  late final i0.GeneratedColumn<String> id = i0.GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: const i5.Uuid().v4,
  );
  static const i0.VerificationMeta _scopeIdMeta = const i0.VerificationMeta(
    'scopeId',
  );
  @override
  late final i0.GeneratedColumn<String> scopeId = i0.GeneratedColumn<String>(
    'scope_id',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: i6.ownAccount,
  );
  static const i0.VerificationMeta _createdByMeta = const i0.VerificationMeta(
    'createdBy',
  );
  @override
  late final i0.GeneratedColumn<String> createdBy = i0.GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: i6.ownAccount,
  );
  static const i0.VerificationMeta _deletedMeta = const i0.VerificationMeta(
    'deleted',
  );
  @override
  late final i0.GeneratedColumn<bool> deleted = i0.GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: i0.DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: i0.GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const i7.Constant(false),
  );
  static const i0.VerificationMeta _valueMeta = const i0.VerificationMeta(
    'value',
  );
  @override
  late final i0.GeneratedColumn<String> value = i0.GeneratedColumn<String>(
    'value',
    aliasedName,
    true,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<i0.GeneratedColumn> get $columns => [
    id,
    scopeId,
    createdBy,
    deleted,
    value,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'account_settings';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i2.AccountSettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = i0.VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('scope_id')) {
      context.handle(
        _scopeIdMeta,
        scopeId.isAcceptableOrUnknown(data['scope_id']!, _scopeIdMeta),
      );
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {id};
  @override
  i2.AccountSettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i2.AccountSettingRow(
      id: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      scopeId: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}scope_id'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      value: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}value'],
      ),
    );
  }

  @override
  $AccountSettingsTable createAlias(String alias) {
    return $AccountSettingsTable(attachedDatabase, alias);
  }
}

class AccountSettingRow extends i0.DataClass
    implements i0.Insertable<i2.AccountSettingRow> {
  final String id;

  /// Who can reach the row: the Members of this scope. Without one the row
  /// belongs to the account alone.
  final String scopeId;

  /// The account that created it.
  final String createdBy;
  final bool deleted;
  final String? value;
  const AccountSettingRow({
    required this.id,
    required this.scopeId,
    required this.createdBy,
    required this.deleted,
    this.value,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['id'] = i0.Variable<String>(id);
    map['scope_id'] = i0.Variable<String>(scopeId);
    map['created_by'] = i0.Variable<String>(createdBy);
    map['deleted'] = i0.Variable<bool>(deleted);
    if (!nullToAbsent || value != null) {
      map['value'] = i0.Variable<String>(value);
    }
    return map;
  }

  i2.AccountSettingsCompanion toCompanion(bool nullToAbsent) {
    return i2.AccountSettingsCompanion(
      id: i0.Value(id),
      scopeId: i0.Value(scopeId),
      createdBy: i0.Value(createdBy),
      deleted: i0.Value(deleted),
      value: value == null && nullToAbsent
          ? const i0.Value.absent()
          : i0.Value(value),
    );
  }

  factory AccountSettingRow.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return AccountSettingRow(
      id: serializer.fromJson<String>(json['id']),
      scopeId: serializer.fromJson<String>(json['scopeId']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      value: serializer.fromJson<String?>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'scopeId': serializer.toJson<String>(scopeId),
      'createdBy': serializer.toJson<String>(createdBy),
      'deleted': serializer.toJson<bool>(deleted),
      'value': serializer.toJson<String?>(value),
    };
  }

  i2.AccountSettingRow copyWith({
    String? id,
    String? scopeId,
    String? createdBy,
    bool? deleted,
    i0.Value<String?> value = const i0.Value.absent(),
  }) => i2.AccountSettingRow(
    id: id ?? this.id,
    scopeId: scopeId ?? this.scopeId,
    createdBy: createdBy ?? this.createdBy,
    deleted: deleted ?? this.deleted,
    value: value.present ? value.value : this.value,
  );
  AccountSettingRow copyWithCompanion(i2.AccountSettingsCompanion data) {
    return AccountSettingRow(
      id: data.id.present ? data.id.value : this.id,
      scopeId: data.scopeId.present ? data.scopeId.value : this.scopeId,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountSettingRow(')
          ..write('id: $id, ')
          ..write('scopeId: $scopeId, ')
          ..write('createdBy: $createdBy, ')
          ..write('deleted: $deleted, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, scopeId, createdBy, deleted, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i2.AccountSettingRow &&
          other.id == this.id &&
          other.scopeId == this.scopeId &&
          other.createdBy == this.createdBy &&
          other.deleted == this.deleted &&
          other.value == this.value);
}

class AccountSettingsCompanion
    extends i0.UpdateCompanion<i2.AccountSettingRow> {
  final i0.Value<String> id;
  final i0.Value<String> scopeId;
  final i0.Value<String> createdBy;
  final i0.Value<bool> deleted;
  final i0.Value<String?> value;
  final i0.Value<int> rowid;
  const AccountSettingsCompanion({
    this.id = const i0.Value.absent(),
    this.scopeId = const i0.Value.absent(),
    this.createdBy = const i0.Value.absent(),
    this.deleted = const i0.Value.absent(),
    this.value = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  });
  AccountSettingsCompanion.insert({
    this.id = const i0.Value.absent(),
    this.scopeId = const i0.Value.absent(),
    this.createdBy = const i0.Value.absent(),
    this.deleted = const i0.Value.absent(),
    this.value = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  });
  static i0.Insertable<i2.AccountSettingRow> custom({
    i0.Expression<String>? id,
    i0.Expression<String>? scopeId,
    i0.Expression<String>? createdBy,
    i0.Expression<bool>? deleted,
    i0.Expression<String>? value,
    i0.Expression<int>? rowid,
  }) {
    return i0.RawValuesInsertable({
      if (id != null) 'id': id,
      if (scopeId != null) 'scope_id': scopeId,
      if (createdBy != null) 'created_by': createdBy,
      if (deleted != null) 'deleted': deleted,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  i2.AccountSettingsCompanion copyWith({
    i0.Value<String>? id,
    i0.Value<String>? scopeId,
    i0.Value<String>? createdBy,
    i0.Value<bool>? deleted,
    i0.Value<String?>? value,
    i0.Value<int>? rowid,
  }) {
    return i2.AccountSettingsCompanion(
      id: id ?? this.id,
      scopeId: scopeId ?? this.scopeId,
      createdBy: createdBy ?? this.createdBy,
      deleted: deleted ?? this.deleted,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    if (id.present) {
      map['id'] = i0.Variable<String>(id.value);
    }
    if (scopeId.present) {
      map['scope_id'] = i0.Variable<String>(scopeId.value);
    }
    if (createdBy.present) {
      map['created_by'] = i0.Variable<String>(createdBy.value);
    }
    if (deleted.present) {
      map['deleted'] = i0.Variable<bool>(deleted.value);
    }
    if (value.present) {
      map['value'] = i0.Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = i0.Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountSettingsCompanion(')
          ..write('id: $id, ')
          ..write('scopeId: $scopeId, ')
          ..write('createdBy: $createdBy, ')
          ..write('deleted: $deleted, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}
