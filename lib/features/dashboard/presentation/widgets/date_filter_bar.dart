import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/date_range.dart';

class DateFilterBar extends StatelessWidget {
  const DateFilterBar({
    required this.selected,
    required this.onPresetSelected,
    required this.onCustomRangeSelected,
    super.key,
  });

  final DashboardDateRange selected;
  final ValueChanged<DateRangePreset> onPresetSelected;
  final ValueChanged<DashboardDateRange> onCustomRangeSelected;

  static const _presetOrder = [
    DateRangePreset.today,
    DateRangePreset.yesterday,
    DateRangePreset.last7Days,
    DateRangePreset.last30Days,
    DateRangePreset.thisWeek,
    DateRangePreset.lastWeek,
    DateRangePreset.thisMonth,
    DateRangePreset.lastMonth,
    DateRangePreset.thisYear,
  ];

  String _labelFor(DateRangePreset preset) {
    switch (preset) {
      case DateRangePreset.today:
        return AppStrings.today;
      case DateRangePreset.yesterday:
        return AppStrings.yesterday;
      case DateRangePreset.last7Days:
        return AppStrings.last7Days;
      case DateRangePreset.last30Days:
        return AppStrings.last30Days;
      case DateRangePreset.thisWeek:
        return AppStrings.thisWeek;
      case DateRangePreset.lastWeek:
        return AppStrings.lastWeek;
      case DateRangePreset.thisMonth:
        return AppStrings.thisMonth;
      case DateRangePreset.lastMonth:
        return AppStrings.lastMonth;
      case DateRangePreset.thisYear:
        return AppStrings.thisYear;
      case DateRangePreset.custom:
        return AppStrings.customRange;
    }
  }

  Future<void> _pickCustomRange(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      initialDateRange: selected.preset == DateRangePreset.custom
          ? DateTimeRange(start: selected.start, end: selected.end)
          : DateTimeRange(start: selected.start, end: selected.end),
    );
    if (picked != null) {
      onCustomRangeSelected(DashboardDateRange.custom(picked.start, picked.end));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final preset in _presetOrder)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _FilterChip(
                label: _labelFor(preset),
                selected: selected.preset == preset,
                onTap: () => onPresetSelected(preset),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: _FilterChip(
              label: AppStrings.customRange,
              selected: selected.preset == DateRangePreset.custom,
              icon: Icons.calendar_month_outlined,
              onTap: () => _pickCustomRange(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryGreen : AppColors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.primaryGreen : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: selected ? AppColors.white : AppColors.textSecondary),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: AppTextStyles.caption.copyWith(
                color: selected ? AppColors.white : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
