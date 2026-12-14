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
import '../../dashboard/domain/date_range.dart';
import '../../dashboard/presentation/widgets/date_filter_bar.dart';
import '../../sales/domain/milk_sale.dart';
import '../../sales/presentation/providers/sales_providers.dart';
import '../domain/customer_payment.dart';
import 'providers/customer_providers.dart';

class CustomerStatementScreen extends ConsumerStatefulWidget {
  const CustomerStatementScreen({required this.customerId, super.key});

  final String customerId;

  @override
  ConsumerState<CustomerStatementScreen> createState() => _CustomerStatementScreenState();
}

class _CustomerStatementScreenState extends ConsumerState<CustomerStatementScreen> {
  DashboardDateRange _range = DashboardDateRange.forPreset(DateRangePreset.thisMonth);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: Text(AppStrings.statementTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: DateFilterBar(
              selected: _range,
              onPresetSelected: (preset) => setState(() => _range = DashboardDateRange.forPreset(preset)),
              onCustomRangeSelected: (range) => setState(() => _range = range),
            ),
          ),
          Expanded(child: _Ledger(customerId: widget.customerId, range: _range)),
        ],
      ),
    );
  }
}

class _LedgerEntry {
  const _LedgerEntry({required this.date, required this.label, required this.amount, required this.isSale});
  final DateTime date;
  final String label;
  final double amount; // positive = increases balance (sale), negative = decreases (payment)
  final bool isSale;
}

class _Ledger extends ConsumerWidget {
  const _Ledger({required this.customerId, required this.range});

  final String customerId;
  final DashboardDateRange range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customerAsync = ref.watch(customerByIdProvider(customerId));

    return customerAsync.when(
      data: (customer) => FutureBuilder<(List<MilkSale>, List<CustomerPayment>, List<MilkSale>, List<CustomerPayment>)>(
        future: () async {
          final salesInRange = await ref
              .read(salesRepositoryProvider)
              .fetchForCustomer(customerId: customerId, dateFrom: range.start, dateTo: range.end);
          final paymentsInRange = await ref
              .read(customerRepositoryProvider)
              .fetchPayments(customerId, dateFrom: range.start, dateTo: range.end);
          // Everything strictly before the range start, to compute the
          // opening balance the ledger should start from.
          final salesBefore = await ref.read(salesRepositoryProvider).fetchForCustomer(
                customerId: customerId,
                dateTo: range.start.subtract(const Duration(days: 1)),
              );
          final paymentsBefore = await ref.read(customerRepositoryProvider).fetchPayments(
                customerId,
                dateTo: range.start.subtract(const Duration(days: 1)),
              );
          return (salesInRange, paymentsInRange, salesBefore, paymentsBefore);
        }(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: 6,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) => const SkeletonBox(height: 56, borderRadius: 12),
            );
          }
          if (snapshot.hasError) {
            return ErrorStateView(onRetry: () {});
          }

          final (salesInRange, paymentsInRange, salesBefore, paymentsBefore) = snapshot.data!;

          final openingBalance = customer.openingBalance +
              salesBefore.fold(0.0, (sum, s) => sum + s.totalAmount) -
              paymentsBefore.fold(0.0, (sum, p) => sum + p.amount);

          final entries = <_LedgerEntry>[
            for (final s in salesInRange)
              _LedgerEntry(date: s.saleDate, label: AppStrings.sales, amount: s.totalAmount, isSale: true),
            for (final p in paymentsInRange)
              _LedgerEntry(date: p.paymentDate, label: AppStrings.paymentsTab, amount: -p.amount, isSale: false),
          ]..sort((a, b) => a.date.compareTo(b.date));

          if (entries.isEmpty) {
            return EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.receipt_long_outlined);
          }

          var running = openingBalance;
          final rows = <(_LedgerEntry, double)>[];
          for (final e in entries) {
            running += e.amount;
            rows.add((e, running));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: AppColors.lightGreenBg,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Text(
                        AppNumberFormat.precise(openingBalance),
                        textDirection: TextDirection.ltr,
                        style: AppTextStyles.title.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      Text(AppStrings.runningBalance, style: AppTextStyles.caption),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              for (final (entry, balance) in rows)
                Card(
                  margin: const EdgeInsets.only(bottom: 6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start, // = right edge under RTL
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(entry.label, style: AppTextStyles.body, textAlign: TextAlign.right),
                              Text(
                                DateFormat('d MMMM yyyy', 'ur').format(entry.date),
                                style: AppTextStyles.caption,
                                textAlign: TextAlign.right,
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${entry.isSale ? '+' : '-'}${AppNumberFormat.precise(entry.amount.abs())}',
                              textDirection: TextDirection.ltr,
                              style: AppTextStyles.body.copyWith(
                                fontWeight: FontWeight.w700,
                                color: entry.isSale ? AppColors.expenseRed : AppColors.primaryGreen,
                              ),
                            ),
                            Text(
                              AppNumberFormat.precise(balance),
                              textDirection: TextDirection.ltr,
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
      error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(customerByIdProvider(customerId))),
    );
  }
}
