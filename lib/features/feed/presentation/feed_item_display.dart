import '../../../core/constants/app_strings.dart';

// Urdu labels for feed_rates.unit ('gram'/'kg') and the fixed sort order the
// 5 seeded items should always display in, kept out of the domain layer the
// same way AnimalStatusDisplay keeps status/health labels out of Animal.
class FeedItemDisplay {
  FeedItemDisplay._();

  static const _order = ['sodium', 'calcium', 'white_gold', 'silage', 'wanda'];

  static String unitLabel(String unit) {
    switch (unit) {
      case 'gram':
        return AppStrings.unitGram;
      case 'kg':
        return AppStrings.unitKg;
      default:
        return unit;
    }
  }

  static int sortIndex(String itemKey) {
    final i = _order.indexOf(itemKey);
    return i == -1 ? _order.length : i;
  }

  static List<T> sorted<T>(List<T> items, String Function(T) itemKeyOf) {
    final copy = [...items];
    copy.sort((a, b) => sortIndex(itemKeyOf(a)).compareTo(sortIndex(itemKeyOf(b))));
    return copy;
  }
}
