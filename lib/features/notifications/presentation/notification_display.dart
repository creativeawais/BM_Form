import '../../../core/constants/app_strings.dart';

class NotificationDisplay {
  NotificationDisplay._();

  /// e.g. "2 دن پہلے" -- digits stay English, matching AppNumberFormat's rule.
  static String relativeTime(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 1) return AppStrings.justNow;
    if (diff.inMinutes < 60) return '${diff.inMinutes} ${AppStrings.minutesAgoSuffix}';
    if (diff.inHours < 24) return '${diff.inHours} ${AppStrings.hoursAgoSuffix}';
    if (diff.inDays < 7) return '${diff.inDays} ${AppStrings.daysAgoSuffix}';
    return '${diff.inDays ~/ 7} ${AppStrings.weeksAgoSuffix}';
  }
}
