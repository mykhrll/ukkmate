import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persistent local cache and sync queue engine backed by SharedPreferences.
class OfflineSyncService {
  static final OfflineSyncService _instance = OfflineSyncService._internal();
  factory OfflineSyncService() => _instance;
  OfflineSyncService._internal();

  static const String _profileKey = 'offline_cache_profile';
  static const String _materialsKey = 'offline_cache_materials';
  static const String _tasksKey = 'offline_cache_tasks';
  static const String _examResultsKey = 'offline_cache_exam_results';
  static const String _packagesKey = 'offline_cache_exam_packages';
  static const String _questionsPrefix = 'offline_cache_questions_';
  static const String _queueKey = 'offline_pending_sync_queue';
  static const String _lastSyncKey = 'offline_last_sync_at';

  Future<void> cacheProfile(Map<String, dynamic> profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(profile));
  }

  Future<Map<String, dynamic>?> getCachedProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileKey);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
  }

  Future<void> cacheMaterials(List<Map<String, dynamic>> materials) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_materialsKey, jsonEncode(materials));
  }

  Future<List<Map<String, dynamic>>> getCachedMaterials() async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeList(prefs.getString(_materialsKey));
  }

  Future<void> cacheTasks(List<Map<String, dynamic>> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tasksKey, jsonEncode(tasks));
  }

  Future<List<Map<String, dynamic>>> getCachedTasks() async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeList(prefs.getString(_tasksKey));
  }

  Future<void> updateCachedTaskStatus(String taskId, String status) async {
    final tasks = await getCachedTasks();
    final updated = tasks.map((task) {
      if (task['id'] == taskId) {
        return {...task, 'status': status};
      }
      return task;
    }).toList();
    await cacheTasks(updated);
  }

  Future<void> cacheExamResults(List<Map<String, dynamic>> results) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_examResultsKey, jsonEncode(results));
  }

  Future<List<Map<String, dynamic>>> getCachedExamResults() async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeList(prefs.getString(_examResultsKey));
  }

  Future<void> prependExamResult(Map<String, dynamic> result) async {
    final current = await getCachedExamResults();
    final id = result['id']?.toString();
    final filtered = current
        .where((item) => id == null || item['id']?.toString() != id)
        .toList();
    await cacheExamResults([result, ...filtered]);
  }

  Future<void> removeUnsyncedExamResults() async {
    final current = await getCachedExamResults();
    final syncedOnly = current.where((item) => item['synced'] != false).toList();
    await cacheExamResults(syncedOnly);
  }

  Future<void> cacheExamPackages(List<Map<String, dynamic>> packages) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_packagesKey, jsonEncode(packages));
  }

  Future<List<Map<String, dynamic>>> getCachedExamPackages() async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeList(prefs.getString(_packagesKey));
  }

  Future<void> cachePackageQuestions(
    String packageId,
    List<Map<String, dynamic>> questions,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_questionsPrefix$packageId', jsonEncode(questions));
  }

  Future<List<Map<String, dynamic>>> getCachedPackageQuestions(
    String packageId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeList(prefs.getString('$_questionsPrefix$packageId'));
  }

  Future<bool> hasPackageQuestionsCached(String packageId) async {
    final items = await getCachedPackageQuestions(packageId);
    return items.isNotEmpty;
  }

  Future<void> enqueueOperation({
    required String type,
    required String title,
    required Map<String, dynamic> payload,
  }) async {
    final queue = await getPendingQueue();
    queue.add({
      'id': '${DateTime.now().microsecondsSinceEpoch}_$type',
      'type': type,
      'title': title,
      'payload': payload,
      'created_at': DateTime.now().toIso8601String(),
    });
    await _saveQueue(queue);
  }

  Future<List<Map<String, dynamic>>> getPendingQueue() async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeList(prefs.getString(_queueKey));
  }

  Future<void> replacePendingQueue(List<Map<String, dynamic>> queue) async {
    await _saveQueue(queue);
  }

  Future<void> setLastSyncNow() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastSyncKey, DateTime.now().toIso8601String());
  }

  Future<DateTime?> getLastSyncAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lastSyncKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<OfflineStats> getStats() async {
    final materials = await getCachedMaterials();
    final tasks = await getCachedTasks();
    final results = await getCachedExamResults();
    final queue = await getPendingQueue();
    final lastSync = await getLastSyncAt();
    return OfflineStats(
      cachedMaterialsCount: materials.length,
      cachedTasksCount: tasks.length,
      cachedResultsCount: results.length,
      pendingQueueCount: queue.length,
      lastSyncAt: lastSync,
    );
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.remove(_profileKey),
      prefs.remove(_materialsKey),
      prefs.remove(_tasksKey),
      prefs.remove(_examResultsKey),
      prefs.remove(_queueKey),
      prefs.remove(_lastSyncKey),
    ]);
  }

  Future<void> _saveQueue(List<Map<String, dynamic>> queue) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_queueKey, jsonEncode(queue));
  }

  List<Map<String, dynamic>> _decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    return decoded
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }
}

class OfflineStats {
  final int cachedMaterialsCount;
  final int cachedTasksCount;
  final int cachedResultsCount;
  final int pendingQueueCount;
  final DateTime? lastSyncAt;

  const OfflineStats({
    required this.cachedMaterialsCount,
    required this.cachedTasksCount,
    required this.cachedResultsCount,
    required this.pendingQueueCount,
    required this.lastSyncAt,
  });

  int get totalCachedItems =>
      cachedMaterialsCount + cachedTasksCount + cachedResultsCount;
}
