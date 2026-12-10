import 'package:flutter/material.dart';

class AppColors {
  static const Color primaryBlue = Color(0xFF135CE2); // Dari tombol Masuk Akun
  static const Color primaryGreen = Color(0xFF2CB879); // Dari badge Dapodik
  static const Color primaryOrange = Color(0xFFF39C12);
  
  static const Color tealDark = Color(0xFF0F766E); // Header beranda
  static const Color warningYellow = Color(0xFFF59E0B);
  static const Color warningOrange = Color(0xFFF57C00);
  static const Color errorRed = Color(0xFFEF4444);
  static const Color offlineOrange = Color(0xFFF97316);
  
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color backgroundLight = Color(0xFFEFF3FA); // Warna latar selaras dengan logo agar tidak putih polos dan user-friendly
  static const Color backgroundDark = Color(0xFF161A29); // Dari logo dark navy

  static const Color textPrimary = Color(0xFF1A1F36);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textLight = Color(0xFFFFFFFF);

  static const Color borderLight = Color(0xFFE5E7EB);
  
  static const Color successGreenBg = Color(0xFFE8F5E9);
  static const Color successGreenText = Color(0xFF2E7D32);
  
  static const Color infoBlueBg = Color(0xFFE0F2FE);
  static const Color infoBlueText = Color(0xFF0369A1);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color adaptiveBg(BuildContext context) =>
      isDark(context) ? backgroundDark : backgroundLight;

  static Color adaptiveCard(BuildContext context) =>
      isDark(context) ? const Color(0xFF1E2436) : cardWhite;

  static Color adaptiveSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF252D44) : const Color(0xFFF8FAFC);

  static Color adaptiveTextPrimary(BuildContext context) =>
      isDark(context) ? Colors.white : textPrimary;

  static Color adaptiveTextSecondary(BuildContext context) =>
      isDark(context) ? const Color(0xFF9CA3AF) : textSecondary;

  static Color adaptiveBorder(BuildContext context) =>
      isDark(context) ? const Color(0xFF334155) : borderLight;
}
