import 'package:flutter/material.dart';
import 'package:ukkmate/core/theme/app_colors.dart';

/// Fallback non-web embedded preview card; opens in-app browser when tapped.
Widget buildEmbeddedMediaView({
  required BuildContext context,
  required String url,
  required String viewId,
  required bool isYouTube,
  required VoidCallback onOpenInApp,
}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.adaptiveSurface(context),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.adaptiveBorder(context)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: (isYouTube ? AppColors.errorRed : AppColors.primaryBlue)
                .withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isYouTube ? Icons.play_circle_fill : Icons.picture_as_pdf_outlined,
            color: isYouTube ? AppColors.errorRed : AppColors.primaryBlue,
            size: 34,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          isYouTube
              ? 'Video Pembelajaran YouTube'
              : 'Dokumen / Tautan Pembelajaran',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: AppColors.adaptiveTextPrimary(context),
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          'Ketuk tombol di bawah untuk membuka media langsung di dalam browser aplikasi.',
          style: TextStyle(
            fontSize: 12,
            color: AppColors.adaptiveTextSecondary(context),
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          onPressed: onOpenInApp,
          style: ElevatedButton.styleFrom(
            backgroundColor: isYouTube
                ? AppColors.errorRed
                : AppColors.primaryBlue,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          icon: Icon(
            isYouTube ? Icons.play_arrow_rounded : Icons.open_in_browser,
            size: 18,
          ),
          label: Text(
            isYouTube ? 'Putar Video di Aplikasi' : 'Buka Media di Aplikasi',
          ),
        ),
      ],
    ),
  );
}
