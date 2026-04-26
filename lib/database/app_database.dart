import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

@DataClassName('DetectionHistoryEntry')
class DetectionHistories extends Table {
  IntColumn get id => integer().autoIncrement()();

  DateTimeColumn get createdAt => dateTime()();

  BoolColumn get hasFireOrSmoke => boolean()();

  TextColumn get labelsCsv => text()();

  RealColumn get maxConfidence => real().nullable()();

  TextColumn get imagePath => text().withDefault(const Constant(''))();
}

@DriftDatabase(tables: [DetectionHistories])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'safety_eye_detections'));

  @override
  int get schemaVersion => 1;

  Future<int> insertDetection({
    required DateTime createdAt,
    required bool hasFireOrSmoke,
    required String labelsCsv,
    double? maxConfidence,
    String imagePath = '',
  }) {
    return into(detectionHistories).insert(
      DetectionHistoriesCompanion.insert(
        createdAt: createdAt,
        hasFireOrSmoke: hasFireOrSmoke,
        labelsCsv: labelsCsv,
        maxConfidence: maxConfidence != null
            ? Value(maxConfidence)
            : const Value.absent(),
        imagePath: Value(imagePath),
      ),
    );
  }

  Future<List<DetectionHistoryEntry>> watchAllDesc() {
    return (select(detectionHistories)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  Stream<List<DetectionHistoryEntry>> watchHistory() {
    return (select(detectionHistories)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Future<int> deleteDetection(int id) {
    return (delete(detectionHistories)..where((t) => t.id.equals(id))).go();
  }
}
