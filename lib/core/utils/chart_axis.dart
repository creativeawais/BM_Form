import 'dart:math' as math;

import 'app_number_format.dart';

/// Rounds a raw step up to a "nice" number (1/2/2.5/5/10 x 10^n) so bar/line
/// chart gridlines read as 500/1K/1.5K/2K instead of awkward values like
/// 25.3/50.6.
double niceStep(double rough) {
  if (rough <= 0) return 1;
  final exponent = (math.log(rough) / math.ln10).floor();
  final base = math.pow(10, exponent).toDouble();
  final fraction = rough / base;
  final double niceFraction;
  if (fraction <= 1) {
    niceFraction = 1;
  } else if (fraction <= 2) {
    niceFraction = 2;
  } else if (fraction <= 2.5) {
    niceFraction = 2.5;
  } else if (fraction <= 5) {
    niceFraction = 5;
  } else {
    niceFraction = 10;
  }
  return niceFraction * base;
}

/// Compact axis label: 500 -> "500", 1000 -> "1K", 1500 -> "1.5K".
String axisLabel(double value) {
  final v = value.abs();
  if (v < 1000) return AppNumberFormat.quantity(value);
  final k = value / 1000;
  final trimmed = k == k.roundToDouble() ? k.toStringAsFixed(0) : k.toStringAsFixed(1);
  return '${trimmed}K';
}
