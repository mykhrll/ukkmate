import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ukkmate/core/database/app_database.dart';

class OfflineStats {
  final int cachedMaterialsCount, cachedTasksCount, cachedResultsCount, pendingQueueCount;
  final DateTime? lastSyncAt;
  const OfflineStats(this.cachedMaterialsCount, this.cachedTasksCount, this.cachedResultsCount, this.pendingQueueCount, this.lastSyncAt);
  int get totalCachedItems => cachedMaterialsCount + cachedTasksCount + cachedResultsCount;
}

class OfflineSyncService {
  static final OfflineSyncService _i = OfflineSyncService._internal();
  factory OfflineSyncService() => _i;
  OfflineSyncService._internal();
  final AppDatabase _db = AppDatabase();

  Future<void> cacheProfile(Map<String, dynamic> p) async { try { await _db.into(_db.profiles).insert(ProfilesCompanion.insert(id: p['id'], firebaseUid: p['firebase_uid'], nama: p['nama'], role: p['role']), mode: InsertMode.replace); } catch (_) {} }
  Future<Map<String, dynamic>?> getCachedProfile() async { try { final r = await _db.select(_db.profiles).get(); return r.isNotEmpty ? {'id': r.first.id, 'nama': r.first.nama} : null; } catch (_) { return null; } }
  Future<void> cacheMaterials(List<dynamic> m) async { try { await _db.delete(_db.materials).go(); for (var i in m) await _db.into(_db.materials).insert(MaterialsCompanion.insert(id: i['id'], title: i['title'])); } catch (_) {} }
  Future<List<Map<String, dynamic>>> getCachedMaterials() async { try { return (await _db.select(_db.materials).get()).map((m) => {'id': m.id, 'title': m.title}).toList(); } catch (_) { return []; } }
  Future<void> cacheTasks(List<dynamic> t) async { try { await _db.delete(_db.tasks).go(); for (var i in t) await _db.into(_db.tasks).insert(TasksCompanion.insert(id: i['id'], title: i['title'], status: i['status'])); } catch (_) {} }
  Future<List<Map<String, dynamic>>> getCachedTasks() async { try { return (await _db.select(_db.tasks).get()).map((t) => {'id': t.id, 'title': t.title, 'status': t.status}).toList(); } catch (_) { return []; } }
  Future<void> updateCachedTaskStatus(String id, String s) async { try { await (_db.update(_db.tasks)..where((t) => t.id.equals(id))).write(TasksCompanion(status: Value(s))); } catch (_) {} }
  Future<void> cacheExamResults(List<dynamic> r) async { try { await _db.delete(_db.examResults).go(); for (var i in r) await _db.into(_db.examResults).insert(ExamResultsCompanion.insert(id: i['id'], packageTitle: i['package_title'], category: i['category'], correctAnswers: i['correct_answers'], incorrectAnswers: i['incorrect_answers'], totalQuestions: i['total_questions'], score: i['score'], passed: i['passed'], createdAt: DateTime.parse(i['created_at']))); } catch (_) {} }
  Future<List<Map<String, dynamic>>> getCachedExamResults() async { try { return (await _db.select(_db.examResults).get()).map((r) => {'id': r.id, 'package_title': r.packageTitle, 'score': r.score}).toList(); } catch (_) { return []; } }
  Future<void> prependExamResult(Map<String, dynamic> r) async { try { await _db.into(_db.examResults).insert(ExamResultsCompanion.insert(id: r['id'], packageTitle: r['package_title'], category: r['category'], correctAnswers: r['correct_answers'], incorrectAnswers: r['incorrect_answers'], totalQuestions: r['total_questions'], score: r['score'], passed: r['passed'], createdAt: DateTime.parse(r['created_at']))); } catch (_) {} }
  Future<void> removeUnsyncedExamResults() async { try { await _db.delete(_db.examResults).where((tbl) => tbl.synced.equals(false)).go(); } catch (_) {} }
  Future<void> cacheExamPackages(List<dynamic> p) async { try { await _db.delete(_db.examPackages).go(); for (var i in p) await _db.into(_db.examPackages).insert(ExamPackagesCompanion.insert(id: i['id'], title: i['title'], createdAt: DateTime.now())); } catch (_) {} }
  Future<List<Map<String, dynamic>>> getCachedExamPackages() async { try { return (await _db.select(_db.examPackages).get()).map((p) => {'id': p.id, 'title': p.title}).toList(); } catch (_) { return []; } }
  Future<void> cachePackageQuestions(String pid, List<dynamic> q) async { try { await _db.delete(_db.questions).where((t) => t.packageId.equals(pid)).go(); for (var i in q) await _db.into(_db.questions).insert(QuestionsCompanion.insert(id: i['id'], packageId: pid, questionText: i['question_text'], options: i['options'], correctIndex: i['correct_index'], createdAt: DateTime.now())); } catch (_) {} }
  Future<List<Map<String, dynamic>>> getCachedPackageQuestions(String pid) async { try { return (await _db.select(_db.questions).where((t) => t.packageId.equals(pid)).get()).map((q) => {'id': q.id, 'question_text': q.questionText}).toList(); } catch (_) { return []; } }
  Future<bool> hasPackageQuestionsCached(String pid) async { try { return (await _db.select(_db.questions).where((t) => t.packageId.equals(pid)).get()).isNotEmpty; } catch (_) { return false; } }
  Future<void> enqueueOperation({required String type, required String title, required Map<String, dynamic> payload}) async { try { await _db.into(_db.syncQueue).insert(SyncQueueCompanion.insert(id: '${DateTime.now().microsecondsSinceEpoch}_$type', type: type, title: title, payload: jsonEncode(payload), createdAt: DateTime.now())); } catch (_) {} }
  Future<List<Map<String, dynamic>>> getPendingQueue() async { try { return (await _db.select(_db.syncQueue).get()).map((q) => {'type': q.type, 'payload': jsonDecode(q.payload)}).toList(); } catch (_) { return []; } }
  Future<void> replacePendingQueue(List<dynamic> q) async { try { await _db.delete(_db.syncQueue).go(); for (var i in q) await _db.into(_db.syncQueue).insert(SyncQueueCompanion.insert(id: i['id'], type: i['type'], title: i['title'], payload: jsonEncode(i['payload']), createdAt: DateTime.now())); } catch (_) {} }
  Future<void> setLastSyncNow() async {}
  Future<DateTime?> getLastSyncAt() async => null;
  Future<OfflineStats> getStats() async => const OfflineStats(0, 0, 0, 0, null);
  Future<void> clearAll() async { try { await _db.delete(_db.profiles).go(); await _db.delete(_db.tasks).go(); await _db.delete(_db.examResults).go(); await _db.delete(_db.syncQueue).go(); } catch (_) {} }
}