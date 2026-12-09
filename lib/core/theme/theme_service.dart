import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengelola preferensi tema aplikasi (Sistem, Terang, atau Gelap).
class ThemeService {
  static final ThemeService _instance = ThemeService._internal();
  factory ThemeService() => _instance;
  ThemeService._internal();

  static const String _prefKey = 'app_theme_mode';

  final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier(
    ThemeMode.system,
  );

  ThemeMode get currentMode => themeModeNotifier.value;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKey);
    themeModeNotifier.value = switch (saved) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeModeNotifier.value = mode;
    final prefs = await SharedPreferences.getInstance();
    final raw = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_prefKey, raw);
  }

  String labelFor(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'Terang',
      ThemeMode.dark => 'Gelap',
      ThemeMode.system => 'Ikuti Sistem',
    };
  }

  Future<void> showThemePickerDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Pilih Tema Aplikasi'),
        children: [
          for (final mode in ThemeMode.values)
            ListTile(
              leading: Icon(
                mode == ThemeMode.light
                    ? Icons.light_mode_outlined
                    : mode == ThemeMode.dark
                    ? Icons.dark_mode_outlined
                    : Icons.brightness_auto_outlined,
              ),
              title: Text(labelFor(mode)),
              trailing: currentMode == mode
                  ? const Icon(Icons.check, color: Colors.blue)
                  : null,
              onTap: () async {
                await setThemeMode(mode);
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
        ],
      ),
    );
  }
}
