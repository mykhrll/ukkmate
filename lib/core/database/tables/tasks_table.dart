import 'package:drift/drift.dart';

/// Tabel tugas praktikum untuk cache lokal.
class Tasks extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get status => text()();
  TextColumn get dueDate => text().nullable()();
  TextColumn get submissionPath => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}