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
import '../../animals/presentation/widgets/status_badge.dart';
import '../domain/supplier.dart';
import '../domain/supplier_balance.dart';
import '../domain/supplier_payment.dart';
import '../domain/supplier_purchase.dart';
import 'providers/supplier_providers.dart';
import 'providers/supplier_purchase_history_state.dart';
import 'supplier_display.dart';
import 'widgets/add_purchase_sheet.dart';
import 'widgets/record_payment_sheet.dart';

class SupplierDetailScreen extends ConsumerWidget {
  const SupplierDetailScreen({required this.supplierId, super.key});

  final String supplierId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final supplierAsync = ref.watch(supplierByIdProvider(supplierId));
    final balanceAsync = ref.watch(supplierBalanceProvider(supplierId));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.appBg,
        appBar: AppBar(
          title: Text(supplierAsync.valueOrNull?.name ?? AppStrings.suppliersTitle),
          actions: [
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: AppStrings.editAction,
              onPressed: () => context.push('/suppliers/$supplierId/edit'),
            ),
          ],
          bottom: TabBar(
            labelColor: AppColors.primaryGreen,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primaryGreen,
            tabs: [
              Tab(text: AppStrings.purchasesTab),
              Tab(text: AppStrings.paymentsTab),
            ],
          ),
        ),
        body: supplierAsync.when(
          data: (supplier) => Column(
            children: [
              _HeaderCard(supplier: supplier, balance: balanceAsync.valueOrNull),
              Expanded(
                child: TabBarView(
                  children: [
                    _PurchasesTab(supplierId: supplierId),
                    _PaymentsTab(supplierId: supplierId, outstandingBalance: balanceAsync.valueOrNull?.remainingBalance ?? 0),
                  ],
                ),
              ),
            ],
          ),
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
          error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(supplierByIdProvider(supplierId))),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primaryGreen,
          onPressed: () => showAddPurchaseSheet(context, lockedSupplierId: supplierId),
          icon: const Icon(Icons.add_rounded, color: AppColors.white),
          label: Text(AppStrings.addPurchaseTitle, style: AppTextStyles.button),
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.supplier, required this.balance});

  final Supplier supplier;
  final SupplierBalance? balance;

  @override
  Widget build(BuildContext context) {
    final b = balance ?? SupplierBalance.zero;
    return Container(
      width: double.infinity,
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (supplier.companyName != null && supplier.companyName!.isNotEmpty)
            Text(supplier.companyName!, style: AppTextStyles.caption, textAlign: TextAlign.right),
          if (supplier.phone != null && supplier.phone!.isNotEmpty)
            Text(supplier.phone!, style: AppTextStyles.caption, textAlign: TextAlign.right, textDirection: TextDirection.ltr),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _Stat(label: AppStrings.totalPurchases, value: b.totalPurchased, color: AppColors.warningOrange)),
              Expanded(child: _Stat(label: AppStrings.totalPayments, value: b.totalPaid, color: AppColors.primaryGreen)),
              Expanded(
                child: _Stat(
                  label: AppStrings.remainingBalance,
                  value: b.remainingBalance,
                  color: b.remainingBalance > 0 ? AppColors.expenseRed : AppColors.primaryGreen,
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

class _PurchasesTab extends ConsumerStatefulWidget {
  const _PurchasesTab({required this.supplierId});

  final String supplierId;

  @override
  ConsumerState<_PurchasesTab> createState() => _PurchasesTabState();
}

class _PurchasesTabState extends ConsumerState<_PurchasesTab> {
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
      ref.read(supplierPurchaseHistoryProvider(widget.supplierId).notifier).loadMore();
    }
  }

  Future<void> _confirmDelete(SupplierPurchase purchase) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.deletePurchaseConfirmTitle),
        content: Text(AppStrings.deletePurchaseConfirmBody),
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
      await ref.read(supplierRepositoryProvider).deletePurchase(purchase.id);
      ref.invalidate(supplierPurchaseHistoryProvider(widget.supplierId));
      ref.invalidate(supplierBalanceProvider(widget.supplierId));
      ref.invalidate(suppliersWithBalanceProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.purchaseDeleted), backgroundColor: AppColors.primaryDarkGreen),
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
    final state = ref.watch(supplierPurchaseHistoryProvider(widget.supplierId));

    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: () => ref.read(supplierPurchaseHistoryProvider(widget.supplierId).notifier).refresh(),
      child: _buildBody(state),
    );
  }

  Widget _buildBody(SupplierPurchaseHistoryState state) {
    if (state.isLoading && state.items.isEmpty) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 6,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) => const SkeletonBox(height: 76, borderRadius: 16),
      );
    }
    if (state.error != null && state.items.isEmpty) {
      return ErrorStateView(
        onRetry: () => ref.read(supplierPurchaseHistoryProvider(widget.supplierId).notifier).refresh(),
      );
    }
    if (state.items.isEmpty) {
      return ListView(
        controller: _scrollController,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.receipt_long_outlined),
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
        final purchase = state.items[index];
        return Card(
          child: ListTile(
            onTap: () => showAddPurchaseSheet(context, existing: purchase),
            title: Text(purchase.itemName, style: AppTextStyles.body, textAlign: TextAlign.right),
            subtitle: Text(
              '${DateFormat('d MMMM yyyy', 'ur').format(purchase.purchaseDate)} • '
              '${AppStrings.fieldBagCount}: ${AppNumberFormat.count(purchase.bagCount)}'
              '${purchase.estimatedMonthsLasting != null ? ' • ${AppNumberFormat.quantity(purchase.estimatedMonthsLasting!)} ${AppStrings.monthsLastingSuffix}' : ''}',
              style: AppTextStyles.caption,
              textAlign: TextAlign.right,
            ),
            trailing: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  AppNumberFormat.precise(purchase.totalAmount),
                  textDirection: TextDirection.ltr,
                  style: AppTextStyles.title.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StatusBadge(
                      label: SupplierDisplay.paymentStatusLabel(purchase.paymentStatus),
                      color: SupplierDisplay.paymentStatusColor(purchase.paymentStatus),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppColors.expenseRed, size: 20),
                      onPressed: () => _confirmDelete(purchase),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PaymentsTab extends ConsumerWidget {
  const _PaymentsTab({required this.supplierId, required this.outstandingBalance});

  final String supplierId;
  final double outstandingBalance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentsAsync = ref.watch(supplierPaymentsProvider(supplierId));

    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: () async => ref.invalidate(supplierPaymentsProvider(supplierId)),
      child: paymentsAsync.when(
        data: (payments) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () => showRecordPaymentSheet(context, supplierId: supplierId, outstandingBalance: outstandingBalance),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
                icon: const Icon(Icons.payments_outlined, color: AppColors.white, size: 20),
                label: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    AppStrings.recordPayment,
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
              for (final payment in payments) _PaymentRow(payment: payment),
          ],
        ),
        loading: () => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: 5,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) => const SkeletonBox(height: 64, borderRadius: 14),
        ),
        error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(supplierPaymentsProvider(supplierId))),
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.payment});

  final SupplierPayment payment;

  @override
  Widget build(BuildContext context) {
    return Card(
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
                  Text(DateFormat('d MMMM yyyy', 'ur').format(payment.paymentDate), style: AppTextStyles.body, textAlign: TextAlign.right),
                  Text(SupplierDisplay.paymentMethodLabel(payment.paymentMethod), style: AppTextStyles.caption, textAlign: TextAlign.right),
                ],
              ),
            ),
            Text(
              AppNumberFormat.precise(payment.amount),
              textDirection: TextDirection.ltr,
              style: AppTextStyles.title.copyWith(color: AppColors.primaryGreen, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}
