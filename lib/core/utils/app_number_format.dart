import 'package:intl/intl.dart';

// Digits must always render as plain Western numerals, never Eastern
// Arabic-Indic, regardless of the app's Urdu locale -- so these always force
// the 'en' locale on the formatter itself, independent of Directionality.
class AppNumberFormat {
  AppNumberFormat._();

  static final _money = NumberFormat('#,##0', 'en');
  static final _quantity = NumberFormat('#,##0.#', 'en');
  static final _count = NumberFormat('#,##0', 'en');
  static final _precise = NumberFormat('#,##0.00', 'en');

  /// Plain grouped number, no decimals, no currency symbol. e.g. 4500 -> "4,500".
  static String money(num value) => _money.format(value);

  /// Grouped number with up to one decimal place, trimmed when whole. e.g. 12.5 -> "12.5", 12.0 -> "12".
  static String quantity(num value) => _quantity.format(value);

  /// Plain grouped integer count.
  static String count(num value) => _count.format(value);

  /// Always 2 decimal places. For values that come from rate x quantity
  /// math or Postgres RPC division (feed costs, profitability figures) --
  /// those can carry long decimal tails and must never be shown un-rounded.
  /// e.g. 5600.0000000000000000040000 -> "5,600.00".
  static String precise(num value) => _precise.format(value);
}
