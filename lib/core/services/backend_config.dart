import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ukkmate/core/config/env_config.dart';
import 'package:ukkmate/core/constants/app_version.dart';
import 'package:ukkmate/core/services/offline_sync_service.dart';
import 'package:ukkmate/core/services/session_cookie_service.dart';
import 'package:ukkmate/features/latihan/ukk_question_bank.dart';

/// Configuration and service bridge for Backend (Firebase & Supabase).
///
/// Reads API keys/URLs from `.env` via [EnvConfig] and coordinates
/// online/offline persistence with [OfflineSyncService].
class BackendConfig {
  static final BackendConfig _instance = BackendConfig._internal();
  factory BackendConfig() => _instance;
  BackendConfig._internal();

  static bool _initialized = false;
  static final firebase_auth.FirebaseAuth _firebaseAuth =
      firebase_auth.FirebaseAuth.instance;
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email'],
    serverClientId: kIsWeb
        ? null
        : '318721086619-043tac87t5p6fcusaa153aiup60db82o.apps.googleusercontent.com',
  );
  final OfflineSyncService _offlineSync = OfflineSyncService();

  bool get isInitialized => _initialized;
  SupabaseClient get client {
    if (!_initialized) {
      throw StateError(
        'Supabase belum diinisialisasi. Periksa berkas .env (SUPABASE_URL & SUPABASE_PUBLISHABLE_KEY).',
      );
    }
    return Supabase.instance.client;
  }

  firebase_auth.User? get currentUser {
    try {
      return _firebaseAuth.currentUser;
    } catch (_) {
      return null;
    }
  }

  Stream<firebase_auth.User?> get authStateChanges =>
      _firebaseAuth.authStateChanges();

  /// Configured backend providers
  final String primaryBackend = 'Firebase Auth & Supabase Database';
  final String secondaryBackend = 'Firebase Cloud Messaging & Analytics';

  String get supabaseUrl => EnvConfig.supabaseUrl;
  String get supabasePublishableKey => EnvConfig.supabasePublishableKey;
  String get firebaseProjectId => EnvConfig.firebaseProjectId;
  String get appVersion => AppVersion.full;

  static String defaultAvatarAsset(String? gender) {
    final g = (gender ?? '').trim().toUpperCase();
    if (g == 'P' || g == 'PEREMPUAN' || g == 'F') {
      return 'assets/pp_default_perempuan.jpg';
    }
    return 'assets/pp_default_laki-laki.jpg';
  }

  Future<void> initialize() async {
    if (_initialized) return;
    await EnvConfig.load();
    if (!EnvConfig.hasSupabaseConfig) {
      return;
    }
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabasePublishableKey,
      accessToken: () async {
        final user = _firebaseAuth.currentUser;
        return user == null ? null : await user.getIdToken();
      },
    );
    _initialized = true;
  }

  Future<Map<String, dynamic>?> getCurrentProfile({
    String? nisn,
    String? nama,
    String? major,
    String? jenisKelamin,
  }) async {
    final user = currentUser;
    if (user == null) {
      final cached = await _offlineSync.getCachedProfile();
      if (cached != null) return cached;
      final session = await SessionCookieService().getAccountSession();
      if (session != null) {
        return {
          'firebase_uid': session['uid'],
          'nama': session['nama'],
          'role': session['role'] ?? 'siswa',
          'major': session['major'],
        };
      }
      return null;
    }

    try {
      final existingProfile = await client
          .from('users')
          .select()
          .eq('firebase_uid', user.uid)
          .maybeSingle();
      late Map<String, dynamic> profile;
      if (existingProfile == null) {
        profile = await client
            .from('users')
            .insert({
              'firebase_uid': user.uid,
              'email': user.email,
              'nama': nama ?? user.displayName ?? '',
              if (nisn != null) 'nisn': nisn,
              if (major != null) 'major': major,
              if (jenisKelamin != null) 'jenis_kelamin': jenisKelamin,
            })
            .select()
            .single();
      } else {
        final updates = <String, dynamic>{};
        profile = Map<String, dynamic>.from(existingProfile);
        if (user.email != null && profile['email'] != user.email) {
          updates['email'] = user.email;
        }
        if (nama != null && profile['nama'] != nama) updates['nama'] = nama;
        if (major != null && profile['major'] != major) updates['major'] = major;
        if (jenisKelamin != null && profile['jenis_kelamin'] != jenisKelamin) {
          updates['jenis_kelamin'] = jenisKelamin;
        }
        if (updates.isNotEmpty) {
          await client.from('users').update(updates).eq('id', profile['id']);
          profile = {...profile, ...updates};
        }
      }
      await _offlineSync.cacheProfile(profile);
      final avatarPath = profile['avatar_path'] as String?;
      if (avatarPath != null) {
        try {
          profile['avatar_url'] = await client.storage
              .from('avatars')
              .createSignedUrl(avatarPath, 300);
          await _offlineSync.cacheProfile(profile);
        } catch (_) {}
      }
      await SessionCookieService().saveAccountSession(
        uid: user.uid,
        role: profile['role'] as String? ?? 'siswa',
        nama: profile['nama'] as String?,
        major: profile['major'] as String?,
      );
      await _offlineSync.setLastSyncNow();
      return profile;
    } catch (_) {
      final cached = await _offlineSync.getCachedProfile();
      if (cached != null) return cached;
      final session = await SessionCookieService().getAccountSession();
      if (session != null) {
        return {
          'firebase_uid': session['uid'] ?? user.uid,
          'email': user.email,
          'nama': session['nama'] ?? user.displayName,
          'role': session['role'] ?? 'siswa',
          'major': session['major'],
        };
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> updateProfile({
    required String nama,
    String? nisn,
    String? major,
    String? jenisKelamin,
  }) async {
    final trimmedNama = nama.trim();
    if (trimmedNama.isEmpty) {
      throw ArgumentError('Nama lengkap tidak boleh kosong.');
    }
    final trimmedNisn = nisn?.trim();
    if (trimmedNisn != null &&
        trimmedNisn.isNotEmpty &&
        !RegExp(r'^\d{10}$').hasMatch(trimmedNisn)) {
      throw ArgumentError('NISN harus berupa 10 digit angka.');
    }
    final normalizedMajor = major == null || major.trim().isEmpty
        ? null
        : (major.trim().toUpperCase() == 'TKJ' ? 'TKJ' : 'RPL');
    final normalizedGender = jenisKelamin == null || jenisKelamin.trim().isEmpty
        ? null
        : (jenisKelamin.trim().toUpperCase().startsWith('P') ? 'P' : 'L');

    final current = await getCurrentProfile();
    final updatedLocal = <String, dynamic>{
      ...?current,
      'nama': trimmedNama,
      if (trimmedNisn != null && trimmedNisn.isNotEmpty) 'nisn': trimmedNisn,
      if (normalizedMajor != null) 'major': normalizedMajor,
      if (normalizedGender != null) 'jenis_kelamin': normalizedGender,
    };
    await _offlineSync.cacheProfile(updatedLocal);

    try {
      final user = currentUser;
      if (user != null) {
        await user.updateDisplayName(trimmedNama);
      }
      final profileId = current?['id'];
      if (_initialized && profileId != null) {
        final payload = <String, dynamic>{
          'nama': trimmedNama,
          if (trimmedNisn != null && trimmedNisn.isNotEmpty) 'nisn': trimmedNisn,
          if (normalizedMajor != null) 'major': normalizedMajor,
          if (normalizedGender != null) 'jenis_kelamin': normalizedGender,
        };
        await client.from('users').update(payload).eq('id', profileId);
        await _offlineSync.setLastSyncNow();
      }
    } catch (_) {
      await _offlineSync.enqueueOperation(
        type: 'update_profile',
        title: 'Pembaruan Profil Siswa',
        payload: {
          'nama': trimmedNama,
          if (trimmedNisn != null && trimmedNisn.isNotEmpty) 'nisn': trimmedNisn,
          if (normalizedMajor != null) 'major': normalizedMajor,
          if (normalizedGender != null) 'jenis_kelamin': normalizedGender,
        },
      );
    }
    return updatedLocal;
  }

  Future<String?> resolveLoginEmail(String identifier) async {
    final trimmed = identifier.trim();
    if (trimmed.contains('@')) return trimmed;
    if (!_initialized) return null;

    final resolved = await client.rpc(
      'resolve_login_email',
      params: {'p_identifier': trimmed},
    );
    if (resolved is String && resolved.trim().isNotEmpty) {
      return resolved.trim();
    }
    return null;
  }

  Future<String> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final trimmed = email.trim();
    final resolvedEmail = trimmed.contains('@')
        ? trimmed
        : await resolveLoginEmail(trimmed);
    if (resolvedEmail == null || resolvedEmail.isEmpty) {
      throw StateError(
        RegExp(r'^\d{18}$').hasMatch(trimmed)
            ? 'NIP guru belum terdaftar atau belum ditautkan oleh admin di Supabase.'
            : 'NISN siswa belum terdaftar atau belum memiliki akun.',
      );
    }

    await _firebaseAuth.signInWithEmailAndPassword(
      email: resolvedEmail,
      password: password,
    );
    final profile = await getCurrentProfile();
    if (profile == null) {
      throw StateError(
        'Profil belum tersedia. Periksa migration Firebase Auth bridge dan Third-Party Auth Supabase.',
      );
    }
    return profile['role'] as String? ?? 'siswa';
  }

  Future<String?> getLockedStudentMajor() async {
    final profile = await _offlineSync.getCachedProfile();
    final session = profile == null
        ? await SessionCookieService().getAccountSession()
        : null;
    final source = profile ?? session;
    if (source == null) return null;
    final role = (source['role'] as String? ?? 'siswa').toLowerCase();
    if (role == 'guru' || role == 'admin') return null;
    final major = (source['major'] as String? ?? '').trim().toUpperCase();
    if (major == 'RPL' || major == 'TKJ') return major;
    return null;
  }

  Future<bool> registerUser({
    required String nisn,
    required String nama,
    required String email,
    required String password,
    required String confirmPassword,
    String major = 'RPL',
    String jenisKelamin = 'L',
  }) async {
    if (password != confirmPassword) {
      throw ArgumentError('Konfirmasi kata sandi tidak cocok.');
    }
    if (password.length < 8) {
      throw ArgumentError('Kata sandi minimal 8 karakter.');
    }
    final normalizedMajor = major.trim().toUpperCase() == 'TKJ' ? 'TKJ' : 'RPL';
    final normalizedGender =
        jenisKelamin.trim().toUpperCase().startsWith('P') ? 'P' : 'L';

    final response = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await response.user?.updateDisplayName(nama);
    await getCurrentProfile(
      nisn: nisn,
      nama: nama,
      major: normalizedMajor,
      jenisKelamin: normalizedGender,
    );
    return response.user != null;
  }

  Future<Map<String, dynamic>?> lookupNisnRegistry(String nisn) async {
    final trimmed = nisn.trim();
    if (!RegExp(r'^\d{10}$').hasMatch(trimmed) || !_initialized) return null;
    try {
      final res = await client.rpc(
        'lookup_nisn_registry',
        params: {'p_nisn': trimmed},
      );
      if (res is Map) return Map<String, dynamic>.from(res);
    } catch (_) {}
    return null;
  }

  Future<String> sendGeminiChat({
    required String prompt,
    required String model,
    required String thinkingLevel,
    List<Map<String, dynamic>> history = const [],
    List<Map<String, dynamic>> attachments = const [],
    Map<String, dynamic> userContext = const {},
  }) async {
    if (!_initialized) {
      throw StateError('Supabase belum terinisialisasi.');
    }
    final response = await client.functions.invoke(
      'gemini-chat',
      body: {
        'prompt': prompt,
        'model': model,
        'thinkingLevel': thinkingLevel,
        'history': history,
        'attachments': attachments,
        'userContext': userContext,
      },
    );
    final data = response.data;
    if (data is Map && data['reply'] is String) {
      return data['reply'] as String;
    }
    if (data is Map && data['error'] != null) {
      throw StateError(data['error'].toString());
    }
    throw StateError('Respons Gemini tidak dikenali.');
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _firebaseAuth.sendPasswordResetEmail(email: email);
  }

  Future<String?> signInWithGoogle() async {
    if (kIsWeb) {
      final provider = firebase_auth.GoogleAuthProvider();
      provider.setCustomParameters({'prompt': 'select_account'});
      final cred = await _firebaseAuth.signInWithPopup(provider);
      final profile = await getCurrentProfile(nama: cred.user?.displayName);
      return profile?['role'] as String? ?? 'siswa';
    }

    await _googleSignIn.signOut();
    final account = await _googleSignIn.signIn();
    if (account == null) return null;

    final googleAuthentication = await account.authentication;
    final idToken = googleAuthentication.idToken;
    if (idToken == null) {
      throw StateError('Google tidak mengembalikan ID token.');
    }
    final credential = firebase_auth.GoogleAuthProvider.credential(
      idToken: idToken,
      accessToken: googleAuthentication.accessToken,
    );
    await _firebaseAuth.signInWithCredential(credential);
    final profile = await getCurrentProfile(nama: account.displayName);
    return profile?['role'] as String? ?? 'siswa';
  }

  Future<void> signOut() async {
    await _firebaseAuth.signOut();
    if (!kIsWeb) {
      try {
        await _googleSignIn.signOut();
      } catch (_) {}
    }
    await SessionCookieService().clearAccountSession();
    await _offlineSync.clearAll();
  }

  Future<String> startExamSession() async {
    final profile = await getCurrentProfile();
    if (profile == null) {
      throw StateError('Silakan masuk untuk memulai sesi ujian.');
    }
    final row = await client
        .from('exam_sessions')
        .insert({'user_id': profile['id']})
        .select('id')
        .single();
    return row['id'] as String;
  }

  Future<void> endExamSession({
    required String sessionId,
    required String status,
  }) async {
    final profile = await getCurrentProfile();
    if (profile == null) throw StateError('Sesi akun tidak aktif.');
    if (!{'completed', 'abandoned'}.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Status sesi tidak valid.');
    }
    await client
        .from('exam_sessions')
        .update({
          'finished_at': DateTime.now().toUtc().toIso8601String(),
          'status': status,
        })
        .eq('id', sessionId)
        .eq('user_id', profile['id']);
  }

  Future<Map<String, dynamic>> submitExamResult({
    String? sessionId,
    required String packageTitle,
    required String category,
    required int correctAnswers,
    required int incorrectAnswers,
    required int totalQuestions,
  }) async {
    final safeTotal = totalQuestions <= 0 ? 1 : totalQuestions;
    final computedScore = ((correctAnswers / safeTotal) * 100).round();
    final localRecord = <String, dynamic>{
      'id': 'local_${DateTime.now().microsecondsSinceEpoch}',
      if (sessionId != null) 'session_id': sessionId,
      'package_title': packageTitle,
      'category': category,
      'correct_answers': correctAnswers,
      'incorrect_answers': incorrectAnswers,
      'total_questions': safeTotal,
      'score': computedScore,
      'passed': computedScore >= 75,
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'synced': false,
    };

    final safeSessionId =
        sessionId != null &&
            RegExp(
              r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
            ).hasMatch(sessionId)
        ? sessionId
        : null;
    try {
      if (_initialized && currentUser != null) {
        final rpcResult = await client.rpc(
          'submit_exam_result',
          params: {
            'p_session_id': safeSessionId,
            'p_package_title': packageTitle,
            'p_category': category,
            'p_correct_answers': correctAnswers,
            'p_incorrect_answers': incorrectAnswers,
            'p_total_questions': safeTotal,
          },
        );
        if (rpcResult is Map) {
          final remoteRecord = {
            ...Map<String, dynamic>.from(rpcResult),
            'synced': true,
          };
          await _offlineSync.prependExamResult(remoteRecord);
          await _offlineSync.setLastSyncNow();
          return remoteRecord;
        }
      }
    } catch (_) {
      // Fall through to local persistence + queue
    }

    await _offlineSync.prependExamResult(localRecord);
    await _offlineSync.enqueueOperation(
      type: 'submit_exam_result',
      title: 'Hasil $packageTitle (Skor $computedScore)',
      payload: {
        'session_id': safeSessionId,
        'package_title': packageTitle,
        'category': category,
        'correct_answers': correctAnswers,
        'incorrect_answers': incorrectAnswers,
        'total_questions': safeTotal,
      },
    );
    return localRecord;
  }

  Future<List<Map<String, dynamic>>> fetchExamResults() async {
    final cached = await _offlineSync.getCachedExamResults();
    if (!_initialized || currentUser == null) {
      return cached;
    }

    try {
      final profile = await getCurrentProfile();
      if (profile == null || profile['id'] == null) return cached;
      final rows = await client
          .from('exam_results')
          .select()
          .eq('user_id', profile['id'])
          .order('created_at', ascending: false);
      final remote = List<Map<String, dynamic>>.from(rows)
          .map((item) => {...item, 'synced': true})
          .toList();
      final unsyncedLocal = cached
          .where((item) => item['synced'] == false)
          .toList();
      final merged = [...unsyncedLocal, ...remote];
      await _offlineSync.cacheExamResults(merged);
      await _offlineSync.setLastSyncNow();
      return merged;
    } catch (_) {
      return cached;
    }
  }

  Future<void> deleteExamResult({
    required String id,
    bool synced = true,
  }) async {
    if (synced && _initialized && currentUser != null) {
      final profile = await getCurrentProfile();
      if (profile != null && profile['id'] != null) {
        await client
            .from('exam_results')
            .delete()
            .eq('id', id)
            .eq('user_id', profile['id']);
      }
    }
    await _offlineSync.removeExamResultById(id);
    final queue = await _offlineSync.getPendingQueue();
    final filteredQueue = queue.where((item) {
      if (item['type'] != 'exam_result') return true;
      final payload = item['payload'];
      if (payload is Map && payload['local_id']?.toString() == id) {
        return false;
      }
      return item['id']?.toString() != id;
    }).toList();
    if (filteredQueue.length != queue.length) {
      await _offlineSync.replacePendingQueue(filteredQueue);
    }
  }

  Future<void> clearAllExamResults() async {
    if (_initialized && currentUser != null) {
      final profile = await getCurrentProfile();
      if (profile != null && profile['id'] != null) {
        await client
            .from('exam_results')
            .delete()
            .eq('user_id', profile['id']);
      }
    }
    await _offlineSync.cacheExamResults(const []);
    final queue = await _offlineSync.getPendingQueue();
    final filteredQueue = queue
        .where((item) => item['type'] != 'exam_result')
        .toList();
    if (filteredQueue.length != queue.length) {
      await _offlineSync.replacePendingQueue(filteredQueue);
    }
  }

  Future<void> updatePassword(String password) async {
    if (password.length < 8) {
      throw ArgumentError('Kata sandi minimal 8 karakter.');
    }
    final user = currentUser;
    if (user == null) throw StateError('Sesi Firebase tidak aktif.');
    await user.updatePassword(password);
  }

  Future<List<Map<String, dynamic>>> fetchMaterials() async {
    try {
      final rows = await client
          .from('materials')
          .select()
          .order('created_at', ascending: false);
      final list = List<Map<String, dynamic>>.from(rows);
      await _offlineSync.cacheMaterials(list);
      await _offlineSync.setLastSyncNow();
      return list;
    } catch (_) {
      final cached = await _offlineSync.getCachedMaterials();
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> fetchTasks() async {
    try {
      final profile = await getCurrentProfile();
      if (profile == null) {
        throw StateError('Silakan masuk untuk melihat tugas.');
      }
      final rows = await client
          .from('tasks')
          .select()
          .eq('user_id', profile['id'])
          .order('due_date');
      final list = List<Map<String, dynamic>>.from(rows);
      await _offlineSync.cacheTasks(list);
      await _offlineSync.setLastSyncNow();
      return list;
    } catch (_) {
      final cached = await _offlineSync.getCachedTasks();
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }

  Future<void> updateTaskStatus({
    required String taskId,
    required String status,
  }) async {
    if (!{'pending', 'in_progress', 'completed'}.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Status tugas tidak valid.');
    }
    await _offlineSync.updateCachedTaskStatus(taskId, status);

    try {
      final profile = await getCurrentProfile();
      if (profile == null) {
        throw StateError('Silakan masuk untuk memperbarui tugas.');
      }
      await client
          .from('tasks')
          .update({'status': status})
          .eq('id', taskId)
          .eq('user_id', profile['id']);
      await _offlineSync.setLastSyncNow();
    } catch (_) {
      await _offlineSync.enqueueOperation(
        type: 'update_task_status',
        title: 'Pembaruan Status Tugas ($status)',
        payload: {'task_id': taskId, 'status': status},
      );
    }
  }

  Future<String> uploadAvatar({
    required Uint8List bytes,
    required String extension,
    required String contentType,
  }) async {
    final profile = await getCurrentProfile();
    if (profile == null) {
      throw StateError('Silakan masuk untuk mengunggah avatar.');
    }
    final normalizedExtension = extension.toLowerCase().replaceFirst('.', '');
    if (!{'jpg', 'jpeg', 'png', 'webp'}.contains(normalizedExtension)) {
      throw ArgumentError.value(
        extension,
        'extension',
        'Format avatar tidak didukung.',
      );
    }

    final firebaseUid = currentUser!.uid;
    final path = '$firebaseUid/avatar.$normalizedExtension';
    await client.storage
        .from('avatars')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(upsert: true, contentType: contentType),
        );
    await client
        .from('users')
        .update({'avatar_path': path})
        .eq('id', profile['id']);
    await _offlineSync.setLastSyncNow();
    return path;
  }

  Future<String> uploadAssignment({
    required String taskId,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final profile = await getCurrentProfile();
    if (profile == null) {
      throw StateError('Silakan masuk untuk mengunggah tugas.');
    }
    final safeFileName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final firebaseUid = currentUser!.uid;
    final path = '$firebaseUid/$taskId/$safeFileName';
    await client.storage
        .from('assignments')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(upsert: true, contentType: contentType),
        );
    await client
        .from('tasks')
        .update({'submission_path': path, 'status': 'completed'})
        .eq('id', taskId)
        .eq('user_id', profile['id']);
    await _offlineSync.updateCachedTaskStatus(taskId, 'completed');
    await _offlineSync.setLastSyncNow();
    return path;
  }

  Future<SyncExecutionResult> syncPendingOperations() async {
    final queue = await _offlineSync.getPendingQueue();
    if (!_initialized || currentUser == null) {
      return SyncExecutionResult(
        syncedCount: 0,
        remainingCount: queue.length,
        message: 'Masuk terlebih dahulu untuk menyinkronkan data ke server.',
      );
    }

    final profile = await getCurrentProfile();
    if (profile == null || profile['id'] == null) {
      return SyncExecutionResult(
        syncedCount: 0,
        remainingCount: queue.length,
        message: 'Profil akun tidak ditemukan di server.',
      );
    }

    final remaining = <Map<String, dynamic>>[];
    int syncedCount = 0;

    for (final item in queue) {
      final type = item['type'] as String? ?? '';
      final payload = item['payload'] is Map
          ? Map<String, dynamic>.from(item['payload'] as Map)
          : <String, dynamic>{};
      try {
        if (type == 'update_task_status') {
          await client
              .from('tasks')
              .update({'status': payload['status']})
              .eq('id', payload['task_id'])
              .eq('user_id', profile['id']);
          syncedCount++;
        } else if (type == 'update_profile') {
          await client
              .from('users')
              .update(payload)
              .eq('id', profile['id']);
          syncedCount++;
        } else if (type == 'submit_exam_result') {
          final rawSid = payload['session_id']?.toString();
          final validSid =
              rawSid != null &&
                  RegExp(
                    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
                  ).hasMatch(rawSid)
              ? rawSid
              : null;
          try {
            await client.rpc(
              'submit_exam_result',
              params: {
                'p_session_id': validSid,
                'p_package_title': payload['package_title'],
                'p_category': payload['category'],
                'p_correct_answers': payload['correct_answers'],
                'p_incorrect_answers': payload['incorrect_answers'],
                'p_total_questions': payload['total_questions'],
              },
            );
          } catch (_) {
            // Retry without session_id in case the session row no longer exists
            await client.rpc(
              'submit_exam_result',
              params: {
                'p_session_id': null,
                'p_package_title': payload['package_title'],
                'p_category': payload['category'],
                'p_correct_answers': payload['correct_answers'],
                'p_incorrect_answers': payload['incorrect_answers'],
                'p_total_questions': payload['total_questions'],
              },
            );
          }
          await _offlineSync.removeUnsyncedExamResults();
          syncedCount++;
        } else if (type == 'record_attendance') {
          await client.from('exam_attendance').upsert({
            'session_id': payload['session_id'],
            'student_uid': payload['student_uid'],
            'student_name': payload['student_name'],
            'package_title': payload['package_title'],
            'scanned_by': profile['id'],
            'scanned_at': payload['scanned_at'],
          }, onConflict: 'session_id,student_uid');
          syncedCount++;
        } else {
          remaining.add(item);
        }
      } catch (e) {
        remaining.add({...item, 'last_error': e.toString()});
      }
    }

    await _offlineSync.replacePendingQueue(remaining);
    if (syncedCount > 0 || remaining.isEmpty) {
      await _offlineSync.setLastSyncNow();
    }

    return SyncExecutionResult(
      syncedCount: syncedCount,
      remainingCount: remaining.length,
      message: remaining.isEmpty
          ? (syncedCount == 0
                ? 'Semua data sudah tersinkronisasi.'
                : '$syncedCount antrean berhasil disinkronkan.')
          : '$syncedCount berhasil, ${remaining.length} antrean masih tertunda.',
    );
  }

  Future<SyncExecutionResult?> runAutoSyncIfNeeded() async {
    if (!_initialized || currentUser == null) return null;
    final pending = await _offlineSync.getPendingQueue();
    if (pending.isEmpty) return null;
    return syncPendingOperations();
  }

  Future<String> createStorageDownloadUrl({
    required String bucket,
    required String path,
  }) {
    if (!{'avatars', 'materials', 'assignments'}.contains(bucket)) {
      throw ArgumentError.value(bucket, 'bucket', 'Bucket tidak dikenal.');
    }
    return client.storage.from(bucket).createSignedUrl(path, 300);
  }

  Future<List<Map<String, dynamic>>> fetchExamPackages() async {
    try {
      if (_initialized && currentUser != null) {
        final rows = await client
            .from('exam_packages')
            .select()
            .order('created_at', ascending: true);
        final list = List<Map<String, dynamic>>.from(rows);
        await _offlineSync.cacheExamPackages(list, markSynced: true);
        await _offlineSync.setLastSyncNow();
        return list;
      }
    } catch (_) {}

    final cached = await _offlineSync.getCachedExamPackages();
    final hasSynced = await _offlineSync.hasSyncedExamPackages();
    if (cached.isNotEmpty || hasSynced) return cached;

    final lockedMajor = await getLockedStudentMajor();
    final filteredDefaults = lockedMajor == null
        ? UkkQuestionBank.defaultPackages
        : UkkQuestionBank.defaultPackages.where((pkg) {
            final cat = (pkg['category'] as String? ?? '').toLowerCase();
            final isTkj =
                cat.contains('jaringan') ||
                cat.contains('tkj') ||
                cat.contains('server') ||
                cat.contains('keamanan');
            return lockedMajor == 'TKJ' ? isTkj : !isTkj;
          }).toList();
    await _offlineSync.cacheExamPackages(filteredDefaults);
    return filteredDefaults;
  }

  Future<List<UkkQuestion>> fetchPackageQuestions(String? packageId) async {
    if (packageId != null && packageId.isNotEmpty) {
      try {
        if (_initialized && currentUser != null) {
          final rows = await client
              .from('questions')
              .select()
              .eq('package_id', packageId)
              .order('order_index', ascending: true);
          final list = List<Map<String, dynamic>>.from(rows);
          await _offlineSync.cachePackageQuestions(packageId, list);
          await _offlineSync.setLastSyncNow();
          return list.map(UkkQuestion.fromMap).toList();
        }
      } catch (_) {}

      final cached = await _offlineSync.getCachedPackageQuestions(packageId);
      if (cached.isNotEmpty) {
        return cached.map(UkkQuestion.fromMap).toList();
      }
    }

    final fallback = UkkQuestionBank.questionsForPackage(packageId);
    if (packageId != null && packageId.isNotEmpty) {
      await _offlineSync.cachePackageQuestions(
        packageId,
        fallback.map((q) => q.toMap()).toList(),
      );
    }
    return fallback;
  }

  Future<int> downloadPackageForOffline(String packageId) async {
    final questions = await fetchPackageQuestions(packageId);
    await _offlineSync.cachePackageQuestions(
      packageId,
      questions.map((q) => q.toMap()).toList(),
    );
    return questions.length;
  }

  Future<Map<String, dynamic>> fetchGuruOverview() async {
    final teacherProfile = await getCurrentProfile();
    List<Map<String, dynamic>> classes = const [];
    List<Map<String, dynamic>> students = const [];
    List<Map<String, dynamic>> examResults = const [];
    List<Map<String, dynamic>> examSessions = const [];

    if (_initialized && currentUser != null) {
      try {
        final classRows = await client
            .from('classes')
            .select()
            .order('name', ascending: true);
        classes = List<Map<String, dynamic>>.from(classRows);
      } catch (_) {}

      try {
        final studentRows = await client
            .from('users')
            .select()
            .eq('role', 'siswa')
            .order('nama', ascending: true);
        students = List<Map<String, dynamic>>.from(studentRows);
      } catch (_) {}

      try {
        final resultRows = await client
            .from('exam_results')
            .select()
            .order('created_at', ascending: false);
        examResults = List<Map<String, dynamic>>.from(resultRows);
      } catch (_) {}

      try {
        final sessionRows = await client
            .from('exam_sessions')
            .select()
            .order('started_at', ascending: false)
            .limit(20);
        examSessions = List<Map<String, dynamic>>.from(sessionRows);
      } catch (_) {}
    }

    return {
      'teacherProfile': teacherProfile,
      'classes': classes,
      'students': students,
      'examResults': examResults,
      'examSessions': examSessions,
    };
  }

  Future<void> assignTaskToStudent({
    required String studentId,
    required String title,
    DateTime? dueDate,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Judul tugas tidak boleh kosong.');
    }
    if (!_initialized || currentUser == null) {
      throw StateError('Masuk sebagai guru terlebih dahulu untuk mengirim tugas.');
    }
    await client.from('tasks').insert({
      'user_id': studentId,
      'title': trimmed,
      'status': 'pending',
      'due_date': (dueDate ?? DateTime.now().add(const Duration(days: 2)))
          .toIso8601String()
          .split('T')
          .first,
    });
  }

  Future<Map<String, dynamic>> createExamPackage({
    required String title,
    required String description,
    required String category,
    required String difficulty,
    required int durationMinutes,
  }) async {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      throw ArgumentError('Judul paket tidak boleh kosong.');
    }

    final payload = {
      'title': trimmedTitle,
      'description': description.trim(),
      'category': category,
      'difficulty': difficulty,
      'question_count': 5,
      'duration_minutes': durationMinutes,
      'is_featured': false,
      'is_offline_default': false,
    };

    if (_initialized && currentUser != null) {
      final inserted = await client
          .from('exam_packages')
          .insert(payload)
          .select()
          .single();
      final current = await _offlineSync.getCachedExamPackages();
      await _offlineSync.cacheExamPackages([...current, inserted]);
      return Map<String, dynamic>.from(inserted);
    }

    final localPkg = {
      'id': 'local_pkg_${DateTime.now().millisecondsSinceEpoch}',
      ...payload,
    };
    final current = await _offlineSync.getCachedExamPackages();
    final base = current.isNotEmpty ? current : UkkQuestionBank.defaultPackages;
    await _offlineSync.cacheExamPackages([...base, localPkg]);
    return localPkg;
  }

  Future<Map<String, dynamic>> recordExamAttendance({
    required String sessionId,
    required String studentUid,
    String? studentName,
    String? packageTitle,
    DateTime? scannedAt,
  }) async {
    final timestamp = (scannedAt ?? DateTime.now()).toIso8601String();
    final localRecord = <String, dynamic>{
      'id': 'presensi_${sessionId}_$studentUid',
      'session_id': sessionId,
      'student_uid': studentUid,
      'student_name': studentName ?? 'Peserta Asesi',
      'package_title': packageTitle ?? 'Simulasi CBT UKK',
      'scanned_at': timestamp,
      'synced': false,
    };

    if (_initialized && currentUser != null) {
      try {
        final profile = await getCurrentProfile();
        final rows = await client
            .from('exam_attendance')
            .upsert({
              'session_id': sessionId,
              'student_uid': studentUid,
              'student_name': localRecord['student_name'],
              'package_title': localRecord['package_title'],
              'scanned_by': profile?['id'],
              'scanned_at': timestamp,
            }, onConflict: 'session_id,student_uid')
            .select()
            .single();
        final syncedRecord = {...Map<String, dynamic>.from(rows), 'synced': true};
        await _offlineSync.savePresensiRecord(syncedRecord);
        await _offlineSync.setLastSyncNow();
        return syncedRecord;
      } catch (_) {}
    }

    await _offlineSync.savePresensiRecord(localRecord);
    await _offlineSync.enqueueOperation(
      type: 'record_attendance',
      title: 'Presensi QR: ${localRecord['student_name']}',
      payload: localRecord,
    );
    return localRecord;
  }

  Future<List<Map<String, dynamic>>> fetchExamAttendance() async {
    if (_initialized && currentUser != null) {
      try {
        final rows = await client
            .from('exam_attendance')
            .select()
            .order('scanned_at', ascending: false)
            .limit(50);
        final list = List<Map<String, dynamic>>.from(
          rows,
        ).map((e) => {...e, 'synced': true}).toList();
        await _offlineSync.cachePresensiRecords(list);
        await _offlineSync.setLastSyncNow();
        return list;
      } catch (_) {}
    }
    return _offlineSync.getPresensiRecords();
  }

  Future<void> deleteExamAttendance({
    String? id,
    String? sessionId,
    String? studentUid,
  }) async {
    if (_initialized && currentUser != null) {
      try {
        if (id != null && id.isNotEmpty) {
          await client.from('exam_attendance').delete().eq('id', id);
        } else if (sessionId != null &&
            sessionId.isNotEmpty &&
            studentUid != null &&
            studentUid.isNotEmpty) {
          await client
              .from('exam_attendance')
              .delete()
              .eq('session_id', sessionId)
              .eq('student_uid', studentUid);
        }
      } catch (_) {}
    }
    await _offlineSync.deletePresensiRecord(
      id: id,
      sessionId: sessionId,
      studentUid: studentUid,
    );
  }

  Future<Map<String, dynamic>> createClass({
    required String name,
    required String major,
    String academicYear = '2026/2027',
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Nama kelas tidak boleh kosong.');
    }
    if (!_initialized || currentUser == null) {
      throw StateError('Masuk sebagai guru untuk membuat kelas baru.');
    }
    final profile = await getCurrentProfile();
    final inserted = await client
        .from('classes')
        .insert({
          'name': trimmedName,
          'major': major.trim().toUpperCase(),
          'academic_year': academicYear.trim(),
          if (profile?['id'] != null) 'teacher_id': profile!['id'],
        })
        .select()
        .single();
    return Map<String, dynamic>.from(inserted);
  }

  Future<void> assignStudentToClass({
    required String studentId,
    String? classId,
    required String className,
    String? major,
  }) async {
    if (!_initialized || currentUser == null) {
      throw StateError('Masuk sebagai guru untuk mengatur kelas siswa.');
    }
    await client.from('users').update({
      'class_name': className.trim(),
      if (major != null && major.trim().isNotEmpty)
        'major': major.trim().toUpperCase(),
    }).eq('id', studentId);

    if (classId != null && classId.isNotEmpty) {
      await client.from('class_members').upsert({
        'class_id': classId,
        'student_id': studentId,
      }, onConflict: 'class_id,student_id');
    }
  }

  Future<Map<String, dynamic>> createMaterial({
    required String title,
    required String category,
    required String content,
    String? link,
  }) async {
    final trimmedTitle = title.trim();
    final trimmedContent = content.trim();
    if (trimmedTitle.isEmpty || trimmedContent.isEmpty) {
      throw ArgumentError('Judul dan ringkasan materi wajib diisi.');
    }
    if (!_initialized || currentUser == null) {
      throw StateError('Masuk sebagai guru untuk menerbitkan materi.');
    }
    final payload = <String, dynamic>{
      'title': trimmedTitle,
      'category': category.trim(),
      'content': trimmedContent,
      if (link != null && link.trim().isNotEmpty) 'link': link.trim(),
    };
    final inserted = await client
        .from('materials')
        .insert(payload)
        .select()
        .single();
    final current = await _offlineSync.getCachedMaterials();
    await _offlineSync.cacheMaterials([inserted, ...current]);
    return Map<String, dynamic>.from(inserted);
  }

  Future<void> deleteMaterial(String materialId) async {
    if (!_initialized || currentUser == null) {
      throw StateError('Masuk sebagai guru untuk menghapus materi.');
    }
    await client.from('materials').delete().eq('id', materialId);
    final current = await _offlineSync.getCachedMaterials();
    await _offlineSync.cacheMaterials(
      current.where((m) => m['id']?.toString() != materialId).toList(),
    );
  }

  Future<Map<String, dynamic>> addQuestionToPackage({
    required String packageId,
    required String questionText,
    required List<String> options,
    required int correctIndex,
    String? explanation,
  }) async {
    final trimmedQ = questionText.trim();
    final cleanedOpts = options.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (trimmedQ.isEmpty || cleanedOpts.length < 2) {
      throw ArgumentError('Pertanyaan dan minimal 2 pilihan jawaban wajib diisi.');
    }
    if (correctIndex < 0 || correctIndex >= cleanedOpts.length) {
      throw ArgumentError('Indeks kunci jawaban tidak valid.');
    }
    if (!_initialized || currentUser == null) {
      throw StateError('Masuk sebagai guru untuk menambahkan soal.');
    }

    final existing = await client
        .from('questions')
        .select('id')
        .eq('package_id', packageId);
    final nextOrder = (existing as List).length + 1;

    final inserted = await client
        .from('questions')
        .insert({
          'package_id': packageId,
          'question_text': trimmedQ,
          'options': cleanedOpts,
          'correct_index': correctIndex,
          'explanation': (explanation ?? '').trim(),
          'order_index': nextOrder,
        })
        .select()
        .single();

    await client
        .from('exam_packages')
        .update({'question_count': nextOrder})
        .eq('id', packageId);

    final cachedQ = await _offlineSync.getCachedPackageQuestions(packageId);
    await _offlineSync.cachePackageQuestions(packageId, [...cachedQ, inserted]);
    return Map<String, dynamic>.from(inserted);
  }

  Future<void> deleteQuestion({
    required String questionId,
    required String packageId,
  }) async {
    if (!_initialized || currentUser == null) {
      throw StateError('Masuk sebagai guru untuk menghapus soal.');
    }
    await client.from('questions').delete().eq('id', questionId);
    final remaining = await client
        .from('questions')
        .select()
        .eq('package_id', packageId)
        .order('order_index', ascending: true);
    final list = List<Map<String, dynamic>>.from(remaining);
    await client
        .from('exam_packages')
        .update({'question_count': list.length})
        .eq('id', packageId);
    await _offlineSync.cachePackageQuestions(packageId, list);
  }

  Future<String> uploadMaterialFile({
    required String fileName,
    required Uint8List bytes,
    String contentType = 'application/pdf',
  }) async {
    if (!_initialized || currentUser == null) {
      throw StateError('Masuk sebagai guru untuk mengunggah berkas materi.');
    }
    final sanitized = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final objectPath =
        '${DateTime.now().millisecondsSinceEpoch}_$sanitized';
    await client.storage.from('materials').uploadBinary(
          objectPath,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );
    return objectPath;
  }

  Future<void> deleteExamPackage(String packageId) async {
    if (!_initialized || currentUser == null) {
      throw StateError('Masuk sebagai guru untuk menghapus paket soal.');
    }
    await client.from('exam_packages').delete().eq('id', packageId);
    final current = await _offlineSync.getCachedExamPackages();
    await _offlineSync.cacheExamPackages(
      current.where((p) => p['id']?.toString() != packageId).toList(),
    );
  }

  Future<List<Map<String, dynamic>>> fetchStudentTasksForGuru(
    String studentId,
  ) async {
    if (!_initialized || currentUser == null) return const [];
    try {
      final rows = await client
          .from('tasks')
          .select()
          .eq('user_id', studentId)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(rows);
    } catch (_) {
      return const [];
    }
  }

  String get connectionStatusText {
    return _initialized
        ? 'Firebase Auth + Supabase • ${AppVersion.name}'
        : 'Mode Offline / Supabase belum terhubung';
  }
}

class SyncExecutionResult {
  final int syncedCount;
  final int remainingCount;
  final String message;

  const SyncExecutionResult({
    required this.syncedCount,
    required this.remainingCount,
    required this.message,
  });
}
