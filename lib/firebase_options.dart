import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:ukkmate/core/config/env_config.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        return linux;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static FirebaseOptions get android => FirebaseOptions(
        apiKey: EnvConfig.firebaseAndroidApiKey,
        appId: EnvConfig.firebaseAndroidAppId,
        messagingSenderId: EnvConfig.firebaseMessagingSenderId,
        projectId: EnvConfig.firebaseProjectId,
        storageBucket: EnvConfig.firebaseStorageBucket,
      );

  static FirebaseOptions get ios => FirebaseOptions(
        apiKey: EnvConfig.firebaseIosApiKey,
        appId: EnvConfig.firebaseIosAppId,
        messagingSenderId: EnvConfig.firebaseMessagingSenderId,
        projectId: EnvConfig.firebaseProjectId,
        storageBucket: EnvConfig.firebaseStorageBucket,
        androidClientId: EnvConfig.firebaseIosAndroidClientId,
        iosClientId: EnvConfig.firebaseIosClientId,
        iosBundleId: EnvConfig.firebaseIosBundleId,
      );

  static FirebaseOptions get macos => FirebaseOptions(
        apiKey: EnvConfig.get(
          'FIREBASE_MACOS_API_KEY',
          fallback: 'REPLACE_WITH_MACOS_API_KEY',
        ),
        appId: EnvConfig.get(
          'FIREBASE_MACOS_APP_ID',
          fallback: 'REPLACE_WITH_MACOS_APP_ID',
        ),
        messagingSenderId: EnvConfig.get(
          'FIREBASE_MACOS_MESSAGING_SENDER_ID',
          fallback: 'REPLACE_WITH_MACOS_MESSAGING_SENDER_ID',
        ),
        projectId: EnvConfig.firebaseProjectId,
        storageBucket: EnvConfig.firebaseStorageBucket,
        iosBundleId: EnvConfig.firebaseIosBundleId,
      );

  static FirebaseOptions get windows => FirebaseOptions(
        apiKey: EnvConfig.get(
          'FIREBASE_WINDOWS_API_KEY',
          fallback: 'REPLACE_WITH_WINDOWS_API_KEY',
        ),
        appId: EnvConfig.get(
          'FIREBASE_WINDOWS_APP_ID',
          fallback: 'REPLACE_WITH_WINDOWS_APP_ID',
        ),
        messagingSenderId: EnvConfig.get(
          'FIREBASE_WINDOWS_MESSAGING_SENDER_ID',
          fallback: 'REPLACE_WITH_WINDOWS_MESSAGING_SENDER_ID',
        ),
        projectId: EnvConfig.firebaseProjectId,
        authDomain: EnvConfig.firebaseWebAuthDomain,
        storageBucket: EnvConfig.firebaseStorageBucket,
      );

  static FirebaseOptions get linux => FirebaseOptions(
        apiKey: EnvConfig.get(
          'FIREBASE_LINUX_API_KEY',
          fallback: 'REPLACE_WITH_LINUX_API_KEY',
        ),
        appId: EnvConfig.get(
          'FIREBASE_LINUX_APP_ID',
          fallback: 'REPLACE_WITH_LINUX_APP_ID',
        ),
        messagingSenderId: EnvConfig.get(
          'FIREBASE_LINUX_MESSAGING_SENDER_ID',
          fallback: 'REPLACE_WITH_LINUX_MESSAGING_SENDER_ID',
        ),
        projectId: EnvConfig.firebaseProjectId,
        authDomain: EnvConfig.firebaseWebAuthDomain,
        storageBucket: EnvConfig.firebaseStorageBucket,
      );

  static FirebaseOptions get web => FirebaseOptions(
        apiKey: EnvConfig.firebaseWebApiKey,
        appId: EnvConfig.firebaseWebAppId,
        messagingSenderId: EnvConfig.firebaseMessagingSenderId,
        projectId: EnvConfig.firebaseProjectId,
        authDomain: EnvConfig.firebaseWebAuthDomain,
        storageBucket: EnvConfig.firebaseStorageBucket,
        measurementId: EnvConfig.firebaseWebMeasurementId,
      );
}
