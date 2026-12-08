import 'package:drift/drift.dart';

/// Tabel presensi ujian untuk validasi kehadiran via QR Code.
class Presensi extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text()();
  TextColumn get studentId => text()();
  DateTimeColumn get timestamp => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}