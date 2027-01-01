// dart format width=80
// ignore_for_file: type=lint
import 'package:drift/drift.dart' as i0;
import 'package:drift/src/runtime/api/runtime_api.dart' as i1;
import 'package:namaa/core/onboarding/logic/onboarding_draft_store.drift.dart'
    as i2;
import 'package:drift/internal/modular.dart' as i3;
import 'package:namaa/core/onboarding/logic/onboarding_draft_store.dart' as i4;
import 'package:drift/src/runtime/query_builder/query_builder.dart' as i5;

typedef $$OnboardingDraftsTableCreateCompanionBuilder =
    i2.OnboardingDraftsCompanion Function({
      i0.Value<int> id,
      required String step,
      required String firstName,
      required String familyName,
      i0.Value<String?> gender,
      required String day,
      required String month,
      required String year,
    });
typedef $$OnboardingDraftsTableUpdateCompanionBuilder =
    i2.OnboardingDraftsCompanion Function({
      i0.Value<int> id,
      i0.Value<String> step,
      i0.Value<String> firstName,
      i0.Value<String> familyName,
      i0.Value<String?> gender,
      i0.Value<String> day,
      i0.Value<String> month,
      i0.Value<String> year,
    });

class $$OnboardingDraftsTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i2.$OnboardingDraftsTable> {
  $$OnboardingDraftsTableFilterComposer({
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

  i0.ColumnFilters<String> get step => $composableBuilder(
    column: $table.step,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get firstName => $composableBuilder(
    column: $table.firstName,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get familyName => $composableBuilder(
    column: $table.familyName,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get gender => $composableBuilder(
    column: $table.gender,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => i0.ColumnFilters(column),
  );
}

class $$OnboardingDraftsTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i2.$OnboardingDraftsTable> {
  $$OnboardingDraftsTableOrderingComposer({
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

  i0.ColumnOrderings<String> get step => $composableBuilder(
    column: $table.step,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get firstName => $composableBuilder(
    column: $table.firstName,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get familyName => $composableBuilder(
    column: $table.familyName,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get gender => $composableBuilder(
    column: $table.gender,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => i0.ColumnOrderings(column),
  );
}

class $$OnboardingDraftsTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i2.$OnboardingDraftsTable> {
  $$OnboardingDraftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  i0.GeneratedColumn<String> get step =>
      $composableBuilder(column: $table.step, builder: (column) => column);

  i0.GeneratedColumn<String> get firstName =>
      $composableBuilder(column: $table.firstName, builder: (column) => column);

  i0.GeneratedColumn<String> get familyName => $composableBuilder(
    column: $table.familyName,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get gender =>
      $composableBuilder(column: $table.gender, builder: (column) => column);

  i0.GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  i0.GeneratedColumn<String> get month =>
      $composableBuilder(column: $table.month, builder: (column) => column);

  i0.GeneratedColumn<String> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);
}

class $$OnboardingDraftsTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i2.$OnboardingDraftsTable,
          i2.OnboardingDraftRow,
          i2.$$OnboardingDraftsTableFilterComposer,
          i2.$$OnboardingDraftsTableOrderingComposer,
          i2.$$OnboardingDraftsTableAnnotationComposer,
          $$OnboardingDraftsTableCreateCompanionBuilder,
          $$OnboardingDraftsTableUpdateCompanionBuilder,
          (
            i2.OnboardingDraftRow,
            i0.BaseReferences<
              i0.GeneratedDatabase,
              i2.$OnboardingDraftsTable,
              i2.OnboardingDraftRow
            >,
          ),
          i2.OnboardingDraftRow,
          i0.PrefetchHooks Function()
        > {
  $$OnboardingDraftsTableTableManager(
    i0.GeneratedDatabase db,
    i2.$OnboardingDraftsTable table,
  ) : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              i2.$$OnboardingDraftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => i2
              .$$OnboardingDraftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              i2.$$OnboardingDraftsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                i0.Value<int> id = const i0.Value.absent(),
                i0.Value<String> step = const i0.Value.absent(),
                i0.Value<String> firstName = const i0.Value.absent(),
                i0.Value<String> familyName = const i0.Value.absent(),
                i0.Value<String?> gender = const i0.Value.absent(),
                i0.Value<String> day = const i0.Value.absent(),
                i0.Value<String> month = const i0.Value.absent(),
                i0.Value<String> year = const i0.Value.absent(),
              }) => i2.OnboardingDraftsCompanion(
                id: id,
                step: step,
                firstName: firstName,
                familyName: familyName,
                gender: gender,
                day: day,
                month: month,
                year: year,
              ),
          createCompanionCallback:
              ({
                i0.Value<int> id = const i0.Value.absent(),
                required String step,
                required String firstName,
                required String familyName,
                i0.Value<String?> gender = const i0.Value.absent(),
                required String day,
                required String month,
                required String year,
              }) => i2.OnboardingDraftsCompanion.insert(
                id: id,
                step: step,
                firstName: firstName,
                familyName: familyName,
                gender: gender,
                day: day,
                month: month,
                year: year,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<i2.$OnboardingDraftsTable, i2.OnboardingDraftRow>(
                    table,
                  ),
                  i0.BaseReferences<
                    i0.GeneratedDatabase,
                    i2.$OnboardingDraftsTable,
                    i2.OnboardingDraftRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OnboardingDraftsTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i2.$OnboardingDraftsTable,
      i2.OnboardingDraftRow,
      i2.$$OnboardingDraftsTableFilterComposer,
      i2.$$OnboardingDraftsTableOrderingComposer,
      i2.$$OnboardingDraftsTableAnnotationComposer,
      $$OnboardingDraftsTableCreateCompanionBuilder,
      $$OnboardingDraftsTableUpdateCompanionBuilder,
      (
        i2.OnboardingDraftRow,
        i0.BaseReferences<
          i0.GeneratedDatabase,
          i2.$OnboardingDraftsTable,
          i2.OnboardingDraftRow
        >,
      ),
      i2.OnboardingDraftRow,
      i0.PrefetchHooks Function()
    >;

mixin $OnboardingDraftStoreMixin on i0.DatabaseAccessor<i1.GeneratedDatabase> {
  i2.$OnboardingDraftsTable get onboardingDrafts =>
      i3.ReadDatabaseContainer(attachedDatabase)
          .resultSet<i2.$OnboardingDraftsTable>('onboarding_drafts');
  OnboardingDraftStoreManager get managers => OnboardingDraftStoreManager(this);
}

class OnboardingDraftStoreManager {
  final $OnboardingDraftStoreMixin _db;
  OnboardingDraftStoreManager(this._db);
  i2.$$OnboardingDraftsTableTableManager get onboardingDrafts =>
      i2.$$OnboardingDraftsTableTableManager(
        _db.attachedDatabase,
        _db.onboardingDrafts,
      );
}

class $OnboardingDraftsTable extends i4.OnboardingDrafts
    with i0.TableInfo<$OnboardingDraftsTable, i2.OnboardingDraftRow> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OnboardingDraftsTable(this.attachedDatabase, [this._alias]);
  static const i0.VerificationMeta _idMeta = const i0.VerificationMeta('id');
  @override
  late final i0.GeneratedColumn<int> id = i0.GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const i5.Constant(0),
  );
  static const i0.VerificationMeta _stepMeta = const i0.VerificationMeta(
    'step',
  );
  @override
  late final i0.GeneratedColumn<String> step = i0.GeneratedColumn<String>(
    'step',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _firstNameMeta = const i0.VerificationMeta(
    'firstName',
  );
  @override
  late final i0.GeneratedColumn<String> firstName = i0.GeneratedColumn<String>(
    'first_name',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _familyNameMeta = const i0.VerificationMeta(
    'familyName',
  );
  @override
  late final i0.GeneratedColumn<String> familyName = i0.GeneratedColumn<String>(
    'family_name',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _genderMeta = const i0.VerificationMeta(
    'gender',
  );
  @override
  late final i0.GeneratedColumn<String> gender = i0.GeneratedColumn<String>(
    'gender',
    aliasedName,
    true,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const i0.VerificationMeta _dayMeta = const i0.VerificationMeta('day');
  @override
  late final i0.GeneratedColumn<String> day = i0.GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _monthMeta = const i0.VerificationMeta(
    'month',
  );
  @override
  late final i0.GeneratedColumn<String> month = i0.GeneratedColumn<String>(
    'month',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _yearMeta = const i0.VerificationMeta(
    'year',
  );
  @override
  late final i0.GeneratedColumn<String> year = i0.GeneratedColumn<String>(
    'year',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<i0.GeneratedColumn> get $columns => [
    id,
    step,
    firstName,
    familyName,
    gender,
    day,
    month,
    year,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'onboarding_drafts';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i2.OnboardingDraftRow> instance, {
    bool isInserting = false,
  }) {
    final context = i0.VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('step')) {
      context.handle(
        _stepMeta,
        step.isAcceptableOrUnknown(data['step']!, _stepMeta),
      );
    } else if (isInserting) {
      context.missing(_stepMeta);
    }
    if (data.containsKey('first_name')) {
      context.handle(
        _firstNameMeta,
        firstName.isAcceptableOrUnknown(data['first_name']!, _firstNameMeta),
      );
    } else if (isInserting) {
      context.missing(_firstNameMeta);
    }
    if (data.containsKey('family_name')) {
      context.handle(
        _familyNameMeta,
        familyName.isAcceptableOrUnknown(data['family_name']!, _familyNameMeta),
      );
    } else if (isInserting) {
      context.missing(_familyNameMeta);
    }
    if (data.containsKey('gender')) {
      context.handle(
        _genderMeta,
        gender.isAcceptableOrUnknown(data['gender']!, _genderMeta),
      );
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('month')) {
      context.handle(
        _monthMeta,
        month.isAcceptableOrUnknown(data['month']!, _monthMeta),
      );
    } else if (isInserting) {
      context.missing(_monthMeta);
    }
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    } else if (isInserting) {
      context.missing(_yearMeta);
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {id};
  @override
  i2.OnboardingDraftRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i2.OnboardingDraftRow(
      id: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      step: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}step'],
      )!,
      firstName: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}first_name'],
      )!,
      familyName: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}family_name'],
      )!,
      gender: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}gender'],
      ),
      day: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      month: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}month'],
      )!,
      year: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}year'],
      )!,
    );
  }

  @override
  $OnboardingDraftsTable createAlias(String alias) {
    return $OnboardingDraftsTable(attachedDatabase, alias);
  }
}

class OnboardingDraftRow extends i0.DataClass
    implements i0.Insertable<i2.OnboardingDraftRow> {
  final int id;
  final String step;
  final String firstName;
  final String familyName;
  final String? gender;
  final String day;
  final String month;
  final String year;
  const OnboardingDraftRow({
    required this.id,
    required this.step,
    required this.firstName,
    required this.familyName,
    this.gender,
    required this.day,
    required this.month,
    required this.year,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['id'] = i0.Variable<int>(id);
    map['step'] = i0.Variable<String>(step);
    map['first_name'] = i0.Variable<String>(firstName);
    map['family_name'] = i0.Variable<String>(familyName);
    if (!nullToAbsent || gender != null) {
      map['gender'] = i0.Variable<String>(gender);
    }
    map['day'] = i0.Variable<String>(day);
    map['month'] = i0.Variable<String>(month);
    map['year'] = i0.Variable<String>(year);
    return map;
  }

  i2.OnboardingDraftsCompanion toCompanion(bool nullToAbsent) {
    return i2.OnboardingDraftsCompanion(
      id: i0.Value(id),
      step: i0.Value(step),
      firstName: i0.Value(firstName),
      familyName: i0.Value(familyName),
      gender: gender == null && nullToAbsent
          ? const i0.Value.absent()
          : i0.Value(gender),
      day: i0.Value(day),
      month: i0.Value(month),
      year: i0.Value(year),
    );
  }

  factory OnboardingDraftRow.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return OnboardingDraftRow(
      id: serializer.fromJson<int>(json['id']),
      step: serializer.fromJson<String>(json['step']),
      firstName: serializer.fromJson<String>(json['firstName']),
      familyName: serializer.fromJson<String>(json['familyName']),
      gender: serializer.fromJson<String?>(json['gender']),
      day: serializer.fromJson<String>(json['day']),
      month: serializer.fromJson<String>(json['month']),
      year: serializer.fromJson<String>(json['year']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'step': serializer.toJson<String>(step),
      'firstName': serializer.toJson<String>(firstName),
      'familyName': serializer.toJson<String>(familyName),
      'gender': serializer.toJson<String?>(gender),
      'day': serializer.toJson<String>(day),
      'month': serializer.toJson<String>(month),
      'year': serializer.toJson<String>(year),
    };
  }

  i2.OnboardingDraftRow copyWith({
    int? id,
    String? step,
    String? firstName,
    String? familyName,
    i0.Value<String?> gender = const i0.Value.absent(),
    String? day,
    String? month,
    String? year,
  }) => i2.OnboardingDraftRow(
    id: id ?? this.id,
    step: step ?? this.step,
    firstName: firstName ?? this.firstName,
    familyName: familyName ?? this.familyName,
    gender: gender.present ? gender.value : this.gender,
    day: day ?? this.day,
    month: month ?? this.month,
    year: year ?? this.year,
  );
  OnboardingDraftRow copyWithCompanion(i2.OnboardingDraftsCompanion data) {
    return OnboardingDraftRow(
      id: data.id.present ? data.id.value : this.id,
      step: data.step.present ? data.step.value : this.step,
      firstName: data.firstName.present ? data.firstName.value : this.firstName,
      familyName: data.familyName.present
          ? data.familyName.value
          : this.familyName,
      gender: data.gender.present ? data.gender.value : this.gender,
      day: data.day.present ? data.day.value : this.day,
      month: data.month.present ? data.month.value : this.month,
      year: data.year.present ? data.year.value : this.year,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OnboardingDraftRow(')
          ..write('id: $id, ')
          ..write('step: $step, ')
          ..write('firstName: $firstName, ')
          ..write('familyName: $familyName, ')
          ..write('gender: $gender, ')
          ..write('day: $day, ')
          ..write('month: $month, ')
          ..write('year: $year')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, step, firstName, familyName, gender, day, month, year);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i2.OnboardingDraftRow &&
          other.id == this.id &&
          other.step == this.step &&
          other.firstName == this.firstName &&
          other.familyName == this.familyName &&
          other.gender == this.gender &&
          other.day == this.day &&
          other.month == this.month &&
          other.year == this.year);
}

class OnboardingDraftsCompanion
    extends i0.UpdateCompanion<i2.OnboardingDraftRow> {
  final i0.Value<int> id;
  final i0.Value<String> step;
  final i0.Value<String> firstName;
  final i0.Value<String> familyName;
  final i0.Value<String?> gender;
  final i0.Value<String> day;
  final i0.Value<String> month;
  final i0.Value<String> year;
  const OnboardingDraftsCompanion({
    this.id = const i0.Value.absent(),
    this.step = const i0.Value.absent(),
    this.firstName = const i0.Value.absent(),
    this.familyName = const i0.Value.absent(),
    this.gender = const i0.Value.absent(),
    this.day = const i0.Value.absent(),
    this.month = const i0.Value.absent(),
    this.year = const i0.Value.absent(),
  });
  OnboardingDraftsCompanion.insert({
    this.id = const i0.Value.absent(),
    required String step,
    required String firstName,
    required String familyName,
    this.gender = const i0.Value.absent(),
    required String day,
    required String month,
    required String year,
  }) : step = i0.Value(step),
       firstName = i0.Value(firstName),
       familyName = i0.Value(familyName),
       day = i0.Value(day),
       month = i0.Value(month),
       year = i0.Value(year);
  static i0.Insertable<i2.OnboardingDraftRow> custom({
    i0.Expression<int>? id,
    i0.Expression<String>? step,
    i0.Expression<String>? firstName,
    i0.Expression<String>? familyName,
    i0.Expression<String>? gender,
    i0.Expression<String>? day,
    i0.Expression<String>? month,
    i0.Expression<String>? year,
  }) {
    return i0.RawValuesInsertable({
      if (id != null) 'id': id,
      if (step != null) 'step': step,
      if (firstName != null) 'first_name': firstName,
      if (familyName != null) 'family_name': familyName,
      if (gender != null) 'gender': gender,
      if (day != null) 'day': day,
      if (month != null) 'month': month,
      if (year != null) 'year': year,
    });
  }

  i2.OnboardingDraftsCompanion copyWith({
    i0.Value<int>? id,
    i0.Value<String>? step,
    i0.Value<String>? firstName,
    i0.Value<String>? familyName,
    i0.Value<String?>? gender,
    i0.Value<String>? day,
    i0.Value<String>? month,
    i0.Value<String>? year,
  }) {
    return i2.OnboardingDraftsCompanion(
      id: id ?? this.id,
      step: step ?? this.step,
      firstName: firstName ?? this.firstName,
      familyName: familyName ?? this.familyName,
      gender: gender ?? this.gender,
      day: day ?? this.day,
      month: month ?? this.month,
      year: year ?? this.year,
    );
  }

  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    if (id.present) {
      map['id'] = i0.Variable<int>(id.value);
    }
    if (step.present) {
      map['step'] = i0.Variable<String>(step.value);
    }
    if (firstName.present) {
      map['first_name'] = i0.Variable<String>(firstName.value);
    }
    if (familyName.present) {
      map['family_name'] = i0.Variable<String>(familyName.value);
    }
    if (gender.present) {
      map['gender'] = i0.Variable<String>(gender.value);
    }
    if (day.present) {
      map['day'] = i0.Variable<String>(day.value);
    }
    if (month.present) {
      map['month'] = i0.Variable<String>(month.value);
    }
    if (year.present) {
      map['year'] = i0.Variable<String>(year.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OnboardingDraftsCompanion(')
          ..write('id: $id, ')
          ..write('step: $step, ')
          ..write('firstName: $firstName, ')
          ..write('familyName: $familyName, ')
          ..write('gender: $gender, ')
          ..write('day: $day, ')
          ..write('month: $month, ')
          ..write('year: $year')
          ..write(')'))
        .toString();
  }
}
