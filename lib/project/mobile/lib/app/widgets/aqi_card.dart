import 'package:flutter/material.dart';
import 'package:pemob/project/mobile/lib/app/core/constants/app_dimensions.dart';
import 'package:pemob/project/mobile/lib/app/core/theme/app_colors.dart';
import 'package:pemob/project/mobile/lib/app/core/theme/app_text_styles.dart';
import 'package:pemob/project/mobile/lib/app/data/models/air_quality.dart';

class AqiCard extends StatelessWidget {
  final AirQuality aqi;
  final bool isCompact;

  const AqiCard({
    super.key,
    required this.aqi,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final index = aqi.index;
    final progress = index == null ? 0.0 : (index / 5).clamp(0.0, 1.0);
    final (categoryColor, categoryBackground) = switch (aqi.index) {
      1 => (AppColors.aqi1, AppColors.aqi1Bg),
      2 => (AppColors.aqi2, AppColors.aqi2Bg),
      3 => (AppColors.aqi3, AppColors.aqi3Bg),
      4 => (AppColors.aqi4, AppColors.aqi4Bg),
      5 => (AppColors.aqi5, AppColors.aqi5Bg),
      _ => (AppColors.textSecondary, AppColors.surfaceMuted),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.air_outlined,
                    size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  'Kualitas Udara',
                  style: AppTextStyles.titleCard.copyWith(fontSize: 14),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: SizedBox(
                height: 6,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: AppColors.border),
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: progress,
                      child: ColoredBox(color: categoryColor),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('1', style: AppTextStyles.caption),
                Text('2', style: AppTextStyles.caption),
                Text('3', style: AppTextStyles.caption),
                Text('4', style: AppTextStyles.caption),
                Text('5', style: AppTextStyles.caption),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  aqi.index?.toString() ?? '—',
                  style:
                      AppTextStyles.displayStat.copyWith(color: categoryColor),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: categoryBackground,
                    borderRadius: AppDimensions.borderRadiusChip,
                  ),
                  child: Text(
                    aqi.category,
                    style: AppTextStyles.chip.copyWith(color: categoryColor),
                  ),
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Parameter kritis',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      aqi.criticalParameter,
                      style: AppTextStyles.bodyStrong.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
