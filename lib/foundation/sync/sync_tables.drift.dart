// dart format width=80
// ignore_for_file: type=lint
import 'package:drift/drift.dart' as i0;
import 'package:namaa/foundation/sync/sync_tables.drift.dart' as i1;
import 'package:namaa/foundation/sync/sync_tables.dart' as i2;
import 'package:drift/src/runtime/query_builder/query_builder.dart' as i3;

typedef $$SyncClockTableCreateCompanionBuilder =
    i1.SyncClockCompanion Function({
      i0.Value<int> id,
      i0.Value<int> ahead,
      i0.Value<int> last,
      i0.Value<bool> applying,
      i0.Value<bool> complete,
    });
typedef $$SyncClockTableUpdateCompanionBuilder =
    i1.SyncClockCompanion Function({
      i0.Value<int> id,
      i0.Value<int> ahead,
      i0.Value<int> last,
      i0.Value<bool> applying,
      i0.Value<bool> complete,
    });

class $$SyncClockTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SyncClockTable> {
  $$SyncClockTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<int> get ahead => $composableBuilder(
    column: $table.ahead,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<int> get last => $composableBuilder(
    column: $table.last,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<bool> get applying => $composableBuilder(
    column: $table.applying,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<bool> get complete => $composableBuilder(
    column: $table.complete,
    builder: (column) => i0.ColumnFilters(column),
  );
}

class $$SyncClockTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SyncClockTable> {
  $$SyncClockTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<int> get ahead => $composableBuilder(
    column: $table.ahead,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<int> get last => $composableBuilder(
    column: $table.last,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<bool> get applying => $composableBuilder(
    column: $table.applying,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<bool> get complete => $composableBuilder(
    column: $table.complete,
    builder: (column) => i0.ColumnOrderings(column),
  );
}

class $$SyncClockTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SyncClockTable> {
  $$SyncClockTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  i0.GeneratedColumn<int> get ahead =>
      $composableBuilder(column: $table.ahead, builder: (column) => column);

  i0.GeneratedColumn<int> get last =>
      $composableBuilder(column: $table.last, builder: (column) => column);

  i0.GeneratedColumn<bool> get applying =>
      $composableBuilder(column: $table.applying, builder: (column) => column);

  i0.GeneratedColumn<bool> get complete =>
      $composableBuilder(column: $table.complete, builder: (column) => column);
}

class $$SyncClockTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i1.$SyncClockTable,
          i1.SyncClockRow,
          i1.$$SyncClockTableFilterComposer,
          i1.$$SyncClockTableOrderingComposer,
          i1.$$SyncClockTableAnnotationComposer,
          $$SyncClockTableCreateCompanionBuilder,
          $$SyncClockTableUpdateCompanionBuilder,
          (
            i1.SyncClockRow,
            i0.BaseReferences<
              i0.GeneratedDatabase,
              i1.$SyncClockTable,
              i1.SyncClockRow
            >,
          ),
          i1.SyncClockRow,
          i0.PrefetchHooks Function()
        > {
  $$SyncClockTableTableManager(
    i0.GeneratedDatabase db,
    i1.$SyncClockTable table,
  ) : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              i1.$$SyncClockTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              i1.$$SyncClockTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              i1.$$SyncClockTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                i0.Value<int> id = const i0.Value.absent(),
                i0.Value<int> ahead = const i0.Value.absent(),
                i0.Value<int> last = const i0.Value.absent(),
                i0.Value<bool> applying = const i0.Value.absent(),
                i0.Value<bool> complete = const i0.Value.absent(),
              }) => i1.SyncClockCompanion(
                id: id,
                ahead: ahead,
                last: last,
                applying: applying,
                complete: complete,
              ),
          createCompanionCallback:
              ({
                i0.Value<int> id = const i0.Value.absent(),
                i0.Value<int> ahead = const i0.Value.absent(),
                i0.Value<int> last = const i0.Value.absent(),
                i0.Value<bool> applying = const i0.Value.absent(),
                i0.Value<bool> complete = const i0.Value.absent(),
              }) => i1.SyncClockCompanion.insert(
                id: id,
                ahead: ahead,
                last: last,
                applying: applying,
                complete: complete,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<i1.$SyncClockTable, i1.SyncClockRow>(table),
                  i0.BaseReferences<
                    i0.GeneratedDatabase,
                    i1.$SyncClockTable,
                    i1.SyncClockRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncClockTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i1.$SyncClockTable,
      i1.SyncClockRow,
      i1.$$SyncClockTableFilterComposer,
      i1.$$SyncClockTableOrderingComposer,
      i1.$$SyncClockTableAnnotationComposer,
      $$SyncClockTableCreateCompanionBuilder,
      $$SyncClockTableUpdateCompanionBuilder,
      (
        i1.SyncClockRow,
        i0.BaseReferences<
          i0.GeneratedDatabase,
          i1.$SyncClockTable,
          i1.SyncClockRow
        >,
      ),
      i1.SyncClockRow,
      i0.PrefetchHooks Function()
    >;
typedef $$OutboxTableCreateCompanionBuilder = i1.OutboxCompanion Function({
  required String kind,
  required String id,
  required String field,
  required String scopeId,
  required int time,
  i0.Value<String?> refused,
  i0.Value<int> rowid,
});
typedef $$OutboxTableUpdateCompanionBuilder = i1.OutboxCompanion Function({
  i0.Value<String> kind,
  i0.Value<String> id,
  i0.Value<String> field,
  i0.Value<String> scopeId,
  i0.Value<int> time,
  i0.Value<String?> refused,
  i0.Value<int> rowid,
});

class $$OutboxTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$OutboxTable> {
  $$OutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get field => $composableBuilder(
    column: $table.field,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get scopeId => $composableBuilder(
    column: $table.scopeId,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<int> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get refused => $composableBuilder(
    column: $table.refused,
    builder: (column) => i0.ColumnFilters(column),
  );
}

class $$OutboxTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$OutboxTable> {
  $$OutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get field => $composableBuilder(
    column: $table.field,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get scopeId => $composableBuilder(
    column: $table.scopeId,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<int> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get refused => $composableBuilder(
    column: $table.refused,
    builder: (column) => i0.ColumnOrderings(column),
  );
}

class $$OutboxTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$OutboxTable> {
  $$OutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  i0.GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  i0.GeneratedColumn<String> get field =>
      $composableBuilder(column: $table.field, builder: (column) => column);

  i0.GeneratedColumn<String> get scopeId =>
      $composableBuilder(column: $table.scopeId, builder: (column) => column);

  i0.GeneratedColumn<int> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  i0.GeneratedColumn<String> get refused =>
      $composableBuilder(column: $table.refused, builder: (column) => column);
}

class $$OutboxTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i1.$OutboxTable,
          i1.OutboxRow,
          i1.$$OutboxTableFilterComposer,
          i1.$$OutboxTableOrderingComposer,
          i1.$$OutboxTableAnnotationComposer,
          $$OutboxTableCreateCompanionBuilder,
          $$OutboxTableUpdateCompanionBuilder,
          (
            i1.OutboxRow,
            i0.BaseReferences<
              i0.GeneratedDatabase,
              i1.$OutboxTable,
              i1.OutboxRow
            >,
          ),
          i1.OutboxRow,
          i0.PrefetchHooks Function()
        > {
  $$OutboxTableTableManager(i0.GeneratedDatabase db, i1.$OutboxTable table)
    : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              i1.$$OutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              i1.$$OutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              i1.$$OutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                i0.Value<String> kind = const i0.Value.absent(),
                i0.Value<String> id = const i0.Value.absent(),
                i0.Value<String> field = const i0.Value.absent(),
                i0.Value<String> scopeId = const i0.Value.absent(),
                i0.Value<int> time = const i0.Value.absent(),
                i0.Value<String?> refused = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i1.OutboxCompanion(
                kind: kind,
                id: id,
                field: field,
                scopeId: scopeId,
                time: time,
                refused: refused,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String kind,
                required String id,
                required String field,
                required String scopeId,
                required int time,
                i0.Value<String?> refused = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i1.OutboxCompanion.insert(
                kind: kind,
                id: id,
                field: field,
                scopeId: scopeId,
                time: time,
                refused: refused,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<i1.$OutboxTable, i1.OutboxRow>(table),
                  i0.BaseReferences<
                    i0.GeneratedDatabase,
                    i1.$OutboxTable,
                    i1.OutboxRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i1.$OutboxTable,
      i1.OutboxRow,
      i1.$$OutboxTableFilterComposer,
      i1.$$OutboxTableOrderingComposer,
      i1.$$OutboxTableAnnotationComposer,
      $$OutboxTableCreateCompanionBuilder,
      $$OutboxTableUpdateCompanionBuilder,
      (
        i1.OutboxRow,
        i0.BaseReferences<i0.GeneratedDatabase, i1.$OutboxTable, i1.OutboxRow>,
      ),
      i1.OutboxRow,
      i0.PrefetchHooks Function()
    >;
typedef $$SyncScopesTableCreateCompanionBuilder =
    i1.SyncScopesCompanion Function({
      required String id,
      i0.Value<int> cursor,
      i0.Value<bool> isNew,
      i0.Value<int> rowid,
    });
typedef $$SyncScopesTableUpdateCompanionBuilder =
    i1.SyncScopesCompanion Function({
      i0.Value<String> id,
      i0.Value<int> cursor,
      i0.Value<bool> isNew,
      i0.Value<int> rowid,
    });

class $$SyncScopesTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SyncScopesTable> {
  $$SyncScopesTableFilterComposer({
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

  i0.ColumnFilters<int> get cursor => $composableBuilder(
    column: $table.cursor,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<bool> get isNew => $composableBuilder(
    column: $table.isNew,
    builder: (column) => i0.ColumnFilters(column),
  );
}

class $$SyncScopesTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SyncScopesTable> {
  $$SyncScopesTableOrderingComposer({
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

  i0.ColumnOrderings<int> get cursor => $composableBuilder(
    column: $table.cursor,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<bool> get isNew => $composableBuilder(
    column: $table.isNew,
    builder: (column) => i0.ColumnOrderings(column),
  );
}

class $$SyncScopesTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SyncScopesTable> {
  $$SyncScopesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  i0.GeneratedColumn<int> get cursor =>
      $composableBuilder(column: $table.cursor, builder: (column) => column);

  i0.GeneratedColumn<bool> get isNew =>
      $composableBuilder(column: $table.isNew, builder: (column) => column);
}

class $$SyncScopesTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i1.$SyncScopesTable,
          i1.SyncScopeRow,
          i1.$$SyncScopesTableFilterComposer,
          i1.$$SyncScopesTableOrderingComposer,
          i1.$$SyncScopesTableAnnotationComposer,
          $$SyncScopesTableCreateCompanionBuilder,
          $$SyncScopesTableUpdateCompanionBuilder,
          (
            i1.SyncScopeRow,
            i0.BaseReferences<
              i0.GeneratedDatabase,
              i1.$SyncScopesTable,
              i1.SyncScopeRow
            >,
          ),
          i1.SyncScopeRow,
          i0.PrefetchHooks Function()
        > {
  $$SyncScopesTableTableManager(
    i0.GeneratedDatabase db,
    i1.$SyncScopesTable table,
  ) : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              i1.$$SyncScopesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              i1.$$SyncScopesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              i1.$$SyncScopesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                i0.Value<String> id = const i0.Value.absent(),
                i0.Value<int> cursor = const i0.Value.absent(),
                i0.Value<bool> isNew = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i1.SyncScopesCompanion(
                id: id,
                cursor: cursor,
                isNew: isNew,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                i0.Value<int> cursor = const i0.Value.absent(),
                i0.Value<bool> isNew = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i1.SyncScopesCompanion.insert(
                id: id,
                cursor: cursor,
                isNew: isNew,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<i1.$SyncScopesTable, i1.SyncScopeRow>(table),
                  i0.BaseReferences<
                    i0.GeneratedDatabase,
                    i1.$SyncScopesTable,
                    i1.SyncScopeRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncScopesTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i1.$SyncScopesTable,
      i1.SyncScopeRow,
      i1.$$SyncScopesTableFilterComposer,
      i1.$$SyncScopesTableOrderingComposer,
      i1.$$SyncScopesTableAnnotationComposer,
      $$SyncScopesTableCreateCompanionBuilder,
      $$SyncScopesTableUpdateCompanionBuilder,
      (
        i1.SyncScopeRow,
        i0.BaseReferences<
          i0.GeneratedDatabase,
          i1.$SyncScopesTable,
          i1.SyncScopeRow
        >,
      ),
      i1.SyncScopeRow,
      i0.PrefetchHooks Function()
    >;

class $SyncClockTable extends i2.SyncClock
    with i0.TableInfo<$SyncClockTable, i1.SyncClockRow> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncClockTable(this.attachedDatabase, [this._alias]);
  static const i0.VerificationMeta _idMeta = const i0.VerificationMeta('id');
  @override
  late final i0.GeneratedColumn<int> id = i0.GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const i3.Constant(0),
  );
  static const i0.VerificationMeta _aheadMeta = const i0.VerificationMeta(
    'ahead',
  );
  @override
  late final i0.GeneratedColumn<int> ahead = i0.GeneratedColumn<int>(
    'ahead',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const i3.Constant(0),
  );
  static const i0.VerificationMeta _lastMeta = const i0.VerificationMeta(
    'last',
  );
  @override
  late final i0.GeneratedColumn<int> last = i0.GeneratedColumn<int>(
    'last',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const i3.Constant(0),
  );
  static const i0.VerificationMeta _applyingMeta = const i0.VerificationMeta(
    'applying',
  );
  @override
  late final i0.GeneratedColumn<bool> applying = i0.GeneratedColumn<bool>(
    'applying',
    aliasedName,
    false,
    type: i0.DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: i0.GeneratedColumn.constraintIsAlways(
      'CHECK ("applying" IN (0, 1))',
    ),
    defaultValue: const i3.Constant(false),
  );
  static const i0.VerificationMeta _completeMeta = const i0.VerificationMeta(
    'complete',
  );
  @override
  late final i0.GeneratedColumn<bool> complete = i0.GeneratedColumn<bool>(
    'complete',
    aliasedName,
    false,
    type: i0.DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: i0.GeneratedColumn.constraintIsAlways(
      'CHECK ("complete" IN (0, 1))',
    ),
    defaultValue: const i3.Constant(false),
  );
  @override
  List<i0.GeneratedColumn> get $columns => [
    id,
    ahead,
    last,
    applying,
    complete,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_clock';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i1.SyncClockRow> instance, {
    bool isInserting = false,
  }) {
    final context = i0.VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('ahead')) {
      context.handle(
        _aheadMeta,
        ahead.isAcceptableOrUnknown(data['ahead']!, _aheadMeta),
      );
    }
    if (data.containsKey('last')) {
      context.handle(
        _lastMeta,
        last.isAcceptableOrUnknown(data['last']!, _lastMeta),
      );
    }
    if (data.containsKey('applying')) {
      context.handle(
        _applyingMeta,
        applying.isAcceptableOrUnknown(data['applying']!, _applyingMeta),
      );
    }
    if (data.containsKey('complete')) {
      context.handle(
        _completeMeta,
        complete.isAcceptableOrUnknown(data['complete']!, _completeMeta),
      );
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {id};
  @override
  i1.SyncClockRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i1.SyncClockRow(
      id: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      ahead: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.int,
        data['${effectivePrefix}ahead'],
      )!,
      last: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.int,
        data['${effectivePrefix}last'],
      )!,
      applying: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.bool,
        data['${effectivePrefix}applying'],
      )!,
      complete: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.bool,
        data['${effectivePrefix}complete'],
      )!,
    );
  }

  @override
  $SyncClockTable createAlias(String alias) {
    return $SyncClockTable(attachedDatabase, alias);
  }
}

class SyncClockRow extends i0.DataClass
    implements i0.Insertable<i1.SyncClockRow> {
  final int id;

  /// What the server's clock is ahead of this device's, in milliseconds.
  final int ahead;

  /// The latest time that was given or seen. The next edit is later.
  final int last;

  /// The synchronization is writing what the server said: these are not edits
  /// of the user.
  final bool applying;

  /// All that the server had for the account has arrived here once.
  final bool complete;
  const SyncClockRow({
    required this.id,
    required this.ahead,
    required this.last,
    required this.applying,
    required this.complete,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['id'] = i0.Variable<int>(id);
    map['ahead'] = i0.Variable<int>(ahead);
    map['last'] = i0.Variable<int>(last);
    map['applying'] = i0.Variable<bool>(applying);
    map['complete'] = i0.Variable<bool>(complete);
    return map;
  }

  i1.SyncClockCompanion toCompanion(bool nullToAbsent) {
    return i1.SyncClockCompanion(
      id: i0.Value(id),
      ahead: i0.Value(ahead),
      last: i0.Value(last),
      applying: i0.Value(applying),
      complete: i0.Value(complete),
    );
  }

  factory SyncClockRow.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return SyncClockRow(
      id: serializer.fromJson<int>(json['id']),
      ahead: serializer.fromJson<int>(json['ahead']),
      last: serializer.fromJson<int>(json['last']),
      applying: serializer.fromJson<bool>(json['applying']),
      complete: serializer.fromJson<bool>(json['complete']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'ahead': serializer.toJson<int>(ahead),
      'last': serializer.toJson<int>(last),
      'applying': serializer.toJson<bool>(applying),
      'complete': serializer.toJson<bool>(complete),
    };
  }

  i1.SyncClockRow copyWith({
    int? id,
    int? ahead,
    int? last,
    bool? applying,
    bool? complete,
  }) => i1.SyncClockRow(
    id: id ?? this.id,
    ahead: ahead ?? this.ahead,
    last: last ?? this.last,
    applying: applying ?? this.applying,
    complete: complete ?? this.complete,
  );
  SyncClockRow copyWithCompanion(i1.SyncClockCompanion data) {
    return SyncClockRow(
      id: data.id.present ? data.id.value : this.id,
      ahead: data.ahead.present ? data.ahead.value : this.ahead,
      last: data.last.present ? data.last.value : this.last,
      applying: data.applying.present ? data.applying.value : this.applying,
      complete: data.complete.present ? data.complete.value : this.complete,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncClockRow(')
          ..write('id: $id, ')
          ..write('ahead: $ahead, ')
          ..write('last: $last, ')
          ..write('applying: $applying, ')
          ..write('complete: $complete')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, ahead, last, applying, complete);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i1.SyncClockRow &&
          other.id == this.id &&
          other.ahead == this.ahead &&
          other.last == this.last &&
          other.applying == this.applying &&
          other.complete == this.complete);
}

class SyncClockCompanion extends i0.UpdateCompanion<i1.SyncClockRow> {
  final i0.Value<int> id;
  final i0.Value<int> ahead;
  final i0.Value<int> last;
  final i0.Value<bool> applying;
  final i0.Value<bool> complete;
  const SyncClockCompanion({
    this.id = const i0.Value.absent(),
    this.ahead = const i0.Value.absent(),
    this.last = const i0.Value.absent(),
    this.applying = const i0.Value.absent(),
    this.complete = const i0.Value.absent(),
  });
  SyncClockCompanion.insert({
    this.id = const i0.Value.absent(),
    this.ahead = const i0.Value.absent(),
    this.last = const i0.Value.absent(),
    this.applying = const i0.Value.absent(),
    this.complete = const i0.Value.absent(),
  });
  static i0.Insertable<i1.SyncClockRow> custom({
    i0.Expression<int>? id,
    i0.Expression<int>? ahead,
    i0.Expression<int>? last,
    i0.Expression<bool>? applying,
    i0.Expression<bool>? complete,
  }) {
    return i0.RawValuesInsertable({
      if (id != null) 'id': id,
      if (ahead != null) 'ahead': ahead,
      if (last != null) 'last': last,
      if (applying != null) 'applying': applying,
      if (complete != null) 'complete': complete,
    });
  }

  i1.SyncClockCompanion copyWith({
    i0.Value<int>? id,
    i0.Value<int>? ahead,
    i0.Value<int>? last,
    i0.Value<bool>? applying,
    i0.Value<bool>? complete,
  }) {
    return i1.SyncClockCompanion(
      id: id ?? this.id,
      ahead: ahead ?? this.ahead,
      last: last ?? this.last,
      applying: applying ?? this.applying,
      complete: complete ?? this.complete,
    );
  }

  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    if (id.present) {
      map['id'] = i0.Variable<int>(id.value);
    }
    if (ahead.present) {
      map['ahead'] = i0.Variable<int>(ahead.value);
    }
    if (last.present) {
      map['last'] = i0.Variable<int>(last.value);
    }
    if (applying.present) {
      map['applying'] = i0.Variable<bool>(applying.value);
    }
    if (complete.present) {
      map['complete'] = i0.Variable<bool>(complete.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncClockCompanion(')
          ..write('id: $id, ')
          ..write('ahead: $ahead, ')
          ..write('last: $last, ')
          ..write('applying: $applying, ')
          ..write('complete: $complete')
          ..write(')'))
        .toString();
  }
}

class $OutboxTable extends i2.Outbox
    with i0.TableInfo<$OutboxTable, i1.OutboxRow> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxTable(this.attachedDatabase, [this._alias]);
  static const i0.VerificationMeta _kindMeta = const i0.VerificationMeta(
    'kind',
  );
  @override
  late final i0.GeneratedColumn<String> kind = i0.GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _idMeta = const i0.VerificationMeta('id');
  @override
  late final i0.GeneratedColumn<String> id = i0.GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _fieldMeta = const i0.VerificationMeta(
    'field',
  );
  @override
  late final i0.GeneratedColumn<String> field = i0.GeneratedColumn<String>(
    'field',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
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
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _timeMeta = const i0.VerificationMeta(
    'time',
  );
  @override
  late final i0.GeneratedColumn<int> time = i0.GeneratedColumn<int>(
    'time',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _refusedMeta = const i0.VerificationMeta(
    'refused',
  );
  @override
  late final i0.GeneratedColumn<String> refused = i0.GeneratedColumn<String>(
    'refused',
    aliasedName,
    true,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<i0.GeneratedColumn> get $columns => [
    kind,
    id,
    field,
    scopeId,
    time,
    refused,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i1.OutboxRow> instance, {
    bool isInserting = false,
  }) {
    final context = i0.VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('field')) {
      context.handle(
        _fieldMeta,
        field.isAcceptableOrUnknown(data['field']!, _fieldMeta),
      );
    } else if (isInserting) {
      context.missing(_fieldMeta);
    }
    if (data.containsKey('scope_id')) {
      context.handle(
        _scopeIdMeta,
        scopeId.isAcceptableOrUnknown(data['scope_id']!, _scopeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeIdMeta);
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    } else if (isInserting) {
      context.missing(_timeMeta);
    }
    if (data.containsKey('refused')) {
      context.handle(
        _refusedMeta,
        refused.isAcceptableOrUnknown(data['refused']!, _refusedMeta),
      );
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {kind, id, field};
  @override
  i1.OutboxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i1.OutboxRow(
      kind: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      id: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      field: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}field'],
      )!,
      scopeId: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}scope_id'],
      )!,
      time: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.int,
        data['${effectivePrefix}time'],
      )!,
      refused: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}refused'],
      ),
    );
  }

  @override
  $OutboxTable createAlias(String alias) {
    return $OutboxTable(attachedDatabase, alias);
  }
}

class OutboxRow extends i0.DataClass implements i0.Insertable<i1.OutboxRow> {
  final String kind;
  final String id;

  /// The changed field, or [whole] for a new record.
  final String field;
  final String scopeId;
  final int time;

  /// Why the server did not take it. It is tried again when the app starts.
  final String? refused;
  const OutboxRow({
    required this.kind,
    required this.id,
    required this.field,
    required this.scopeId,
    required this.time,
    this.refused,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['kind'] = i0.Variable<String>(kind);
    map['id'] = i0.Variable<String>(id);
    map['field'] = i0.Variable<String>(field);
    map['scope_id'] = i0.Variable<String>(scopeId);
    map['time'] = i0.Variable<int>(time);
    if (!nullToAbsent || refused != null) {
      map['refused'] = i0.Variable<String>(refused);
    }
    return map;
  }

  i1.OutboxCompanion toCompanion(bool nullToAbsent) {
    return i1.OutboxCompanion(
      kind: i0.Value(kind),
      id: i0.Value(id),
      field: i0.Value(field),
      scopeId: i0.Value(scopeId),
      time: i0.Value(time),
      refused: refused == null && nullToAbsent
          ? const i0.Value.absent()
          : i0.Value(refused),
    );
  }

  factory OutboxRow.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return OutboxRow(
      kind: serializer.fromJson<String>(json['kind']),
      id: serializer.fromJson<String>(json['id']),
      field: serializer.fromJson<String>(json['field']),
      scopeId: serializer.fromJson<String>(json['scopeId']),
      time: serializer.fromJson<int>(json['time']),
      refused: serializer.fromJson<String?>(json['refused']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'kind': serializer.toJson<String>(kind),
      'id': serializer.toJson<String>(id),
      'field': serializer.toJson<String>(field),
      'scopeId': serializer.toJson<String>(scopeId),
      'time': serializer.toJson<int>(time),
      'refused': serializer.toJson<String?>(refused),
    };
  }

  i1.OutboxRow copyWith({
    String? kind,
    String? id,
    String? field,
    String? scopeId,
    int? time,
    i0.Value<String?> refused = const i0.Value.absent(),
  }) => i1.OutboxRow(
    kind: kind ?? this.kind,
    id: id ?? this.id,
    field: field ?? this.field,
    scopeId: scopeId ?? this.scopeId,
    time: time ?? this.time,
    refused: refused.present ? refused.value : this.refused,
  );
  OutboxRow copyWithCompanion(i1.OutboxCompanion data) {
    return OutboxRow(
      kind: data.kind.present ? data.kind.value : this.kind,
      id: data.id.present ? data.id.value : this.id,
      field: data.field.present ? data.field.value : this.field,
      scopeId: data.scopeId.present ? data.scopeId.value : this.scopeId,
      time: data.time.present ? data.time.value : this.time,
      refused: data.refused.present ? data.refused.value : this.refused,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxRow(')
          ..write('kind: $kind, ')
          ..write('id: $id, ')
          ..write('field: $field, ')
          ..write('scopeId: $scopeId, ')
          ..write('time: $time, ')
          ..write('refused: $refused')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(kind, id, field, scopeId, time, refused);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i1.OutboxRow &&
          other.kind == this.kind &&
          other.id == this.id &&
          other.field == this.field &&
          other.scopeId == this.scopeId &&
          other.time == this.time &&
          other.refused == this.refused);
}

class OutboxCompanion extends i0.UpdateCompanion<i1.OutboxRow> {
  final i0.Value<String> kind;
  final i0.Value<String> id;
  final i0.Value<String> field;
  final i0.Value<String> scopeId;
  final i0.Value<int> time;
  final i0.Value<String?> refused;
  final i0.Value<int> rowid;
  const OutboxCompanion({
    this.kind = const i0.Value.absent(),
    this.id = const i0.Value.absent(),
    this.field = const i0.Value.absent(),
    this.scopeId = const i0.Value.absent(),
    this.time = const i0.Value.absent(),
    this.refused = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  });
  OutboxCompanion.insert({
    required String kind,
    required String id,
    required String field,
    required String scopeId,
    required int time,
    this.refused = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  }) : kind = i0.Value(kind),
       id = i0.Value(id),
       field = i0.Value(field),
       scopeId = i0.Value(scopeId),
       time = i0.Value(time);
  static i0.Insertable<i1.OutboxRow> custom({
    i0.Expression<String>? kind,
    i0.Expression<String>? id,
    i0.Expression<String>? field,
    i0.Expression<String>? scopeId,
    i0.Expression<int>? time,
    i0.Expression<String>? refused,
    i0.Expression<int>? rowid,
  }) {
    return i0.RawValuesInsertable({
      if (kind != null) 'kind': kind,
      if (id != null) 'id': id,
      if (field != null) 'field': field,
      if (scopeId != null) 'scope_id': scopeId,
      if (time != null) 'time': time,
      if (refused != null) 'refused': refused,
      if (rowid != null) 'rowid': rowid,
    });
  }

  i1.OutboxCompanion copyWith({
    i0.Value<String>? kind,
    i0.Value<String>? id,
    i0.Value<String>? field,
    i0.Value<String>? scopeId,
    i0.Value<int>? time,
    i0.Value<String?>? refused,
    i0.Value<int>? rowid,
  }) {
    return i1.OutboxCompanion(
      kind: kind ?? this.kind,
      id: id ?? this.id,
      field: field ?? this.field,
      scopeId: scopeId ?? this.scopeId,
      time: time ?? this.time,
      refused: refused ?? this.refused,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    if (kind.present) {
      map['kind'] = i0.Variable<String>(kind.value);
    }
    if (id.present) {
      map['id'] = i0.Variable<String>(id.value);
    }
    if (field.present) {
      map['field'] = i0.Variable<String>(field.value);
    }
    if (scopeId.present) {
      map['scope_id'] = i0.Variable<String>(scopeId.value);
    }
    if (time.present) {
      map['time'] = i0.Variable<int>(time.value);
    }
    if (refused.present) {
      map['refused'] = i0.Variable<String>(refused.value);
    }
    if (rowid.present) {
      map['rowid'] = i0.Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('kind: $kind, ')
          ..write('id: $id, ')
          ..write('field: $field, ')
          ..write('scopeId: $scopeId, ')
          ..write('time: $time, ')
          ..write('refused: $refused, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncScopesTable extends i2.SyncScopes
    with i0.TableInfo<$SyncScopesTable, i1.SyncScopeRow> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncScopesTable(this.attachedDatabase, [this._alias]);
  static const i0.VerificationMeta _idMeta = const i0.VerificationMeta('id');
  @override
  late final i0.GeneratedColumn<String> id = i0.GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _cursorMeta = const i0.VerificationMeta(
    'cursor',
  );
  @override
  late final i0.GeneratedColumn<int> cursor = i0.GeneratedColumn<int>(
    'cursor',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const i3.Constant(0),
  );
  static const i0.VerificationMeta _isNewMeta = const i0.VerificationMeta(
    'isNew',
  );
  @override
  late final i0.GeneratedColumn<bool> isNew = i0.GeneratedColumn<bool>(
    'is_new',
    aliasedName,
    false,
    type: i0.DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: i0.GeneratedColumn.constraintIsAlways(
      'CHECK ("is_new" IN (0, 1))',
    ),
    defaultValue: const i3.Constant(false),
  );
  @override
  List<i0.GeneratedColumn> get $columns => [id, cursor, isNew];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_scopes';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i1.SyncScopeRow> instance, {
    bool isInserting = false,
  }) {
    final context = i0.VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('cursor')) {
      context.handle(
        _cursorMeta,
        cursor.isAcceptableOrUnknown(data['cursor']!, _cursorMeta),
      );
    }
    if (data.containsKey('is_new')) {
      context.handle(
        _isNewMeta,
        isNew.isAcceptableOrUnknown(data['is_new']!, _isNewMeta),
      );
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {id};
  @override
  i1.SyncScopeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i1.SyncScopeRow(
      id: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      cursor: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.int,
        data['${effectivePrefix}cursor'],
      )!,
      isNew: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.bool,
        data['${effectivePrefix}is_new'],
      )!,
    );
  }

  @override
  $SyncScopesTable createAlias(String alias) {
    return $SyncScopesTable(attachedDatabase, alias);
  }
}

class SyncScopeRow extends i0.DataClass
    implements i0.Insertable<i1.SyncScopeRow> {
  final String id;
  final int cursor;

  /// It was created here and the server has not heard of it.
  final bool isNew;
  const SyncScopeRow({
    required this.id,
    required this.cursor,
    required this.isNew,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['id'] = i0.Variable<String>(id);
    map['cursor'] = i0.Variable<int>(cursor);
    map['is_new'] = i0.Variable<bool>(isNew);
    return map;
  }

  i1.SyncScopesCompanion toCompanion(bool nullToAbsent) {
    return i1.SyncScopesCompanion(
      id: i0.Value(id),
      cursor: i0.Value(cursor),
      isNew: i0.Value(isNew),
    );
  }

  factory SyncScopeRow.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return SyncScopeRow(
      id: serializer.fromJson<String>(json['id']),
      cursor: serializer.fromJson<int>(json['cursor']),
      isNew: serializer.fromJson<bool>(json['isNew']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'cursor': serializer.toJson<int>(cursor),
      'isNew': serializer.toJson<bool>(isNew),
    };
  }

  i1.SyncScopeRow copyWith({String? id, int? cursor, bool? isNew}) =>
      i1.SyncScopeRow(
        id: id ?? this.id,
        cursor: cursor ?? this.cursor,
        isNew: isNew ?? this.isNew,
      );
  SyncScopeRow copyWithCompanion(i1.SyncScopesCompanion data) {
    return SyncScopeRow(
      id: data.id.present ? data.id.value : this.id,
      cursor: data.cursor.present ? data.cursor.value : this.cursor,
      isNew: data.isNew.present ? data.isNew.value : this.isNew,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncScopeRow(')
          ..write('id: $id, ')
          ..write('cursor: $cursor, ')
          ..write('isNew: $isNew')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, cursor, isNew);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i1.SyncScopeRow &&
          other.id == this.id &&
          other.cursor == this.cursor &&
          other.isNew == this.isNew);
}

class SyncScopesCompanion extends i0.UpdateCompanion<i1.SyncScopeRow> {
  final i0.Value<String> id;
  final i0.Value<int> cursor;
  final i0.Value<bool> isNew;
  final i0.Value<int> rowid;
  const SyncScopesCompanion({
    this.id = const i0.Value.absent(),
    this.cursor = const i0.Value.absent(),
    this.isNew = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  });
  SyncScopesCompanion.insert({
    required String id,
    this.cursor = const i0.Value.absent(),
    this.isNew = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  }) : id = i0.Value(id);
  static i0.Insertable<i1.SyncScopeRow> custom({
    i0.Expression<String>? id,
    i0.Expression<int>? cursor,
    i0.Expression<bool>? isNew,
    i0.Expression<int>? rowid,
  }) {
    return i0.RawValuesInsertable({
      if (id != null) 'id': id,
      if (cursor != null) 'cursor': cursor,
      if (isNew != null) 'is_new': isNew,
      if (rowid != null) 'rowid': rowid,
    });
  }

  i1.SyncScopesCompanion copyWith({
    i0.Value<String>? id,
    i0.Value<int>? cursor,
    i0.Value<bool>? isNew,
    i0.Value<int>? rowid,
  }) {
    return i1.SyncScopesCompanion(
      id: id ?? this.id,
      cursor: cursor ?? this.cursor,
      isNew: isNew ?? this.isNew,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    if (id.present) {
      map['id'] = i0.Variable<String>(id.value);
    }
    if (cursor.present) {
      map['cursor'] = i0.Variable<int>(cursor.value);
    }
    if (isNew.present) {
      map['is_new'] = i0.Variable<bool>(isNew.value);
    }
    if (rowid.present) {
      map['rowid'] = i0.Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncScopesCompanion(')
          ..write('id: $id, ')
          ..write('cursor: $cursor, ')
          ..write('isNew: $isNew, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}
