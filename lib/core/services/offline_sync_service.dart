import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class OfflineStats {
  final int cachedMaterialsCount, cachedTasksCount, cachedResultsCount, pendingQueueCount;
  final DateTime? lastSyncAt;
  const OfflineStats({required this.cachedMaterialsCount, required this.cachedTasksCount, required this.cachedResultsCount, required this.pendingQueueCount, this.lastSyncAt});
  int get totalCachedItems => cachedMaterialsCount + cachedTasksCount + cachedResultsCount;
}

class OfflineSyncService {
  static final OfflineSyncService _i = OfflineSyncService._internal();
  factory OfflineSyncService() => _i;
  OfflineSyncService._internal();

  static const String _p = 'offline_profile', _m = 'offline_materials', _t = 'offline_tasks', _r = 'offline_results', _pkg = 'offline_packages', _pkgSynced = 'offline_packages_synced', _pr = 'offline_presensi', _q = 'offline_queue', _ls = 'offline_last_sync';

  Future<void> cacheProfile(Map<String, dynamic> data) async => (await SharedPreferences.getInstance()).setString(_p, jsonEncode(data));
  Future<Map<String, dynamic>?> getCachedProfile() async {
    final s = (await SharedPreferences.getInstance()).getString(_p);
    return s != null ? jsonDecode(s) : null;
  }
  Future<void> cacheMaterials(List<dynamic> data) async => (await SharedPreferences.getInstance()).setString(_m, jsonEncode(data));
  Future<List<Map<String, dynamic>>> getCachedMaterials() async => _decode((await SharedPreferences.getInstance()).getString(_m));
  Future<void> cacheTasks(List<dynamic> data) async => (await SharedPreferences.getInstance()).setString(_t, jsonEncode(data));
  Future<List<Map<String, dynamic>>> getCachedTasks() async => _decode((await SharedPreferences.getInstance()).getString(_t));
  Future<void> updateCachedTaskStatus(String id, String status) async {
    final tasks = await getCachedTasks();
    await cacheTasks(tasks.map((e) => e['id'] == id ? {...e, 'status': status} : e).toList());
  }
  Future<void> cacheExamResults(List<dynamic> data) async => (await SharedPreferences.getInstance()).setString(_r, jsonEncode(data));
  Future<List<Map<String, dynamic>>> getCachedExamResults() async => _decode((await SharedPreferences.getInstance()).getString(_r));
  Future<void> prependExamResult(Map<String, dynamic> res) async {
    final list = await getCachedExamResults();
    await cacheExamResults([res, ...list.where((e) => e['id'] != res['id'])]);
  }
  Future<void> removeUnsyncedExamResults() async {
    final list = await getCachedExamResults();
    await cacheExamResults(list.where((e) => e['synced'] != false).toList());
  }
  Future<void> removeExamResultById(String id) async {
    final list = await getCachedExamResults();
    await cacheExamResults(list.where((e) => e['id']?.toString() != id).toList());
  }
  Future<void> cacheExamPackages(List<dynamic> data, {bool markSynced = false}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pkg, jsonEncode(data));
    if (markSynced) {
      await prefs.setBool(_pkgSynced, true);
    }
  }
  Future<bool> hasSyncedExamPackages() async => (await SharedPreferences.getInstance()).getBool(_pkgSynced) ?? false;
  Future<List<Map<String, dynamic>>> getCachedExamPackages() async => _decode((await SharedPreferences.getInstance()).getString(_pkg));
  Future<void> cachePackageQuestions(String id, List<dynamic> data) async => (await SharedPreferences.getInstance()).setString('offline_q_$id', jsonEncode(data));
  Future<List<Map<String, dynamic>>> getCachedPackageQuestions(String id) async => _decode((await SharedPreferences.getInstance()).getString('offline_q_$id'));
  Future<bool> hasPackageQuestionsCached(String id) async => (await getCachedPackageQuestions(id)).isNotEmpty;
  Future<void> cachePresensiRecords(List<dynamic> data) async => (await SharedPreferences.getInstance()).setString(_pr, jsonEncode(data));
  Future<List<Map<String, dynamic>>> getPresensiRecords() async => _decode((await SharedPreferences.getInstance()).getString(_pr));
  Future<void> savePresensiRecord(Map<String, dynamic> record) async {
    final list = await getPresensiRecords();
    final filtered = list.where(
      (e) =>
          !(e['session_id'] == record['session_id'] &&
              e['student_uid'] == record['student_uid']),
    );
    await cachePresensiRecords([record, ...filtered]);
  }
  Future<void> deletePresensiRecord({
    String? id,
    String? sessionId,
    String? studentUid,
  }) async {
    final list = await getPresensiRecords();
    final filtered = list.where((e) {
      if (id != null && id.isNotEmpty && e['id']?.toString() == id) {
        return false;
      }
      if (sessionId != null &&
          studentUid != null &&
          e['session_id']?.toString() == sessionId &&
          e['student_uid']?.toString() == studentUid) {
        return false;
      }
      return true;
    }).toList();
    await cachePresensiRecords(filtered);
  }
  Future<void> enqueueOperation({required String type, required String title, required Map<String, dynamic> payload}) async {
    final q = await getPendingQueue();
    q.add({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'type': type,
      'title': title,
      'payload': payload,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    await (await SharedPreferences.getInstance()).setString(_q, jsonEncode(q));
  }
  Future<List<Map<String, dynamic>>> getPendingQueue() async => _decode((await SharedPreferences.getInstance()).getString(_q));
  Future<void> replacePendingQueue(List<dynamic> data) async => (await SharedPreferences.getInstance()).setString(_q, jsonEncode(data));
  Future<void> setLastSyncNow() async => (await SharedPreferences.getInstance()).setString(_ls, DateTime.now().toIso8601String());
  Future<DateTime?> getLastSyncAt() async {
    final s = (await SharedPreferences.getInstance()).getString(_ls);
    return s != null ? DateTime.tryParse(s) : null;
  }
  Future<OfflineStats> getStats() async {
    final m = await getCachedMaterials(), t = await getCachedTasks(), r = await getCachedExamResults(), q = await getPendingQueue(), ls = await getLastSyncAt();
    return OfflineStats(cachedMaterialsCount: m.length, cachedTasksCount: t.length, cachedResultsCount: r.length, pendingQueueCount: q.length, lastSyncAt: ls);
  }
  /// Clears only offline cache data on logout, preserving user preferences
  /// (theme mode, onboarding tour status, permissions flag, and chat history).
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    final keysToRemove = prefs
        .getKeys()
        .where((k) => k.startsWith('offline_'))
        .toList();
    for (final key in keysToRemove) {
      await prefs.remove(key);
    }
  }
  List<Map<String, dynamic>> _decode(String? s) => s == null ? [] : List<Map<String, dynamic>>.from(jsonDecode(s));
}