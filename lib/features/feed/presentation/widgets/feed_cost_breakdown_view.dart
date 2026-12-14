import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_number_format.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../domain/animal_feed_cost_breakdown.dart';
import '../feed_item_display.dart';

// Total feed cost + a per-item breakdown -- shared by the "جانور کے حساب سے"
// feed records tab and the animal profile's اخراجات tab, so the two never
// drift apart visually.
class FeedCostBreakdownView extends StatelessWidget {
  const FeedCostBreakdownView({required this.breakdown, super.key});

  final List<AnimalFeedCostBreakdown> breakdown;

  @override
  Widget build(BuildContext context) {
    if (breakdown.isEmpty) {
      return EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.grass_outlined);
    }

    final total = breakdown.fold(0.0, (sum, b) => sum + b.totalCost);
    final sorted = FeedItemDisplay.sorted<AnimalFeedCostBreakdown>(breakdown, (b) => b.itemKey);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: AppColors.lightGreenBg,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(AppStrings.totalFeedCost, style: AppTextStyles.caption),
                const SizedBox(height: 6),
                Text(
                  AppNumberFormat.precise(total),
                  textDirection: TextDirection.ltr,
                  style: AppTextStyles.h1.copyWith(color: AppColors.warningOrange),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final item in sorted)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start, // = right edge under RTL
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(item.itemNameUrdu, style: AppTextStyles.body, textAlign: TextAlign.right),
                        Text(
                          '${AppStrings.fieldQuantity}: ${AppNumberFormat.quantity(item.totalQty)}',
                          style: AppTextStyles.caption,
                          textAlign: TextAlign.right,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    AppNumberFormat.precise(item.totalCost),
                    textDirection: TextDirection.ltr,
                    style: AppTextStyles.title.copyWith(
                      color: AppColors.warningOrange,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
