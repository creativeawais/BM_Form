enum DateRangePreset {
  today,
  yesterday,
  last7Days,
  last30Days,
  thisWeek,
  lastWeek,
  thisMonth,
  lastMonth,
  thisYear,
  custom,
}

class DashboardDateRange {
  const DashboardDateRange({
    required this.preset,
    required this.start,
    required this.end,
  });

  final DateRangePreset preset;
  final DateTime start;
  final DateTime end;

  bool get isToday => preset == DateRangePreset.today;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  factory DashboardDateRange.forPreset(DateRangePreset preset, {DateTime? now}) {
    final today = _dateOnly(now ?? DateTime.now());

    switch (preset) {
      case DateRangePreset.today:
        return DashboardDateRange(preset: preset, start: today, end: today);
      case DateRangePreset.yesterday:
        final yesterday = today.subtract(const Duration(days: 1));
        return DashboardDateRange(preset: preset, start: yesterday, end: yesterday);
      case DateRangePreset.last7Days:
        return DashboardDateRange(
          preset: preset,
          start: today.subtract(const Duration(days: 6)),
          end: today,
        );
      case DateRangePreset.last30Days:
        return DashboardDateRange(
          preset: preset,
          start: today.subtract(const Duration(days: 29)),
          end: today,
        );
      case DateRangePreset.thisWeek:
        final start = today.subtract(Duration(days: today.weekday - 1));
        return DashboardDateRange(preset: preset, start: start, end: today);
      case DateRangePreset.lastWeek:
        final thisWeekStart = today.subtract(Duration(days: today.weekday - 1));
        final start = thisWeekStart.subtract(const Duration(days: 7));
        final end = thisWeekStart.subtract(const Duration(days: 1));
        return DashboardDateRange(preset: preset, start: start, end: end);
      case DateRangePreset.thisMonth:
        final start = DateTime(today.year, today.month, 1);
        return DashboardDateRange(preset: preset, start: start, end: today);
      case DateRangePreset.lastMonth:
        final start = DateTime(today.year, today.month - 1, 1);
        final end = DateTime(today.year, today.month, 0);
        return DashboardDateRange(preset: preset, start: start, end: end);
      case DateRangePreset.thisYear:
        final start = DateTime(today.year, 1, 1);
        return DashboardDateRange(preset: preset, start: start, end: today);
      case DateRangePreset.custom:
        return DashboardDateRange(preset: preset, start: today, end: today);
    }
  }

  factory DashboardDateRange.custom(DateTime start, DateTime end) {
    return DashboardDateRange(
      preset: DateRangePreset.custom,
      start: _dateOnly(start),
      end: _dateOnly(end),
    );
  }
}
