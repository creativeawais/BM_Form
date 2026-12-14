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
import '../../customers/presentation/providers/customer_providers.dart';
import '../../dashboard/domain/date_range.dart';
import '../../dashboard/presentation/widgets/date_filter_bar.dart';
import '../domain/milk_sale.dart';
import '../domain/milk_sale_filters.dart';
import 'providers/sales_list_state.dart';
import 'providers/sales_providers.dart';
import 'sale_display.dart';
import 'widgets/add_sale_sheet.dart';
import 'widgets/sale_filter_sheet.dart';

class SalesScreen extends ConsumerStatefulWidget {
  const SalesScreen({super.key});

  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final nearBottom = _scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200;
    if (nearBottom) {
      ref.read(salesListProvider.notifier).loadMore();
    }
  }

  Future<void> _confirmDelete(MilkSale sale) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.deleteSaleConfirmTitle),
        content: Text(AppStrings.deleteSaleConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(AppStrings.no)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expenseRed),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(AppStrings.yes),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(salesRepositoryProvider).delete(sale.id);
      ref.read(salesListProvider.notifier).refresh();
      ref.invalidate(salesRangeAmountsProvider);
      ref.invalidate(customerBalanceProvider(sale.customerId));
      ref.invalidate(customersWithBalanceProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.saleDeleted), backgroundColor: AppColors.primaryDarkGreen),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.genericError), backgroundColor: AppColors.expenseRed),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateRange = ref.watch(salesDateRangeProvider);
    final filters = ref.watch(salesFiltersProvider);
    final state = ref.watch(salesListProvider);
    final customerRows = ref.watch(customersWithBalanceProvider).valueOrNull ?? const [];
    final nameById = {for (final row in customerRows) row.$1.id: row.$1.name};

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: Text(AppStrings.milkSales)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: DateFilterBar(
              selected: dateRange,
              onPresetSelected: (preset) =>
                  ref.read(salesDateRangeProvider.notifier).state = DashboardDateRange.forPreset(preset),
              onCustomRangeSelected: (range) => ref.read(salesDateRangeProvider.notifier).state = range,
            ),
          ),
          const _SummaryCard(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () => showSaleFilterSheet(context),
                  icon: const Icon(Icons.filter_list_rounded, size: 18),
                  label: Text(filters.isEmpty ? AppStrings.filterTitle : '${AppStrings.filterTitle} •'),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primaryGreen,
              onRefresh: () => ref.read(salesListProvider.notifier).refresh(),
              child: _buildBody(state, nameById),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryGreen,
        onPressed: () => showAddSaleSheet(context),
        child: const Icon(Icons.add_rounded, color: AppColors.white),
      ),
    );
  }

  Widget _buildBody(SalesListState state, Map<String, String> nameById) {
    if (state.isLoading && state.items.isEmpty) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 6,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) => const SkeletonBox(height: 84, borderRadius: 16),
      );
    }
    if (state.error != null && state.items.isEmpty) {
      return ErrorStateView(onRetry: () => ref.read(salesListProvider.notifier).refresh());
    }
    if (state.items.isEmpty) {
      return ListView(
        controller: _scrollController,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 60),
            child: EmptyStateView(message: AppStrings.noSalesFound, icon: Icons.water_drop_outlined),
          ),
        ],
      );
    }

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: state.items.length + (state.hasMore ? 1 : 0),
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (index >= state.items.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.primaryGreen)),
            ),
          );
        }
        final sale = state.items[index];
        return _SaleRow(
          sale: sale,
          customerName: nameById[sale.customerId] ?? '',
          onTap: () => showAddSaleSheet(context, existing: sale),
          onDelete: () => _confirmDelete(sale),
        );
      },
    );
  }
}

class _SummaryCard extends ConsumerWidget {
  const _SummaryCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final amountsAsync = ref.watch(salesRangeAmountsProvider);
    final filters = ref.watch(salesFiltersProvider);
    final isFiltered = !filters.isEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: amountsAsync.when(
        data: (rows) {
          var qty = 0.0, total = 0.0, received = 0.0;
          for (final r in rows) {
            qty += (r['quantity'] as num).toDouble();
            total += (r['total_amount'] as num).toDouble();
            received += (r['received_amount'] as num).toDouble();
          }
          final avgPrice = qty > 0 ? total / qty : 0.0;

          return Card(
            color: AppColors.lightGreenBg,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (isFiltered) ...[
                        Text(AppStrings.filteredLabel, style: AppTextStyles.caption.copyWith(color: AppColors.warningOrange)),
                        const SizedBox(width: 6),
                      ],
                      Text(AppStrings.totalMilkSoldForRange, style: AppTextStyles.caption),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppNumberFormat.quantity(qty),
                    textDirection: TextDirection.ltr,
                    style: AppTextStyles.h1.copyWith(color: AppColors.milkBlue),
                  ),
                  const SizedBox(height: 10),
                  const Divider(color: AppColors.border),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(child: _Stat(label: AppStrings.totalAmountLabel, value: AppNumberFormat.precise(total))),
                      Expanded(child: _Stat(label: AppStrings.receivedAmountLabel, value: AppNumberFormat.precise(received))),
                      Expanded(child: _Stat(label: AppStrings.remainingBalance, value: AppNumberFormat.precise(total - received))),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(AppNumberFormat.precise(avgPrice), textDirection: TextDirection.ltr, style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(width: 6),
                      Text(AppStrings.avgPricePerLitre, style: AppTextStyles.caption),
                    ],
                  ),
                  if (isFiltered)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => ref.read(salesFiltersProvider.notifier).state = const MilkSaleFilters(),
                        icon: const Icon(Icons.close_rounded, size: 16),
                        label: Text(AppStrings.removeFilters),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
        loading: () => const SkeletonBox(height: 150, borderRadius: 16),
        error: (_, _) => const SizedBox.shrink(),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, textDirection: TextDirection.ltr, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(label, style: AppTextStyles.caption, textAlign: TextAlign.center),
      ],
    );
  }
}

class _SaleRow extends StatelessWidget {
  const _SaleRow({required this.sale, required this.customerName, required this.onTap, required this.onDelete});

  final MilkSale sale;
  final String customerName;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        title: Text(customerName, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600), textAlign: TextAlign.right),
        subtitle: Text(
          '${DateFormat('d MMMM yyyy', 'ur').format(sale.saleDate)} (${SaleDisplay.shiftLabel(sale.shift)}) • '
          '${AppNumberFormat.quantity(sale.quantity)} × ${AppNumberFormat.precise(sale.pricePerLitre)}',
          style: AppTextStyles.caption,
          textAlign: TextAlign.right,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  AppNumberFormat.precise(sale.totalAmount),
                  textDirection: TextDirection.ltr,
                  style: AppTextStyles.title.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: SaleDisplay.paymentStatusColor(sale.paymentStatus).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    SaleDisplay.paymentStatusLabel(sale.paymentStatus),
                    style: AppTextStyles.caption.copyWith(
                      color: SaleDisplay.paymentStatusColor(sale.paymentStatus),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppColors.expenseRed, size: 20),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
