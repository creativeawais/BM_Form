import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/milk_providers.dart';

class MilkDateSelector extends ConsumerWidget {
  const MilkDateSelector({super.key});

  Future<void> _pickDate(BuildContext context, WidgetRef ref, DateTime current) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      locale: const Locale('ur'),
    );
    if (picked != null) {
      ref.read(milkSelectedDateProvider.notifier).state = DateTime(picked.year, picked.month, picked.day);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = ref.watch(milkSelectedDateProvider);
    final today = DateTime.now();
    final isToday = date.year == today.year && date.month == today.month && date.day == today.day;

    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Row(
        children: [
          // Previous day -- points right, which reads as "back" under RTL.
          IconButton(
            icon: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
            onPressed: () {
              ref.read(milkSelectedDateProvider.notifier).state =
                  date.subtract(const Duration(days: 1));
            },
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _pickDate(context, ref, date),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      DateFormat('EEEE', 'ur').format(date),
                      style: AppTextStyles.title,
                      textAlign: TextAlign.center,
                    ),
                    Text(
                      DateFormat('d MMMM yyyy', 'ur').format(date),
                      style: AppTextStyles.caption,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Next day -- points left, which reads as "forward" under RTL.
          // Disabled once you're already on today (no future entries).
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded, color: AppColors.textSecondary),
            onPressed: isToday
                ? null
                : () {
                    ref.read(milkSelectedDateProvider.notifier).state =
                        date.add(const Duration(days: 1));
                  },
          ),
        ],
      ),
    );
  }
}
