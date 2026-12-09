import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ukkmate/core/config/env_config.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/theme_service.dart';
import 'package:ukkmate/features/splash/splash_screen.dart';
import 'package:ukkmate/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await EnvConfig.load();
  if (EnvConfig.firebaseProjectId.isNotEmpty) {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  }
  await BackendConfig().initialize();
  await ThemeService().load();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final baseLightText = GoogleFonts.interTextTheme(
      ThemeData.light().textTheme,
    );
    final baseDarkText = GoogleFonts.interTextTheme(
      ThemeData.dark().textTheme,
    );

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: 'UKKMate',
          debugShowCheckedModeBanner: false,
          themeMode: themeMode,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primaryBlue),
            scaffoldBackgroundColor: AppColors.backgroundLight,
            useMaterial3: true,
            textTheme: baseLightText,
          ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.primaryBlue,
              brightness: Brightness.dark,
            ),
            scaffoldBackgroundColor: AppColors.backgroundDark,
            useMaterial3: true,
            textTheme: baseDarkText,
          ),
          builder: (context, child) {
            if (kIsWeb) {
              return Container(
                color: const Color(0xFF0F1523),
                alignment: Alignment.center,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: ClipRect(child: child),
                ),
              );
            }
            return child!;
          },
          home: const SplashScreen(),
        );
      },
    );
  }
}
