import 'package:drift/drift.dart';

/// Tabel paket soal untuk cache lokal.
class ExamPackages extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get category => text().withDefault(const Constant(''))();
  TextColumn get difficulty => text().withDefault(const Constant(''))();
  IntColumn get questionCount => integer().withDefault(const Constant(10))();
  IntColumn get durationMinutes => integer().withDefault(const Constant(45))();
  BoolColumn get isFeatured => boolean().withDefault(const Constant(false))();
  BoolColumn get isOfflineDefault => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}