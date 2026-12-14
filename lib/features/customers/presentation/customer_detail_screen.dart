import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_number_format.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/skeleton_box.dart';
import '../../sales/domain/milk_sale.dart';
import '../../sales/presentation/sale_display.dart';
import '../../sales/presentation/widgets/add_sale_sheet.dart';
import '../domain/customer.dart';
import '../domain/customer_balance.dart';
import '../domain/customer_payment.dart';
import 'providers/customer_providers.dart';
import 'providers/customer_sales_history_state.dart';
import 'widgets/collect_payment_sheet.dart';

class CustomerDetailScreen extends ConsumerWidget {
  const CustomerDetailScreen({required this.customerId, super.key});

  final String customerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customerAsync = ref.watch(customerByIdProvider(customerId));
    final balanceAsync = ref.watch(customerBalanceProvider(customerId));

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.appBg,
        appBar: AppBar(
          title: Text(customerAsync.valueOrNull?.name ?? AppStrings.customers),
          actions: [
            IconButton(
              icon: const Icon(Icons.receipt_long_outlined),
              tooltip: AppStrings.statementTitle,
              onPressed: () => context.push('/customers/$customerId/statement'),
            ),
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: AppStrings.editAction,
              onPressed: () => context.push('/customers/$customerId/edit'),
            ),
          ],
          bottom: TabBar(
            labelColor: AppColors.primaryGreen,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primaryGreen,
            tabs: [
              Tab(text: AppStrings.sales),
              Tab(text: AppStrings.paymentsTab),
              Tab(text: AppStrings.dailyHistoryTitle),
            ],
          ),
        ),
        body: customerAsync.when(
          data: (customer) => Column(
            children: [
              _HeaderCard(customer: customer, balance: balanceAsync.valueOrNull ?? CustomerBalance.zero),
              Expanded(
                child: TabBarView(
                  children: [
                    _SalesTab(customerId: customerId),
                    _PaymentsTab(
                      customerId: customerId,
                      outstandingBalance: balanceAsync.valueOrNull?.remainingBalance ?? 0,
                    ),
                    _DailyHistoryTab(customerId: customerId),
                  ],
                ),
              ),
            ],
          ),
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
          error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(customerByIdProvider(customerId))),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primaryGreen,
          onPressed: () => showAddSaleSheet(context, lockedCustomerId: customerId),
          icon: const Icon(Icons.add_rounded, color: AppColors.white),
          label: Text(AppStrings.saleEntry, style: AppTextStyles.button),
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.customer, required this.balance});

  final Customer customer;
  final CustomerBalance balance;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (customer.phone != null && customer.phone!.isNotEmpty)
            Text(customer.phone!, style: AppTextStyles.caption, textAlign: TextAlign.right, textDirection: TextDirection.ltr),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _Stat(label: AppStrings.totalPurchases, value: balance.totalPurchased, color: AppColors.milkBlue)),
              Expanded(child: _Stat(label: AppStrings.totalCollected, value: balance.totalPaid, color: AppColors.primaryGreen)),
              Expanded(
                child: _Stat(
                  label: AppStrings.remainingBalance,
                  value: balance.remainingBalance,
                  color: balance.remainingBalance > 0 ? AppColors.expenseRed : AppColors.primaryGreen,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          AppNumberFormat.precise(value),
          textDirection: TextDirection.ltr,
          style: AppTextStyles.title.copyWith(color: color, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(label, style: AppTextStyles.caption, textAlign: TextAlign.center, maxLines: 2),
      ],
    );
  }
}

class _SalesTab extends ConsumerStatefulWidget {
  const _SalesTab({required this.customerId});

  final String customerId;

  @override
  ConsumerState<_SalesTab> createState() => _SalesTabState();
}

class _SalesTabState extends ConsumerState<_SalesTab> {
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
      ref.read(customerSalesHistoryProvider(widget.customerId).notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(customerSalesHistoryProvider(widget.customerId));

    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: () => ref.read(customerSalesHistoryProvider(widget.customerId).notifier).refresh(),
      child: _buildBody(state),
    );
  }

  Widget _buildBody(CustomerSalesHistoryState state) {
    if (state.isLoading && state.items.isEmpty) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 6,
        separatorBuilder: (context, index) => const SizedBox(height: 8),
        itemBuilder: (context, index) => const SkeletonBox(height: 74, borderRadius: 16),
      );
    }
    if (state.error != null && state.items.isEmpty) {
      return ErrorStateView(
        onRetry: () => ref.read(customerSalesHistoryProvider(widget.customerId).notifier).refresh(),
      );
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
        return _SaleRow(sale: sale);
      },
    );
  }
}

class _SaleRow extends StatelessWidget {
  const _SaleRow({required this.sale});

  final MilkSale sale;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: () => showAddSaleSheet(context, existing: sale),
        title: Text(
          '${AppNumberFormat.quantity(sale.quantity)} ${AppStrings.litresPerDay}',
          style: AppTextStyles.body,
          textAlign: TextAlign.right,
        ),
        subtitle: Text(
          '${DateFormat('d MMMM yyyy', 'ur').format(sale.saleDate)} • ${SaleDisplay.shiftLabel(sale.shift)}',
          style: AppTextStyles.caption,
          textAlign: TextAlign.right,
        ),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              AppNumberFormat.precise(sale.totalAmount),
              textDirection: TextDirection.ltr,
              style: AppTextStyles.title.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            _StatusBadgeSmall(status: sale.paymentStatus),
          ],
        ),
      ),
    );
  }
}

class _StatusBadgeSmall extends StatelessWidget {
  const _StatusBadgeSmall({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = SaleDisplay.paymentStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
      child: Text(
        SaleDisplay.paymentStatusLabel(status),
        style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _PaymentsTab extends ConsumerWidget {
  const _PaymentsTab({required this.customerId, required this.outstandingBalance});

  final String customerId;
  final double outstandingBalance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentsAsync = ref.watch(customerPaymentsProvider(customerId));

    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: () async => ref.invalidate(customerPaymentsProvider(customerId)),
      child: paymentsAsync.when(
        data: (payments) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () => showCollectPaymentSheet(context, customerId: customerId, outstandingBalance: outstandingBalance),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
                icon: const Icon(Icons.payments_outlined, color: AppColors.white, size: 20),
                label: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    AppStrings.collectPayment,
                    style: AppTextStyles.button,
                    overflow: TextOverflow.visible,
                    softWrap: false,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (payments.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.payments_outlined),
              )
            else
              for (final payment in payments)
                _PaymentRow(
                  payment: payment,
                  onTap: () => showCollectPaymentSheet(
                    context,
                    customerId: customerId,
                    outstandingBalance: outstandingBalance,
                    existing: payment,
                  ),
                ),
          ],
        ),
        loading: () => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: 5,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) => const SkeletonBox(height: 64, borderRadius: 14),
        ),
        error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(customerPaymentsProvider(customerId))),
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.payment, required this.onTap});

  final CustomerPayment payment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  DateFormat('d MMMM yyyy', 'ur').format(payment.paymentDate),
                  style: AppTextStyles.body,
                  textAlign: TextAlign.right,
                ),
              ),
              Text(
                AppNumberFormat.precise(payment.amount),
                textDirection: TextDirection.ltr,
                style: AppTextStyles.title.copyWith(color: AppColors.primaryGreen, fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_left_rounded, color: AppColors.textSecondary, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// Shift-wise breakdown per date (last 30 days) -- e.g. صبح: 10 لیٹر، دوپہر:
// 5 لیٹر، شام: 8 لیٹر، separate from the raw per-sale list in _SalesTab.
class _DailyHistoryTab extends ConsumerWidget {
  const _DailyHistoryTab({required this.customerId});

  final String customerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(customerDailyMilkHistoryProvider(customerId));

    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: () async => ref.invalidate(customerDailyMilkHistoryProvider(customerId)),
      child: historyAsync.when(
        data: (rows) {
          if (rows.isEmpty) {
            return ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 60),
                  child: EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.calendar_month_outlined),
                ),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: rows.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) => _DailyHistoryCard(row: rows[index]),
          );
        },
        loading: () => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: 5,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) => const SkeletonBox(height: 110, borderRadius: 16),
        ),
        error: (_, _) =>
            ErrorStateView(onRetry: () => ref.invalidate(customerDailyMilkHistoryProvider(customerId))),
      ),
    );
  }
}

class _DailyHistoryCard extends StatelessWidget {
  const _DailyHistoryCard({required this.row});

  final Map<String, dynamic> row;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.parse(row['sale_date'] as String);
    final morning = (row['morning_qty'] as num).toDouble();
    final afternoon = (row['afternoon_qty'] as num).toDouble();
    final evening = (row['evening_qty'] as num).toDouble();
    final totalQty = (row['total_qty'] as num).toDouble();
    final totalAmount = (row['total_amount'] as num).toDouble();
    final received = (row['received_amount'] as num).toDouble();
    final remaining = (row['remaining_amount'] as num).toDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  AppNumberFormat.quantity(totalQty),
                  textDirection: TextDirection.ltr,
                  style: AppTextStyles.title.copyWith(color: AppColors.primaryGreen, fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Text(
                  DateFormat('d MMMM yyyy', 'ur').format(date),
                  style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                  textAlign: TextAlign.right,
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _ShiftStat(label: AppStrings.morning, value: morning),
                _ShiftStat(label: AppStrings.afternoon, value: afternoon),
                _ShiftStat(label: AppStrings.evening, value: evening),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _MoneyStat(label: AppStrings.totalAmountLabel, value: totalAmount, color: AppColors.textMain),
                ),
                Expanded(
                  child: _MoneyStat(label: AppStrings.receivedAmountLabel, value: received, color: AppColors.primaryGreen),
                ),
                Expanded(
                  child: _MoneyStat(
                    label: AppStrings.remainingBalance,
                    value: remaining,
                    color: remaining > 0 ? AppColors.expenseRed : AppColors.primaryGreen,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ShiftStat extends StatelessWidget {
  const _ShiftStat({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          AppNumberFormat.quantity(value),
          textDirection: TextDirection.ltr,
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700, color: AppColors.milkBlue),
        ),
        const SizedBox(height: 2),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }
}

class _MoneyStat extends StatelessWidget {
  const _MoneyStat({required this.label, required this.value, required this.color});

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          AppNumberFormat.precise(value),
          textDirection: TextDirection.ltr,
          style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w800, color: color),
        ),
        const SizedBox(height: 2),
        Text(label, style: AppTextStyles.caption, textAlign: TextAlign.center),
      ],
    );
  }
}
