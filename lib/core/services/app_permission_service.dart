import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Handles runtime permission requests safely across Android, iOS, and Web.
class AppPermissionService {
  static const String _promptedKey = 'ukkmate_permissions_prompted_v1';

  static bool get _supportsRuntimePermissions =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Prompts for essential storage/media and notification permissions once on mobile.
  static Future<void> requestInitialPermissionsIfNeeded() async {
    if (!_supportsRuntimePermissions) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_promptedKey) == true) return;
      await prefs.setBool(_promptedKey, true);

      await <Permission>[
        Permission.notification,
        Permission.photos,
        Permission.storage,
      ].request();
    } catch (_) {
      // Ignore in test bindings or unsupported environments.
    }
  }

  /// Requests all core UKKMate mobile permissions (storage/media, camera, mic, notifications).
  static Future<Map<String, bool>> requestAllAppPermissions() async {
    if (!_supportsRuntimePermissions) {
      return const {
        'Penyimpanan / Media': true,
        'Kamera (QR Presensi)': true,
        'Mikrofon (Pesan Suara)': true,
        'Notifikasi': true,
      };
    }

    final statuses = await <Permission>[
      Permission.photos,
      Permission.storage,
      Permission.camera,
      Permission.microphone,
      Permission.notification,
    ].request();

    final storageOk =
        (statuses[Permission.photos]?.isGranted ?? false) ||
        (statuses[Permission.photos]?.isLimited ?? false) ||
        (statuses[Permission.storage]?.isGranted ?? false);

    return {
      'Penyimpanan / Media': storageOk,
      'Kamera (QR Presensi)': statuses[Permission.camera]?.isGranted ?? false,
      'Mikrofon (Pesan Suara)':
          statuses[Permission.microphone]?.isGranted ?? false,
      'Notifikasi': statuses[Permission.notification]?.isGranted ?? false,
    };
  }
}
