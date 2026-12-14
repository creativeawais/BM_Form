import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_number_format.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/skeleton_box.dart';
import '../domain/feed_rate.dart';
import 'feed_item_display.dart';
import 'providers/feed_providers.dart';
import 'widgets/edit_feed_rate_sheet.dart';

class FeedRatesScreen extends ConsumerWidget {
  const FeedRatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ratesAsync = ref.watch(feedActiveRatesProvider);

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: Text(AppStrings.feedRatesTitle)),
      body: ratesAsync.when(
        data: (rates) {
          if (rates.isEmpty) {
            return EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.grass_outlined);
          }
          final sorted = FeedItemDisplay.sorted<FeedRate>(rates, (r) => r.itemKey);
          return RefreshIndicator(
            color: AppColors.primaryGreen,
            onRefresh: () async => ref.invalidate(feedActiveRatesProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: sorted.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) => _FeedRateCard(rate: sorted[index]),
            ),
          );
        },
        loading: () => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: 5,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) => const SkeletonBox(height: 84, borderRadius: 16),
        ),
        error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(feedActiveRatesProvider)),
      ),
    );
  }
}

class _FeedRateCard extends StatelessWidget {
  const _FeedRateCard({required this.rate});

  final FeedRate rate;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => showEditFeedRateSheet(context, rate),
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
                      rate.itemNameUrdu,
                      style: AppTextStyles.title,
                      textAlign: TextAlign.right,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      rate.isPooled
                          ? AppStrings.pooledRateSubtitle
                          : '${AppStrings.fieldDefaultQty}: ${AppNumberFormat.quantity(rate.defaultQty)} '
                              '${FeedItemDisplay.unitLabel(rate.unit)}',
                      style: AppTextStyles.caption,
                      textAlign: TextAlign.right,
                    ),
                    Text(
                      '${AppStrings.effectiveFrom}: '
                      '${DateFormat('d MMMM yyyy', 'ur').format(rate.effectiveFrom)}',
                      style: AppTextStyles.caption,
                      textAlign: TextAlign.right,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    AppNumberFormat.precise(rate.ratePerUnit),
                    textDirection: TextDirection.ltr,
                    style: AppTextStyles.title.copyWith(
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Icon(Icons.edit_outlined, color: AppColors.textSecondary, size: 18),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
