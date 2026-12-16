import 'package:flutter/material.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/core/widgets/custom_card.dart';
import 'package:ukkmate/features/navigation/main_navigation.dart';

class ExamReviewItem {
  final String question;
  final List<String> options;
  final int correctIndex;
  final int? selectedIndex;
  final String explanation;

  const ExamReviewItem({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.selectedIndex,
    required this.explanation,
  });
}

class ExamResultScreen extends StatelessWidget {
  final int score;
  final int correctAnswers;
  final int incorrectAnswers;
  final int totalQuestions;
  final bool isSynced;
  final List<ExamReviewItem> reviewItems;

  const ExamResultScreen({
    super.key,
    this.score = 85,
    this.correctAnswers = 34,
    this.incorrectAnswers = 6,
    this.totalQuestions = 40,
    this.isSynced = true,
    this.reviewItems = const [],
  });

  @override
  Widget build(BuildContext context) {
    final safeTotal = totalQuestions <= 0 ? 1 : totalQuestions;
    final unanswered = (safeTotal - correctAnswers - incorrectAnswers).clamp(
      0,
      safeTotal,
    );

    return Scaffold(
      backgroundColor: AppColors.adaptiveBg(context),
      appBar: AppBar(
        backgroundColor: AppColors.adaptiveCard(context),
        elevation: 0,
        title: Text('Hasil Ujian', style: AppTextStyles.headline3),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: AppColors.adaptiveTextPrimary(context),
          ),
          onPressed: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const MainNavigation()),
              (route) => false,
            );
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            _buildScoreSection(),
            const SizedBox(height: 24),
            _buildStatisticsSection(unanswered),
            const SizedBox(height: 24),
            _buildActionButtons(context),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreSection() {
    final passed = score >= 75;
    final clampedPercent = (score / 100).clamp(0.0, 1.0);

    return CustomCard(
      child: Column(
        children: [
          Text(
            passed
                ? 'Selamat! Anda Lulus (Kompeten)'
                : 'Belum Lulus (Perlu Latihan)',
            textAlign: TextAlign.center,
            style: AppTextStyles.headline3.copyWith(
              color: passed
                  ? AppColors.successGreenText
                  : AppColors.warningOrange,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isSynced
                ? 'Hasil telah tersimpan ke Supabase & riwayat ujian.'
                : 'Hasil disimpan lokal & masuk antrean sinkronisasi offline.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyText2.copyWith(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 28),
          CircularPercentIndicator(
            radius: 80.0,
            lineWidth: 16.0,
            animation: true,
            percent: clampedPercent,
            center: Text(
              '$score',
              style: AppTextStyles.headline1.copyWith(
                color: passed ? AppColors.primaryBlue : AppColors.warningOrange,
                fontSize: 48,
              ),
            ),
            footer: Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: Text(
                'Nilai Akhir (KKM 75)',
                style: AppTextStyles.bodyText1.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            circularStrokeCap: CircularStrokeCap.round,
            progressColor: passed
                ? AppColors.primaryBlue
                : AppColors.warningOrange,
            backgroundColor: AppColors.borderLight,
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsSection(int unanswered) {
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Rincian Pengerjaan', style: AppTextStyles.headline3),
          const SizedBox(height: 16),
          _buildStatRow(
            'Jawaban Benar',
            correctAnswers.toString(),
            AppColors.successGreenText,
            Icons.check_circle_outline,
          ),
          const Divider(height: 24),
          _buildStatRow(
            'Jawaban Salah',
            incorrectAnswers.toString(),
            AppColors.errorRed,
            Icons.cancel_outlined,
          ),
          const Divider(height: 24),
          _buildStatRow(
            'Tidak Dijawab',
            unanswered.toString(),
            AppColors.textSecondary,
            Icons.remove_circle_outline,
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, Color color, IconData icon) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(label, style: AppTextStyles.bodyText1),
          ],
        ),
        Text(
          value,
          style: AppTextStyles.bodyText1.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const MainNavigation()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text('Kembali ke Beranda', style: AppTextStyles.buttonText),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () => _showReviewModal(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryBlue,
              side: const BorderSide(color: AppColors.primaryBlue),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Lihat Pembahasan',
              style: AppTextStyles.buttonText.copyWith(
                color: AppColors.primaryBlue,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showReviewModal(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.4,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, controller) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Pembahasan Soal', style: AppTextStyles.headline3),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: reviewItems.isEmpty
                        ? const Center(
                            child: Text(
                              'Detail pembahasan hanya tersedia untuk sesi ujian yang baru diselesaikan.',
                              textAlign: TextAlign.center,
                            ),
                          )
                        : ListView.separated(
                            controller: controller,
                            itemCount: reviewItems.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, index) {
                              final item = reviewItems[index];
                              final isCorrect =
                                  item.selectedIndex == item.correctIndex;
                              final userLabel = item.selectedIndex == null
                                  ? 'Tidak dijawab'
                                  : item.options[item.selectedIndex!];
                              return Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isCorrect
                                        ? AppColors.primaryGreen
                                        : AppColors.errorRed,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Soal ${index + 1}: ${item.question}',
                                      style: AppTextStyles.subtitle2,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Jawaban Anda: $userLabel',
                                      style: AppTextStyles.caption.copyWith(
                                        color: isCorrect
                                            ? AppColors.successGreenText
                                            : AppColors.errorRed,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      'Kunci Jawaban: ${item.options[item.correctIndex]}',
                                      style: AppTextStyles.caption.copyWith(
                                        color: AppColors.primaryBlue,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      item.explanation,
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
