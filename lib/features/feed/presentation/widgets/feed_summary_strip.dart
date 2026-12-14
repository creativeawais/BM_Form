import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_number_format.dart';

// Updates live as the user types -- label + value only, no comparison text.
class FeedSummaryStrip extends StatelessWidget {
  const FeedSummaryStrip({
    required this.totalCostToday,
    required this.enteredCount,
    required this.remainingCount,
    super.key,
  });

  final double totalCostToday;
  final int enteredCount;
  final int remainingCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      child: Row(
        children: [
          Expanded(
            child: _Stat(
              label: AppStrings.totalFeedCostToday,
              value: AppNumberFormat.precise(totalCostToday),
              color: AppColors.warningOrange,
            ),
          ),
          Expanded(
            child: _Stat(
              label: AppStrings.animalsEntered,
              value: AppNumberFormat.count(enteredCount),
              color: AppColors.primaryGreen,
            ),
          ),
          Expanded(
            child: _Stat(
              label: AppStrings.animalsRemaining,
              value: AppNumberFormat.count(remainingCount),
              color: remainingCount == 0 ? AppColors.primaryGreen : AppColors.warningOrange,
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          textDirection: TextDirection.ltr,
          style: AppTextStyles.h2.copyWith(color: color, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTextStyles.caption,
          textAlign: TextAlign.center,
          maxLines: 2,
        ),
      ],
    );
  }
}
