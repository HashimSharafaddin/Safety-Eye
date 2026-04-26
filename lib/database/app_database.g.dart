// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $DetectionHistoriesTable extends DetectionHistories
    with TableInfo<$DetectionHistoriesTable, DetectionHistoryEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DetectionHistoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _hasFireOrSmokeMeta =
      const VerificationMeta('hasFireOrSmoke');
  @override
  late final GeneratedColumn<bool> hasFireOrSmoke = GeneratedColumn<bool>(
      'has_fire_or_smoke', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("has_fire_or_smoke" IN (0, 1))'));
  static const VerificationMeta _labelsCsvMeta =
      const VerificationMeta('labelsCsv');
  @override
  late final GeneratedColumn<String> labelsCsv = GeneratedColumn<String>(
      'labels_csv', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _maxConfidenceMeta =
      const VerificationMeta('maxConfidence');
  @override
  late final GeneratedColumn<double> maxConfidence = GeneratedColumn<double>(
      'max_confidence', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _imagePathMeta =
      const VerificationMeta('imagePath');
  @override
  late final GeneratedColumn<String> imagePath = GeneratedColumn<String>(
      'image_path', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  @override
  List<GeneratedColumn> get $columns =>
      [id, createdAt, hasFireOrSmoke, labelsCsv, maxConfidence, imagePath];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'detection_histories';
  @override
  VerificationContext validateIntegrity(
      Insertable<DetectionHistoryEntry> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('has_fire_or_smoke')) {
      context.handle(
          _hasFireOrSmokeMeta,
          hasFireOrSmoke.isAcceptableOrUnknown(
              data['has_fire_or_smoke']!, _hasFireOrSmokeMeta));
    } else if (isInserting) {
      context.missing(_hasFireOrSmokeMeta);
    }
    if (data.containsKey('labels_csv')) {
      context.handle(_labelsCsvMeta,
          labelsCsv.isAcceptableOrUnknown(data['labels_csv']!, _labelsCsvMeta));
    } else if (isInserting) {
      context.missing(_labelsCsvMeta);
    }
    if (data.containsKey('max_confidence')) {
      context.handle(
          _maxConfidenceMeta,
          maxConfidence.isAcceptableOrUnknown(
              data['max_confidence']!, _maxConfidenceMeta));
    }
    if (data.containsKey('image_path')) {
      context.handle(_imagePathMeta,
          imagePath.isAcceptableOrUnknown(data['image_path']!, _imagePathMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DetectionHistoryEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DetectionHistoryEntry(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      hasFireOrSmoke: attachedDatabase.typeMapping.read(
          DriftSqlType.bool, data['${effectivePrefix}has_fire_or_smoke'])!,
      labelsCsv: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}labels_csv'])!,
      maxConfidence: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}max_confidence']),
      imagePath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}image_path'])!,
    );
  }

  @override
  $DetectionHistoriesTable createAlias(String alias) {
    return $DetectionHistoriesTable(attachedDatabase, alias);
  }
}

class DetectionHistoryEntry extends DataClass
    implements Insertable<DetectionHistoryEntry> {
  final int id;
  final DateTime createdAt;
  final bool hasFireOrSmoke;
  final String labelsCsv;
  final double? maxConfidence;
  final String imagePath;
  const DetectionHistoryEntry(
      {required this.id,
      required this.createdAt,
      required this.hasFireOrSmoke,
      required this.labelsCsv,
      this.maxConfidence,
      required this.imagePath});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['has_fire_or_smoke'] = Variable<bool>(hasFireOrSmoke);
    map['labels_csv'] = Variable<String>(labelsCsv);
    if (!nullToAbsent || maxConfidence != null) {
      map['max_confidence'] = Variable<double>(maxConfidence);
    }
    map['image_path'] = Variable<String>(imagePath);
    return map;
  }

  DetectionHistoriesCompanion toCompanion(bool nullToAbsent) {
    return DetectionHistoriesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      hasFireOrSmoke: Value(hasFireOrSmoke),
      labelsCsv: Value(labelsCsv),
      maxConfidence: maxConfidence == null && nullToAbsent
          ? const Value.absent()
          : Value(maxConfidence),
      imagePath: Value(imagePath),
    );
  }

  factory DetectionHistoryEntry.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DetectionHistoryEntry(
      id: serializer.fromJson<int>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      hasFireOrSmoke: serializer.fromJson<bool>(json['hasFireOrSmoke']),
      labelsCsv: serializer.fromJson<String>(json['labelsCsv']),
      maxConfidence: serializer.fromJson<double?>(json['maxConfidence']),
      imagePath: serializer.fromJson<String>(json['imagePath']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'hasFireOrSmoke': serializer.toJson<bool>(hasFireOrSmoke),
      'labelsCsv': serializer.toJson<String>(labelsCsv),
      'maxConfidence': serializer.toJson<double?>(maxConfidence),
      'imagePath': serializer.toJson<String>(imagePath),
    };
  }

  DetectionHistoryEntry copyWith(
          {int? id,
          DateTime? createdAt,
          bool? hasFireOrSmoke,
          String? labelsCsv,
          Value<double?> maxConfidence = const Value.absent(),
          String? imagePath}) =>
      DetectionHistoryEntry(
        id: id ?? this.id,
        createdAt: createdAt ?? this.createdAt,
        hasFireOrSmoke: hasFireOrSmoke ?? this.hasFireOrSmoke,
        labelsCsv: labelsCsv ?? this.labelsCsv,
        maxConfidence:
            maxConfidence.present ? maxConfidence.value : this.maxConfidence,
        imagePath: imagePath ?? this.imagePath,
      );
  DetectionHistoryEntry copyWithCompanion(DetectionHistoriesCompanion data) {
    return DetectionHistoryEntry(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      hasFireOrSmoke: data.hasFireOrSmoke.present
          ? data.hasFireOrSmoke.value
          : this.hasFireOrSmoke,
      labelsCsv: data.labelsCsv.present ? data.labelsCsv.value : this.labelsCsv,
      maxConfidence: data.maxConfidence.present
          ? data.maxConfidence.value
          : this.maxConfidence,
      imagePath: data.imagePath.present ? data.imagePath.value : this.imagePath,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DetectionHistoryEntry(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('hasFireOrSmoke: $hasFireOrSmoke, ')
          ..write('labelsCsv: $labelsCsv, ')
          ..write('maxConfidence: $maxConfidence, ')
          ..write('imagePath: $imagePath')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, createdAt, hasFireOrSmoke, labelsCsv, maxConfidence, imagePath);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DetectionHistoryEntry &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.hasFireOrSmoke == this.hasFireOrSmoke &&
          other.labelsCsv == this.labelsCsv &&
          other.maxConfidence == this.maxConfidence &&
          other.imagePath == this.imagePath);
}

class DetectionHistoriesCompanion
    extends UpdateCompanion<DetectionHistoryEntry> {
  final Value<int> id;
  final Value<DateTime> createdAt;
  final Value<bool> hasFireOrSmoke;
  final Value<String> labelsCsv;
  final Value<double?> maxConfidence;
  final Value<String> imagePath;
  const DetectionHistoriesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.hasFireOrSmoke = const Value.absent(),
    this.labelsCsv = const Value.absent(),
    this.maxConfidence = const Value.absent(),
    this.imagePath = const Value.absent(),
  });
  DetectionHistoriesCompanion.insert({
    this.id = const Value.absent(),
    required DateTime createdAt,
    required bool hasFireOrSmoke,
    required String labelsCsv,
    this.maxConfidence = const Value.absent(),
    this.imagePath = const Value.absent(),
  })  : createdAt = Value(createdAt),
        hasFireOrSmoke = Value(hasFireOrSmoke),
        labelsCsv = Value(labelsCsv);
  static Insertable<DetectionHistoryEntry> custom({
    Expression<int>? id,
    Expression<DateTime>? createdAt,
    Expression<bool>? hasFireOrSmoke,
    Expression<String>? labelsCsv,
    Expression<double>? maxConfidence,
    Expression<String>? imagePath,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (hasFireOrSmoke != null) 'has_fire_or_smoke': hasFireOrSmoke,
      if (labelsCsv != null) 'labels_csv': labelsCsv,
      if (maxConfidence != null) 'max_confidence': maxConfidence,
      if (imagePath != null) 'image_path': imagePath,
    });
  }

  DetectionHistoriesCompanion copyWith(
      {Value<int>? id,
      Value<DateTime>? createdAt,
      Value<bool>? hasFireOrSmoke,
      Value<String>? labelsCsv,
      Value<double?>? maxConfidence,
      Value<String>? imagePath}) {
    return DetectionHistoriesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      hasFireOrSmoke: hasFireOrSmoke ?? this.hasFireOrSmoke,
      labelsCsv: labelsCsv ?? this.labelsCsv,
      maxConfidence: maxConfidence ?? this.maxConfidence,
      imagePath: imagePath ?? this.imagePath,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (hasFireOrSmoke.present) {
      map['has_fire_or_smoke'] = Variable<bool>(hasFireOrSmoke.value);
    }
    if (labelsCsv.present) {
      map['labels_csv'] = Variable<String>(labelsCsv.value);
    }
    if (maxConfidence.present) {
      map['max_confidence'] = Variable<double>(maxConfidence.value);
    }
    if (imagePath.present) {
      map['image_path'] = Variable<String>(imagePath.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DetectionHistoriesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('hasFireOrSmoke: $hasFireOrSmoke, ')
          ..write('labelsCsv: $labelsCsv, ')
          ..write('maxConfidence: $maxConfidence, ')
          ..write('imagePath: $imagePath')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $DetectionHistoriesTable detectionHistories =
      $DetectionHistoriesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [detectionHistories];
}

typedef $$DetectionHistoriesTableCreateCompanionBuilder
    = DetectionHistoriesCompanion Function({
  Value<int> id,
  required DateTime createdAt,
  required bool hasFireOrSmoke,
  required String labelsCsv,
  Value<double?> maxConfidence,
  Value<String> imagePath,
});
typedef $$DetectionHistoriesTableUpdateCompanionBuilder
    = DetectionHistoriesCompanion Function({
  Value<int> id,
  Value<DateTime> createdAt,
  Value<bool> hasFireOrSmoke,
  Value<String> labelsCsv,
  Value<double?> maxConfidence,
  Value<String> imagePath,
});

class $$DetectionHistoriesTableFilterComposer
    extends Composer<_$AppDatabase, $DetectionHistoriesTable> {
  $$DetectionHistoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get hasFireOrSmoke => $composableBuilder(
      column: $table.hasFireOrSmoke,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get labelsCsv => $composableBuilder(
      column: $table.labelsCsv, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get maxConfidence => $composableBuilder(
      column: $table.maxConfidence, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get imagePath => $composableBuilder(
      column: $table.imagePath, builder: (column) => ColumnFilters(column));
}

class $$DetectionHistoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $DetectionHistoriesTable> {
  $$DetectionHistoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get hasFireOrSmoke => $composableBuilder(
      column: $table.hasFireOrSmoke,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get labelsCsv => $composableBuilder(
      column: $table.labelsCsv, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get maxConfidence => $composableBuilder(
      column: $table.maxConfidence,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get imagePath => $composableBuilder(
      column: $table.imagePath, builder: (column) => ColumnOrderings(column));
}

class $$DetectionHistoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DetectionHistoriesTable> {
  $$DetectionHistoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<bool> get hasFireOrSmoke => $composableBuilder(
      column: $table.hasFireOrSmoke, builder: (column) => column);

  GeneratedColumn<String> get labelsCsv =>
      $composableBuilder(column: $table.labelsCsv, builder: (column) => column);

  GeneratedColumn<double> get maxConfidence => $composableBuilder(
      column: $table.maxConfidence, builder: (column) => column);

  GeneratedColumn<String> get imagePath =>
      $composableBuilder(column: $table.imagePath, builder: (column) => column);
}

class $$DetectionHistoriesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $DetectionHistoriesTable,
    DetectionHistoryEntry,
    $$DetectionHistoriesTableFilterComposer,
    $$DetectionHistoriesTableOrderingComposer,
    $$DetectionHistoriesTableAnnotationComposer,
    $$DetectionHistoriesTableCreateCompanionBuilder,
    $$DetectionHistoriesTableUpdateCompanionBuilder,
    (
      DetectionHistoryEntry,
      BaseReferences<_$AppDatabase, $DetectionHistoriesTable,
          DetectionHistoryEntry>
    ),
    DetectionHistoryEntry,
    PrefetchHooks Function()> {
  $$DetectionHistoriesTableTableManager(
      _$AppDatabase db, $DetectionHistoriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DetectionHistoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DetectionHistoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DetectionHistoriesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<bool> hasFireOrSmoke = const Value.absent(),
            Value<String> labelsCsv = const Value.absent(),
            Value<double?> maxConfidence = const Value.absent(),
            Value<String> imagePath = const Value.absent(),
          }) =>
              DetectionHistoriesCompanion(
            id: id,
            createdAt: createdAt,
            hasFireOrSmoke: hasFireOrSmoke,
            labelsCsv: labelsCsv,
            maxConfidence: maxConfidence,
            imagePath: imagePath,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required DateTime createdAt,
            required bool hasFireOrSmoke,
            required String labelsCsv,
            Value<double?> maxConfidence = const Value.absent(),
            Value<String> imagePath = const Value.absent(),
          }) =>
              DetectionHistoriesCompanion.insert(
            id: id,
            createdAt: createdAt,
            hasFireOrSmoke: hasFireOrSmoke,
            labelsCsv: labelsCsv,
            maxConfidence: maxConfidence,
            imagePath: imagePath,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$DetectionHistoriesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $DetectionHistoriesTable,
    DetectionHistoryEntry,
    $$DetectionHistoriesTableFilterComposer,
    $$DetectionHistoriesTableOrderingComposer,
    $$DetectionHistoriesTableAnnotationComposer,
    $$DetectionHistoriesTableCreateCompanionBuilder,
    $$DetectionHistoriesTableUpdateCompanionBuilder,
    (
      DetectionHistoryEntry,
      BaseReferences<_$AppDatabase, $DetectionHistoriesTable,
          DetectionHistoryEntry>
    ),
    DetectionHistoryEntry,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$DetectionHistoriesTableTableManager get detectionHistories =>
      $$DetectionHistoriesTableTableManager(_db, _db.detectionHistories);
}
