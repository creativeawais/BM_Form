import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_number_format.dart';
import '../../domain/milk_animal_stats.dart';
import '../../domain/milk_entry.dart';

class MilkStatsHeader extends StatelessWidget {
  const MilkStatsHeader({required this.stats, super.key});

  final MilkAnimalStats stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: AppStrings.totalMilkProduced,
            value: AppNumberFormat.quantity(stats.total),
            color: AppColors.milkBlue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            label: AppStrings.averageMilk,
            value: AppNumberFormat.quantity(stats.average),
            color: AppColors.primaryGreen,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              value,
              textDirection: TextDirection.ltr,
              style: AppTextStyles.h2.copyWith(color: color, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(label, style: AppTextStyles.caption, textAlign: TextAlign.right),
          ],
        ),
      ),
    );
  }
}

class MilkHistoryRow extends StatelessWidget {
  const MilkHistoryRow({required this.entry, super.key});

  final MilkEntry entry;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, // = right edge under RTL
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    DateFormat('d MMMM yyyy', 'ur').format(entry.entryDate),
                    style: AppTextStyles.body,
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${AppStrings.morning} ${AppNumberFormat.quantity(entry.morningQty)}'
                    '   ${AppStrings.evening} ${AppNumberFormat.quantity(entry.eveningQty)}'
                    '${entry.afternoonQty > 0 ? '   ${AppStrings.afternoon} ${AppNumberFormat.quantity(entry.afternoonQty)}' : ''}',
                    style: AppTextStyles.caption,
                    textAlign: TextAlign.right,
                  ),
                ],
              ),
            ),
            Text(
              AppNumberFormat.quantity(entry.totalQty),
              textDirection: TextDirection.ltr,
              style: AppTextStyles.title.copyWith(
                color: AppColors.primaryGreen,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
