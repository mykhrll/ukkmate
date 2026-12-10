import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:ukkmate/core/services/session_cookie_stub.dart'
    if (dart.library.js_interop) 'package:ukkmate/core/services/session_cookie_web.dart'
    as platform_cookie;

/// Menyimpan metadata sesi akun lintas platform:
/// - Di Web: menggunakan browser HTTP Cookie (`document.cookie`) + SharedPreferences.
/// - Di Android & iOS: menggunakan penyimpanan persisten SharedPreferences.
class SessionCookieService {
  static final SessionCookieService _instance =
      SessionCookieService._internal();
  factory SessionCookieService() => _instance;
  SessionCookieService._internal();

  static const String _cookieName = 'ukkmate_account_session';
  static const String _identifierCookieName = 'ukkmate_last_identifier';
  static const int _maxAgeSeconds = 60 * 60 * 24 * 7; // 7 hari
  static const int _identifierMaxAgeSeconds = 60 * 60 * 24 * 30; // 30 hari

  Future<void> saveAccountSession({
    required String uid,
    required String role,
    String? nama,
    String? major,
  }) async {
    final payload = jsonEncode({
      'uid': uid,
      'role': role,
      if (nama != null && nama.isNotEmpty) 'nama': nama,
      if (major != null && major.isNotEmpty) 'major': major,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
    platform_cookie.writeCookie(_cookieName, payload, _maxAgeSeconds);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cookieName, payload);
  }

  Future<Map<String, dynamic>?> getAccountSession() async {
    final fromCookie = platform_cookie.readCookie(_cookieName);
    final raw =
        fromCookie ??
        (await SharedPreferences.getInstance()).getString(_cookieName);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<void> clearAccountSession() async {
    platform_cookie.deleteCookie(_cookieName);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cookieName);
  }

  Future<void> saveLastLoginIdentifier(String identifier) async {
    final trimmed = identifier.trim();
    if (trimmed.isEmpty) return;
    platform_cookie.writeCookie(
      _identifierCookieName,
      trimmed,
      _identifierMaxAgeSeconds,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_identifierCookieName, trimmed);
  }

  Future<String?> getLastLoginIdentifier() async {
    final fromCookie = platform_cookie.readCookie(_identifierCookieName);
    final value =
        fromCookie ??
        (await SharedPreferences.getInstance()).getString(_identifierCookieName);
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }

  Future<void> clearLastLoginIdentifier() async {
    platform_cookie.deleteCookie(_identifierCookieName);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_identifierCookieName);
  }
}
