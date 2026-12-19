import 'package:flutter/material.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/core/widgets/custom_card.dart';

class CompetencyMetric {
  final String title;
  final double percent;
  final Color color;

  const CompetencyMetric({
    required this.title,
    required this.percent,
    required this.color,
  });
}

class CompetencyCard extends StatelessWidget {
  final List<CompetencyMetric> metrics;
  final VoidCallback? onViewAll;

  const CompetencyCard({
    super.key,
    this.metrics = const [],
    this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    final displayMetrics = metrics.isNotEmpty
        ? metrics
        : const [
            CompetencyMetric(
              title: 'Pemrograman Web',
              percent: 0.0,
              color: AppColors.primaryBlue,
            ),
            CompetencyMetric(
              title: 'Basis Data & SQL',
              percent: 0.0,
              color: AppColors.primaryGreen,
            ),
            CompetencyMetric(
              title: 'Jaringan Komputer',
              percent: 0.0,
              color: AppColors.warningOrange,
            ),
          ];

    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Status Kompetensi Anda', style: AppTextStyles.headline3),
              GestureDetector(
                onTap: onViewAll,
                child: Text(
                  'Lihat Semua',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primaryBlue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          for (int i = 0; i < displayMetrics.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            _buildCompetencyItem(
              context: context,
              title: displayMetrics[i].title,
              percent: displayMetrics[i].percent.clamp(0.0, 1.0),
              color: displayMetrics[i].color,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCompetencyItem({
    required BuildContext context,
    required String title,
    required double percent,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: AppTextStyles.bodyText2.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${(percent * 100).round()}%',
              style: AppTextStyles.bodyText2.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LinearPercentIndicator(
          padding: EdgeInsets.zero,
          lineHeight: 8.0,
          animation: true,
          percent: percent,
          barRadius: const Radius.circular(4),
          progressColor: color,
          backgroundColor: AppColors.adaptiveBorder(context),
        ),
      ],
    );
  }
}
