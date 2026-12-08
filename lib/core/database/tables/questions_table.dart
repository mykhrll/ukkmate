import 'package:drift/drift.dart';

/// Tabel butir soal untuk cache lokal.
class Questions extends Table {
  TextColumn get id => text()();
  TextColumn get packageId => text()();
  TextColumn get questionText => text()();
  TextColumn get options => text()();
  IntColumn get correctIndex => integer()();
  TextColumn get explanation => text().withDefault(const Constant(''))();
  IntColumn get orderIndex => integer().withDefault(const Constant(1))();
  DateTimeColumn get createdAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}