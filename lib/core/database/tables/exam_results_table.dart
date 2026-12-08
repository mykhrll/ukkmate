import 'package:drift/drift.dart';

/// Tabel hasil ujian (exam results) untuk cache lokal.
class ExamResults extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().nullable()();
  TextColumn get sessionId => text().nullable()();
  TextColumn get packageTitle => text()();
  TextColumn get category => text()();
  IntColumn get correctAnswers => integer()();
  IntColumn get incorrectAnswers => integer()();
  IntColumn get totalQuestions => integer()();
  IntColumn get score => integer()();
  BoolColumn get passed => boolean()();
  DateTimeColumn get createdAt => dateTime()();
  BoolColumn get synced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}