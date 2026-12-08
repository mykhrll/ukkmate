import 'package:drift/drift.dart';

/// Tabel profil pengguna (siswa & guru) untuk cache lokal.
class Profiles extends Table {
  TextColumn get id => text()();
  TextColumn get firebaseUid => text()();
  TextColumn get email => text().nullable()();
  TextColumn get nama => text()();
  TextColumn get nisn => text().nullable()();
  TextColumn get role => text()();
  TextColumn get avatarPath => text().nullable()();
  TextColumn get className => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}