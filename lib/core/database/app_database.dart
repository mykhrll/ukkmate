import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:ukkmate/core/database/tables/exam_packages_table.dart';
import 'package:ukkmate/core/database/tables/exam_results_table.dart';
import 'package:ukkmate/core/database/tables/materials_table.dart';
import 'package:ukkmate/core/database/tables/profiles_table.dart';
import 'package:ukkmate/core/database/tables/questions_table.dart';
import 'package:ukkmate/core/database/tables/sync_queue_table.dart';
import 'package:ukkmate/core/database/tables/tasks_table.dart';

part 'app_database.g.dart';

/// Inisialisasi database Drift (SQLite) untuk penyimpanan lokal offline-first.
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = p.join(dbFolder.path, 'ukkmate_local.db');
    return NativeDatabase.createInBackground(File(file));
  });
}

@DriftDatabase(tables: [
  Profiles,
  ExamResults,
  Tasks,
  Materials,
  ExamPackages,
  Questions,
  SyncQueue,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;
}