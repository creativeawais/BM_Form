import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static final NumberFormat number = NumberFormat('#,##0.##', 'en_US');
  static final DateFormat displayDate = DateFormat('dd/MM/yyyy', 'en_US');
  static final DateFormat storageDate = DateFormat('yyyy-MM-dd', 'en_US');
  static final DateFormat timestamp = DateFormat('dd/MM/yyyy hh:mm a', 'en_US');

  static String formatNumber(double value) => number.format(value);
  static String formatDate(DateTime date) => displayDate.format(date);
  static String formatStorageDate(DateTime date) => storageDate.format(date);
  static String formatTimestamp(DateTime date) => timestamp.format(date);
}
