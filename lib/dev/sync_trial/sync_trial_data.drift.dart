// dart format width=80
// ignore_for_file: type=lint
import 'package:drift/drift.dart' as i0;
import 'package:namaa/foundation/sync/sync_tables.drift.dart' as i1;
import 'package:namaa/foundation/account/account_settings.drift.dart' as i2;
import 'package:namaa/dev/sync_trial/sync_trial_data.drift.dart' as i3;
import 'package:namaa/dev/sync_trial/sync_trial_data.dart' as i4;
import 'package:uuid/uuid.dart' as i5;
import 'package:namaa/foundation/sync/synced_table.dart' as i6;
import 'package:drift/src/runtime/query_builder/query_builder.dart' as i7;

typedef $$TrialNotesTableCreateCompanionBuilder =
    i3.TrialNotesCompanion Function({
      i0.Value<String> id,
      i0.Value<String> scopeId,
      i0.Value<String> createdBy,
      i0.Value<bool> deleted,
      i0.Value<String> title,
      i0.Value<bool> done,
      i0.Value<int> createdAt,
      i0.Value<int> rowid,
    });
typedef $$TrialNotesTableUpdateCompanionBuilder =
    i3.TrialNotesCompanion Function({
      i0.Value<String> id,
      i0.Value<String> scopeId,
      i0.Value<String> createdBy,
      i0.Value<bool> deleted,
      i0.Value<String> title,
      i0.Value<bool> done,
      i0.Value<int> createdAt,
      i0.Value<int> rowid,
    });

class $$TrialNotesTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i3.$TrialNotesTable> {
  $$TrialNotesTableFilterComposer({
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

  i0.ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => i0.ColumnFilters(column),
  );
}

class $$TrialNotesTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i3.$TrialNotesTable> {
  $$TrialNotesTableOrderingComposer({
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

  i0.ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => i0.ColumnOrderings(column),
  );
}

class $$TrialNotesTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i3.$TrialNotesTable> {
  $$TrialNotesTableAnnotationComposer({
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

  i0.GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  i0.GeneratedColumn<bool> get done =>
      $composableBuilder(column: $table.done, builder: (column) => column);

  i0.GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$TrialNotesTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i3.$TrialNotesTable,
          i3.TrialNote,
          i3.$$TrialNotesTableFilterComposer,
          i3.$$TrialNotesTableOrderingComposer,
          i3.$$TrialNotesTableAnnotationComposer,
          $$TrialNotesTableCreateCompanionBuilder,
          $$TrialNotesTableUpdateCompanionBuilder,
          (
            i3.TrialNote,
            i0.BaseReferences<
              i0.GeneratedDatabase,
              i3.$TrialNotesTable,
              i3.TrialNote
            >,
          ),
          i3.TrialNote,
          i0.PrefetchHooks Function()
        > {
  $$TrialNotesTableTableManager(
    i0.GeneratedDatabase db,
    i3.$TrialNotesTable table,
  ) : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              i3.$$TrialNotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              i3.$$TrialNotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              i3.$$TrialNotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                i0.Value<String> id = const i0.Value.absent(),
                i0.Value<String> scopeId = const i0.Value.absent(),
                i0.Value<String> createdBy = const i0.Value.absent(),
                i0.Value<bool> deleted = const i0.Value.absent(),
                i0.Value<String> title = const i0.Value.absent(),
                i0.Value<bool> done = const i0.Value.absent(),
                i0.Value<int> createdAt = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i3.TrialNotesCompanion(
                id: id,
                scopeId: scopeId,
                createdBy: createdBy,
                deleted: deleted,
                title: title,
                done: done,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                i0.Value<String> id = const i0.Value.absent(),
                i0.Value<String> scopeId = const i0.Value.absent(),
                i0.Value<String> createdBy = const i0.Value.absent(),
                i0.Value<bool> deleted = const i0.Value.absent(),
                i0.Value<String> title = const i0.Value.absent(),
                i0.Value<bool> done = const i0.Value.absent(),
                i0.Value<int> createdAt = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i3.TrialNotesCompanion.insert(
                id: id,
                scopeId: scopeId,
                createdBy: createdBy,
                deleted: deleted,
                title: title,
                done: done,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<i3.$TrialNotesTable, i3.TrialNote>(table),
                  i0.BaseReferences<
                    i0.GeneratedDatabase,
                    i3.$TrialNotesTable,
                    i3.TrialNote
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TrialNotesTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i3.$TrialNotesTable,
      i3.TrialNote,
      i3.$$TrialNotesTableFilterComposer,
      i3.$$TrialNotesTableOrderingComposer,
      i3.$$TrialNotesTableAnnotationComposer,
      $$TrialNotesTableCreateCompanionBuilder,
      $$TrialNotesTableUpdateCompanionBuilder,
      (
        i3.TrialNote,
        i0.BaseReferences<
          i0.GeneratedDatabase,
          i3.$TrialNotesTable,
          i3.TrialNote
        >,
      ),
      i3.TrialNote,
      i0.PrefetchHooks Function()
    >;

abstract class $TrialDatabase extends i0.GeneratedDatabase {
  $TrialDatabase(i0.QueryExecutor e) : super(e);
  $TrialDatabaseManager get managers => $TrialDatabaseManager(this);
  late final i1.$SyncClockTable syncClock = i1.$SyncClockTable(this);
  late final i1.$OutboxTable outbox = i1.$OutboxTable(this);
  late final i1.$SyncScopesTable syncScopes = i1.$SyncScopesTable(this);
  late final i2.$AccountSettingsTable accountSettings = i2
      .$AccountSettingsTable(this);
  late final i3.$TrialNotesTable trialNotes = i3.$TrialNotesTable(this);
  @override
  Iterable<i0.TableInfo<i0.Table, Object?>> get allTables =>
      allSchemaEntities.whereType<i0.TableInfo<i0.Table, Object?>>();
  @override
  List<i0.DatabaseSchemaEntity> get allSchemaEntities => [
    syncClock,
    outbox,
    syncScopes,
    accountSettings,
    trialNotes,
  ];
  @override
  i0.DriftDatabaseOptions get options =>
      const i0.DriftDatabaseOptions(storeDateTimeAsText: true);
}

class $TrialDatabaseManager {
  final $TrialDatabase _db;
  $TrialDatabaseManager(this._db);
  i1.$$SyncClockTableTableManager get syncClock =>
      i1.$$SyncClockTableTableManager(_db, _db.syncClock);
  i1.$$OutboxTableTableManager get outbox =>
      i1.$$OutboxTableTableManager(_db, _db.outbox);
  i1.$$SyncScopesTableTableManager get syncScopes =>
      i1.$$SyncScopesTableTableManager(_db, _db.syncScopes);
  i2.$$AccountSettingsTableTableManager get accountSettings =>
      i2.$$AccountSettingsTableTableManager(_db, _db.accountSettings);
  i3.$$TrialNotesTableTableManager get trialNotes =>
      i3.$$TrialNotesTableTableManager(_db, _db.trialNotes);
}

class $TrialNotesTable extends i4.TrialNotes
    with i0.TableInfo<$TrialNotesTable, i3.TrialNote> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrialNotesTable(this.attachedDatabase, [this._alias]);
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
  static const i0.VerificationMeta _titleMeta = const i0.VerificationMeta(
    'title',
  );
  @override
  late final i0.GeneratedColumn<String> title = i0.GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const i7.Constant(''),
  );
  static const i0.VerificationMeta _doneMeta = const i0.VerificationMeta(
    'done',
  );
  @override
  late final i0.GeneratedColumn<bool> done = i0.GeneratedColumn<bool>(
    'done',
    aliasedName,
    false,
    type: i0.DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: i0.GeneratedColumn.constraintIsAlways(
      'CHECK ("done" IN (0, 1))',
    ),
    defaultValue: const i7.Constant(false),
  );
  static const i0.VerificationMeta _createdAtMeta = const i0.VerificationMeta(
    'createdAt',
  );
  @override
  late final i0.GeneratedColumn<int> createdAt = i0.GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const i7.Constant(0),
  );
  @override
  List<i0.GeneratedColumn> get $columns => [
    id,
    scopeId,
    createdBy,
    deleted,
    title,
    done,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'trial_notes';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i3.TrialNote> instance, {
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
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('done')) {
      context.handle(
        _doneMeta,
        done.isAcceptableOrUnknown(data['done']!, _doneMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {id};
  @override
  i3.TrialNote map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i3.TrialNote(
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
      title: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      done: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.bool,
        data['${effectivePrefix}done'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $TrialNotesTable createAlias(String alias) {
    return $TrialNotesTable(attachedDatabase, alias);
  }
}

class TrialNote extends i0.DataClass implements i0.Insertable<i3.TrialNote> {
  final String id;

  /// Who can reach the row: the Members of this scope. Without one the row
  /// belongs to the account alone.
  final String scopeId;

  /// The account that created it.
  final String createdBy;
  final bool deleted;
  final String title;
  final bool done;
  final int createdAt;
  const TrialNote({
    required this.id,
    required this.scopeId,
    required this.createdBy,
    required this.deleted,
    required this.title,
    required this.done,
    required this.createdAt,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['id'] = i0.Variable<String>(id);
    map['scope_id'] = i0.Variable<String>(scopeId);
    map['created_by'] = i0.Variable<String>(createdBy);
    map['deleted'] = i0.Variable<bool>(deleted);
    map['title'] = i0.Variable<String>(title);
    map['done'] = i0.Variable<bool>(done);
    map['created_at'] = i0.Variable<int>(createdAt);
    return map;
  }

  i3.TrialNotesCompanion toCompanion(bool nullToAbsent) {
    return i3.TrialNotesCompanion(
      id: i0.Value(id),
      scopeId: i0.Value(scopeId),
      createdBy: i0.Value(createdBy),
      deleted: i0.Value(deleted),
      title: i0.Value(title),
      done: i0.Value(done),
      createdAt: i0.Value(createdAt),
    );
  }

  factory TrialNote.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return TrialNote(
      id: serializer.fromJson<String>(json['id']),
      scopeId: serializer.fromJson<String>(json['scopeId']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      title: serializer.fromJson<String>(json['title']),
      done: serializer.fromJson<bool>(json['done']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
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
      'title': serializer.toJson<String>(title),
      'done': serializer.toJson<bool>(done),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  i3.TrialNote copyWith({
    String? id,
    String? scopeId,
    String? createdBy,
    bool? deleted,
    String? title,
    bool? done,
    int? createdAt,
  }) => i3.TrialNote(
    id: id ?? this.id,
    scopeId: scopeId ?? this.scopeId,
    createdBy: createdBy ?? this.createdBy,
    deleted: deleted ?? this.deleted,
    title: title ?? this.title,
    done: done ?? this.done,
    createdAt: createdAt ?? this.createdAt,
  );
  TrialNote copyWithCompanion(i3.TrialNotesCompanion data) {
    return TrialNote(
      id: data.id.present ? data.id.value : this.id,
      scopeId: data.scopeId.present ? data.scopeId.value : this.scopeId,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      title: data.title.present ? data.title.value : this.title,
      done: data.done.present ? data.done.value : this.done,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrialNote(')
          ..write('id: $id, ')
          ..write('scopeId: $scopeId, ')
          ..write('createdBy: $createdBy, ')
          ..write('deleted: $deleted, ')
          ..write('title: $title, ')
          ..write('done: $done, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, scopeId, createdBy, deleted, title, done, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i3.TrialNote &&
          other.id == this.id &&
          other.scopeId == this.scopeId &&
          other.createdBy == this.createdBy &&
          other.deleted == this.deleted &&
          other.title == this.title &&
          other.done == this.done &&
          other.createdAt == this.createdAt);
}

class TrialNotesCompanion extends i0.UpdateCompanion<i3.TrialNote> {
  final i0.Value<String> id;
  final i0.Value<String> scopeId;
  final i0.Value<String> createdBy;
  final i0.Value<bool> deleted;
  final i0.Value<String> title;
  final i0.Value<bool> done;
  final i0.Value<int> createdAt;
  final i0.Value<int> rowid;
  const TrialNotesCompanion({
    this.id = const i0.Value.absent(),
    this.scopeId = const i0.Value.absent(),
    this.createdBy = const i0.Value.absent(),
    this.deleted = const i0.Value.absent(),
    this.title = const i0.Value.absent(),
    this.done = const i0.Value.absent(),
    this.createdAt = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  });
  TrialNotesCompanion.insert({
    this.id = const i0.Value.absent(),
    this.scopeId = const i0.Value.absent(),
    this.createdBy = const i0.Value.absent(),
    this.deleted = const i0.Value.absent(),
    this.title = const i0.Value.absent(),
    this.done = const i0.Value.absent(),
    this.createdAt = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  });
  static i0.Insertable<i3.TrialNote> custom({
    i0.Expression<String>? id,
    i0.Expression<String>? scopeId,
    i0.Expression<String>? createdBy,
    i0.Expression<bool>? deleted,
    i0.Expression<String>? title,
    i0.Expression<bool>? done,
    i0.Expression<int>? createdAt,
    i0.Expression<int>? rowid,
  }) {
    return i0.RawValuesInsertable({
      if (id != null) 'id': id,
      if (scopeId != null) 'scope_id': scopeId,
      if (createdBy != null) 'created_by': createdBy,
      if (deleted != null) 'deleted': deleted,
      if (title != null) 'title': title,
      if (done != null) 'done': done,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  i3.TrialNotesCompanion copyWith({
    i0.Value<String>? id,
    i0.Value<String>? scopeId,
    i0.Value<String>? createdBy,
    i0.Value<bool>? deleted,
    i0.Value<String>? title,
    i0.Value<bool>? done,
    i0.Value<int>? createdAt,
    i0.Value<int>? rowid,
  }) {
    return i3.TrialNotesCompanion(
      id: id ?? this.id,
      scopeId: scopeId ?? this.scopeId,
      createdBy: createdBy ?? this.createdBy,
      deleted: deleted ?? this.deleted,
      title: title ?? this.title,
      done: done ?? this.done,
      createdAt: createdAt ?? this.createdAt,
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
    if (title.present) {
      map['title'] = i0.Variable<String>(title.value);
    }
    if (done.present) {
      map['done'] = i0.Variable<bool>(done.value);
    }
    if (createdAt.present) {
      map['created_at'] = i0.Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = i0.Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrialNotesCompanion(')
          ..write('id: $id, ')
          ..write('scopeId: $scopeId, ')
          ..write('createdBy: $createdBy, ')
          ..write('deleted: $deleted, ')
          ..write('title: $title, ')
          ..write('done: $done, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}
