import 'package:flutter/material.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/core/widgets/custom_card.dart';

class StatsCard extends StatelessWidget {
  final int averageScore;
  final int totalQuestionsAnswered;
  final int completedSessions;
  final VoidCallback? onMoreTap;

  const StatsCard({
    super.key,
    this.averageScore = 0,
    this.totalQuestionsAnswered = 0,
    this.completedSessions = 0,
    this.onMoreTap,
  });

  @override
  Widget build(BuildContext context) {
    final clampedPercent = (averageScore / 100).clamp(0.0, 1.0);

    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Statistik Belajar Anda', style: AppTextStyles.headline3),
              IconButton(
                icon: Icon(
                  Icons.more_horiz,
                  color: AppColors.adaptiveTextSecondary(context),
                ),
                onPressed: onMoreTap,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                tooltip: 'Opsi Statistik',
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              CircularPercentIndicator(
                radius: 50.0,
                lineWidth: 10.0,
                animation: true,
                percent: clampedPercent,
                center: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$averageScore%',
                      style: AppTextStyles.headline3.copyWith(
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ],
                ),
                circularStrokeCap: CircularStrokeCap.round,
                progressColor: AppColors.primaryBlue,
                backgroundColor: AppColors.adaptiveBorder(context),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStatItem(
                      icon: Icons.assignment_turned_in,
                      color: AppColors.primaryGreen,
                      title: 'Total Soal',
                      value: '$totalQuestionsAnswered',
                    ),
                    const SizedBox(height: 16),
                    _buildStatItem(
                      icon: Icons.check_circle_outline,
                      color: AppColors.warningOrange,
                      title: 'Sesi Selesai',
                      value: '$completedSessions Sesi',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required Color color,
    required String title,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            Text(value, style: AppTextStyles.headline3.copyWith(fontSize: 16)),
          ],
        ),
      ],
    );
  }
}
