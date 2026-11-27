import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Centralized loader and accessor for client environment variables stored in `.env`.
class EnvConfig {
  EnvConfig._();

  static bool _loaded = false;

  static Future<void> load({String fileName = '.env'}) async {
    if (_loaded) return;
    try {
      await dotenv.load(fileName: fileName);
      _loaded = true;
    } catch (_) {
      // Allow tests or `--dart-define` builds to run without bundling `.env`.
      _loaded = false;
    }
  }

  static String get(String key, {String fallback = ''}) {
    if (dotenv.isInitialized) {
      final value = dotenv.env[key];
      if (value != null && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return fallback;
  }

  static String get supabaseUrl => get('SUPABASE_URL');
  static String get supabasePublishableKey => get('SUPABASE_PUBLISHABLE_KEY');
  static String get firebaseProjectId => get('FIREBASE_PROJECT_ID');
  static String get firebaseMessagingSenderId =>
      get('FIREBASE_MESSAGING_SENDER_ID');
  static String get firebaseStorageBucket => get('FIREBASE_STORAGE_BUCKET');

  static String get firebaseAndroidApiKey => get('FIREBASE_ANDROID_API_KEY');
  static String get firebaseAndroidAppId => get('FIREBASE_ANDROID_APP_ID');

  static String get firebaseIosApiKey => get('FIREBASE_IOS_API_KEY');
  static String get firebaseIosAppId => get('FIREBASE_IOS_APP_ID');
  static String get firebaseIosAndroidClientId =>
      get('FIREBASE_IOS_ANDROID_CLIENT_ID');
  static String get firebaseIosClientId => get('FIREBASE_IOS_CLIENT_ID');
  static String get firebaseIosBundleId =>
      get('FIREBASE_IOS_BUNDLE_ID', fallback: 'com.example.ukkmate');

  static String get firebaseWebApiKey => get('FIREBASE_WEB_API_KEY');
  static String get firebaseWebAppId => get('FIREBASE_WEB_APP_ID');
  static String get firebaseWebAuthDomain => get('FIREBASE_WEB_AUTH_DOMAIN');
  static String get firebaseWebMeasurementId =>
      get('FIREBASE_WEB_MEASUREMENT_ID');

  static bool get hasSupabaseConfig =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
