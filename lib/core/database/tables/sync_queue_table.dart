import 'package:drift/drift.dart';

/// Tabel antrean sinkronisasi offline untuk cache lokal.
class SyncQueue extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  TextColumn get title => text()();
  TextColumn get payload => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}