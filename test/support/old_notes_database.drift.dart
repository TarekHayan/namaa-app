// dart format width=80
// ignore_for_file: type=lint
import 'package:drift/drift.dart' as i0;
import 'package:namaa/foundation/sync/sync_tables.drift.dart' as i1;
import 'package:namaa/foundation/account/account_settings.drift.dart' as i2;

import 'old_notes_database.drift.dart' as i3;
import 'old_notes_database.dart' as i4;

import 'package:uuid/uuid.dart' as i5;
import 'package:namaa/foundation/sync/synced_table.dart' as i6;
import 'package:drift/src/runtime/query_builder/query_builder.dart' as i7;

typedef $$OldNotesTableCreateCompanionBuilder = i3.OldNotesCompanion Function({
  i0.Value<String> id,
  i0.Value<String> scopeId,
  i0.Value<String> createdBy,
  i0.Value<bool> deleted,
  i0.Value<String> title,
  i0.Value<String?> body,
  i0.Value<bool> done,
  i0.Value<double> weight,
  i0.Value<int> rowid,
});
typedef $$OldNotesTableUpdateCompanionBuilder = i3.OldNotesCompanion Function({
  i0.Value<String> id,
  i0.Value<String> scopeId,
  i0.Value<String> createdBy,
  i0.Value<bool> deleted,
  i0.Value<String> title,
  i0.Value<String?> body,
  i0.Value<bool> done,
  i0.Value<double> weight,
  i0.Value<int> rowid,
});

class $$OldNotesTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i3.$OldNotesTable> {
  $$OldNotesTableFilterComposer({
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

  i0.ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<double> get weight => $composableBuilder(
    column: $table.weight,
    builder: (column) => i0.ColumnFilters(column),
  );
}

class $$OldNotesTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i3.$OldNotesTable> {
  $$OldNotesTableOrderingComposer({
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

  i0.ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<double> get weight => $composableBuilder(
    column: $table.weight,
    builder: (column) => i0.ColumnOrderings(column),
  );
}

class $$OldNotesTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i3.$OldNotesTable> {
  $$OldNotesTableAnnotationComposer({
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

  i0.GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  i0.GeneratedColumn<bool> get done =>
      $composableBuilder(column: $table.done, builder: (column) => column);

  i0.GeneratedColumn<double> get weight =>
      $composableBuilder(column: $table.weight, builder: (column) => column);
}

class $$OldNotesTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i3.$OldNotesTable,
          i3.OldNote,
          i3.$$OldNotesTableFilterComposer,
          i3.$$OldNotesTableOrderingComposer,
          i3.$$OldNotesTableAnnotationComposer,
          $$OldNotesTableCreateCompanionBuilder,
          $$OldNotesTableUpdateCompanionBuilder,
          (
            i3.OldNote,
            i0.BaseReferences<
              i0.GeneratedDatabase,
              i3.$OldNotesTable,
              i3.OldNote
            >,
          ),
          i3.OldNote,
          i0.PrefetchHooks Function()
        > {
  $$OldNotesTableTableManager(i0.GeneratedDatabase db, i3.$OldNotesTable table)
    : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              i3.$$OldNotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              i3.$$OldNotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              i3.$$OldNotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                i0.Value<String> id = const i0.Value.absent(),
                i0.Value<String> scopeId = const i0.Value.absent(),
                i0.Value<String> createdBy = const i0.Value.absent(),
                i0.Value<bool> deleted = const i0.Value.absent(),
                i0.Value<String> title = const i0.Value.absent(),
                i0.Value<String?> body = const i0.Value.absent(),
                i0.Value<bool> done = const i0.Value.absent(),
                i0.Value<double> weight = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i3.OldNotesCompanion(
                id: id,
                scopeId: scopeId,
                createdBy: createdBy,
                deleted: deleted,
                title: title,
                body: body,
                done: done,
                weight: weight,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                i0.Value<String> id = const i0.Value.absent(),
                i0.Value<String> scopeId = const i0.Value.absent(),
                i0.Value<String> createdBy = const i0.Value.absent(),
                i0.Value<bool> deleted = const i0.Value.absent(),
                i0.Value<String> title = const i0.Value.absent(),
                i0.Value<String?> body = const i0.Value.absent(),
                i0.Value<bool> done = const i0.Value.absent(),
                i0.Value<double> weight = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i3.OldNotesCompanion.insert(
                id: id,
                scopeId: scopeId,
                createdBy: createdBy,
                deleted: deleted,
                title: title,
                body: body,
                done: done,
                weight: weight,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<i3.$OldNotesTable, i3.OldNote>(table),
                  i0.BaseReferences<
                    i0.GeneratedDatabase,
                    i3.$OldNotesTable,
                    i3.OldNote
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OldNotesTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i3.$OldNotesTable,
      i3.OldNote,
      i3.$$OldNotesTableFilterComposer,
      i3.$$OldNotesTableOrderingComposer,
      i3.$$OldNotesTableAnnotationComposer,
      $$OldNotesTableCreateCompanionBuilder,
      $$OldNotesTableUpdateCompanionBuilder,
      (
        i3.OldNote,
        i0.BaseReferences<i0.GeneratedDatabase, i3.$OldNotesTable, i3.OldNote>,
      ),
      i3.OldNote,
      i0.PrefetchHooks Function()
    >;

abstract class $OldNotesDatabase extends i0.GeneratedDatabase {
  $OldNotesDatabase(i0.QueryExecutor e) : super(e);
  $OldNotesDatabaseManager get managers => $OldNotesDatabaseManager(this);
  late final i1.$SyncClockTable syncClock = i1.$SyncClockTable(this);
  late final i1.$OutboxTable outbox = i1.$OutboxTable(this);
  late final i1.$SyncScopesTable syncScopes = i1.$SyncScopesTable(this);
  late final i2.$AccountSettingsTable accountSettings = i2
      .$AccountSettingsTable(this);
  late final i3.$OldNotesTable oldNotes = i3.$OldNotesTable(this);
  @override
  Iterable<i0.TableInfo<i0.Table, Object?>> get allTables =>
      allSchemaEntities.whereType<i0.TableInfo<i0.Table, Object?>>();
  @override
  List<i0.DatabaseSchemaEntity> get allSchemaEntities => [
    syncClock,
    outbox,
    syncScopes,
    accountSettings,
    oldNotes,
  ];
  @override
  i0.DriftDatabaseOptions get options =>
      const i0.DriftDatabaseOptions(storeDateTimeAsText: true);
}

class $OldNotesDatabaseManager {
  final $OldNotesDatabase _db;
  $OldNotesDatabaseManager(this._db);
  i1.$$SyncClockTableTableManager get syncClock =>
      i1.$$SyncClockTableTableManager(_db, _db.syncClock);
  i1.$$OutboxTableTableManager get outbox =>
      i1.$$OutboxTableTableManager(_db, _db.outbox);
  i1.$$SyncScopesTableTableManager get syncScopes =>
      i1.$$SyncScopesTableTableManager(_db, _db.syncScopes);
  i2.$$AccountSettingsTableTableManager get accountSettings =>
      i2.$$AccountSettingsTableTableManager(_db, _db.accountSettings);
  i3.$$OldNotesTableTableManager get oldNotes =>
      i3.$$OldNotesTableTableManager(_db, _db.oldNotes);
}

class $OldNotesTable extends i4.OldNotes
    with i0.TableInfo<$OldNotesTable, i3.OldNote> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OldNotesTable(this.attachedDatabase, [this._alias]);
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
  static const i0.VerificationMeta _bodyMeta = const i0.VerificationMeta(
    'body',
  );
  @override
  late final i0.GeneratedColumn<String> body = i0.GeneratedColumn<String>(
    'body',
    aliasedName,
    true,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const i0.VerificationMeta _weightMeta = const i0.VerificationMeta(
    'weight',
  );
  @override
  late final i0.GeneratedColumn<double> weight = i0.GeneratedColumn<double>(
    'weight',
    aliasedName,
    false,
    type: i0.DriftSqlType.double,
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
    body,
    done,
    weight,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notes';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i3.OldNote> instance, {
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
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    }
    if (data.containsKey('done')) {
      context.handle(
        _doneMeta,
        done.isAcceptableOrUnknown(data['done']!, _doneMeta),
      );
    }
    if (data.containsKey('weight')) {
      context.handle(
        _weightMeta,
        weight.isAcceptableOrUnknown(data['weight']!, _weightMeta),
      );
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {id};
  @override
  i3.OldNote map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i3.OldNote(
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
      body: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}body'],
      ),
      done: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.bool,
        data['${effectivePrefix}done'],
      )!,
      weight: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.double,
        data['${effectivePrefix}weight'],
      )!,
    );
  }

  @override
  $OldNotesTable createAlias(String alias) {
    return $OldNotesTable(attachedDatabase, alias);
  }
}

class OldNote extends i0.DataClass implements i0.Insertable<i3.OldNote> {
  final String id;

  /// Who can reach the row: the Members of this scope. Without one the row
  /// belongs to the account alone.
  final String scopeId;

  /// The account that created it.
  final String createdBy;
  final bool deleted;
  final String title;
  final String? body;
  final bool done;
  final double weight;
  const OldNote({
    required this.id,
    required this.scopeId,
    required this.createdBy,
    required this.deleted,
    required this.title,
    this.body,
    required this.done,
    required this.weight,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['id'] = i0.Variable<String>(id);
    map['scope_id'] = i0.Variable<String>(scopeId);
    map['created_by'] = i0.Variable<String>(createdBy);
    map['deleted'] = i0.Variable<bool>(deleted);
    map['title'] = i0.Variable<String>(title);
    if (!nullToAbsent || body != null) {
      map['body'] = i0.Variable<String>(body);
    }
    map['done'] = i0.Variable<bool>(done);
    map['weight'] = i0.Variable<double>(weight);
    return map;
  }

  i3.OldNotesCompanion toCompanion(bool nullToAbsent) {
    return i3.OldNotesCompanion(
      id: i0.Value(id),
      scopeId: i0.Value(scopeId),
      createdBy: i0.Value(createdBy),
      deleted: i0.Value(deleted),
      title: i0.Value(title),
      body: body == null && nullToAbsent
          ? const i0.Value.absent()
          : i0.Value(body),
      done: i0.Value(done),
      weight: i0.Value(weight),
    );
  }

  factory OldNote.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return OldNote(
      id: serializer.fromJson<String>(json['id']),
      scopeId: serializer.fromJson<String>(json['scopeId']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      title: serializer.fromJson<String>(json['title']),
      body: serializer.fromJson<String?>(json['body']),
      done: serializer.fromJson<bool>(json['done']),
      weight: serializer.fromJson<double>(json['weight']),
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
      'body': serializer.toJson<String?>(body),
      'done': serializer.toJson<bool>(done),
      'weight': serializer.toJson<double>(weight),
    };
  }

  i3.OldNote copyWith({
    String? id,
    String? scopeId,
    String? createdBy,
    bool? deleted,
    String? title,
    i0.Value<String?> body = const i0.Value.absent(),
    bool? done,
    double? weight,
  }) => i3.OldNote(
    id: id ?? this.id,
    scopeId: scopeId ?? this.scopeId,
    createdBy: createdBy ?? this.createdBy,
    deleted: deleted ?? this.deleted,
    title: title ?? this.title,
    body: body.present ? body.value : this.body,
    done: done ?? this.done,
    weight: weight ?? this.weight,
  );
  OldNote copyWithCompanion(i3.OldNotesCompanion data) {
    return OldNote(
      id: data.id.present ? data.id.value : this.id,
      scopeId: data.scopeId.present ? data.scopeId.value : this.scopeId,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      done: data.done.present ? data.done.value : this.done,
      weight: data.weight.present ? data.weight.value : this.weight,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OldNote(')
          ..write('id: $id, ')
          ..write('scopeId: $scopeId, ')
          ..write('createdBy: $createdBy, ')
          ..write('deleted: $deleted, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('done: $done, ')
          ..write('weight: $weight')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, scopeId, createdBy, deleted, title, body, done, weight);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i3.OldNote &&
          other.id == this.id &&
          other.scopeId == this.scopeId &&
          other.createdBy == this.createdBy &&
          other.deleted == this.deleted &&
          other.title == this.title &&
          other.body == this.body &&
          other.done == this.done &&
          other.weight == this.weight);
}

class OldNotesCompanion extends i0.UpdateCompanion<i3.OldNote> {
  final i0.Value<String> id;
  final i0.Value<String> scopeId;
  final i0.Value<String> createdBy;
  final i0.Value<bool> deleted;
  final i0.Value<String> title;
  final i0.Value<String?> body;
  final i0.Value<bool> done;
  final i0.Value<double> weight;
  final i0.Value<int> rowid;
  const OldNotesCompanion({
    this.id = const i0.Value.absent(),
    this.scopeId = const i0.Value.absent(),
    this.createdBy = const i0.Value.absent(),
    this.deleted = const i0.Value.absent(),
    this.title = const i0.Value.absent(),
    this.body = const i0.Value.absent(),
    this.done = const i0.Value.absent(),
    this.weight = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  });
  OldNotesCompanion.insert({
    this.id = const i0.Value.absent(),
    this.scopeId = const i0.Value.absent(),
    this.createdBy = const i0.Value.absent(),
    this.deleted = const i0.Value.absent(),
    this.title = const i0.Value.absent(),
    this.body = const i0.Value.absent(),
    this.done = const i0.Value.absent(),
    this.weight = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  });
  static i0.Insertable<i3.OldNote> custom({
    i0.Expression<String>? id,
    i0.Expression<String>? scopeId,
    i0.Expression<String>? createdBy,
    i0.Expression<bool>? deleted,
    i0.Expression<String>? title,
    i0.Expression<String>? body,
    i0.Expression<bool>? done,
    i0.Expression<double>? weight,
    i0.Expression<int>? rowid,
  }) {
    return i0.RawValuesInsertable({
      if (id != null) 'id': id,
      if (scopeId != null) 'scope_id': scopeId,
      if (createdBy != null) 'created_by': createdBy,
      if (deleted != null) 'deleted': deleted,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (done != null) 'done': done,
      if (weight != null) 'weight': weight,
      if (rowid != null) 'rowid': rowid,
    });
  }

  i3.OldNotesCompanion copyWith({
    i0.Value<String>? id,
    i0.Value<String>? scopeId,
    i0.Value<String>? createdBy,
    i0.Value<bool>? deleted,
    i0.Value<String>? title,
    i0.Value<String?>? body,
    i0.Value<bool>? done,
    i0.Value<double>? weight,
    i0.Value<int>? rowid,
  }) {
    return i3.OldNotesCompanion(
      id: id ?? this.id,
      scopeId: scopeId ?? this.scopeId,
      createdBy: createdBy ?? this.createdBy,
      deleted: deleted ?? this.deleted,
      title: title ?? this.title,
      body: body ?? this.body,
      done: done ?? this.done,
      weight: weight ?? this.weight,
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
    if (body.present) {
      map['body'] = i0.Variable<String>(body.value);
    }
    if (done.present) {
      map['done'] = i0.Variable<bool>(done.value);
    }
    if (weight.present) {
      map['weight'] = i0.Variable<double>(weight.value);
    }
    if (rowid.present) {
      map['rowid'] = i0.Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OldNotesCompanion(')
          ..write('id: $id, ')
          ..write('scopeId: $scopeId, ')
          ..write('createdBy: $createdBy, ')
          ..write('deleted: $deleted, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('done: $done, ')
          ..write('weight: $weight, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}
