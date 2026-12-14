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
import '../domain/worker.dart';
import '../domain/worker_balance.dart';
import '../domain/worker_payment.dart';
import 'providers/worker_payment_history_state.dart';
import 'providers/worker_providers.dart';
import 'widgets/record_worker_payment_sheet.dart';
import 'worker_display.dart';

class WorkerDetailScreen extends ConsumerStatefulWidget {
  const WorkerDetailScreen({required this.workerId, super.key});

  final String workerId;

  @override
  ConsumerState<WorkerDetailScreen> createState() => _WorkerDetailScreenState();
}

class _WorkerDetailScreenState extends ConsumerState<WorkerDetailScreen> {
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
      ref.read(workerPaymentHistoryProvider(widget.workerId).notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final workerAsync = ref.watch(workerByIdProvider(widget.workerId));
    final balanceAsync = ref.watch(workerBalanceProvider(widget.workerId));
    final historyState = ref.watch(workerPaymentHistoryProvider(widget.workerId));

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(
        title: Text(workerAsync.valueOrNull?.name ?? AppStrings.workersTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: AppStrings.editAction,
            onPressed: () => context.push('/workers/${widget.workerId}/edit'),
          ),
        ],
      ),
      body: workerAsync.when(
        data: (worker) => Column(
          children: [
            _HeaderCard(worker: worker, balance: balanceAsync.valueOrNull ?? WorkerBalance.zero),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primaryGreen,
                onRefresh: () => ref.read(workerPaymentHistoryProvider(widget.workerId).notifier).refresh(),
                child: _buildHistory(historyState),
              ),
            ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
        error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(workerByIdProvider(widget.workerId))),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryGreen,
        onPressed: () => showRecordWorkerPaymentSheet(
          context,
          workerId: widget.workerId,
          balance: balanceAsync.valueOrNull ?? WorkerBalance.zero,
        ),
        icon: const Icon(Icons.payments_outlined, color: AppColors.white),
        label: Text(AppStrings.recordPayment, style: AppTextStyles.button),
      ),
    );
  }

  Widget _buildHistory(WorkerPaymentHistoryState state) {
    if (state.isLoading && state.items.isEmpty) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 5,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) => const SkeletonBox(height: 68, borderRadius: 14),
      );
    }
    if (state.error != null && state.items.isEmpty) {
      return ErrorStateView(
        onRetry: () => ref.read(workerPaymentHistoryProvider(widget.workerId).notifier).refresh(),
      );
    }
    if (state.items.isEmpty) {
      return ListView(
        controller: _scrollController,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 60),
            child: EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.payments_outlined),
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
        return _PaymentRow(payment: state.items[index]);
      },
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.worker, required this.balance});

  final Worker worker;
  final WorkerBalance balance;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (worker.role != null && worker.role!.isNotEmpty)
            Text(worker.role!, style: AppTextStyles.caption, textAlign: TextAlign.right),
          if (worker.joinDate != null)
            Text(
              '${AppStrings.fieldJoinDate}: ${DateFormat('d MMMM yyyy', 'ur').format(worker.joinDate!)}',
              style: AppTextStyles.caption,
              textAlign: TextAlign.right,
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _Stat(label: AppStrings.advanceTaken, value: balance.totalAdvances, color: AppColors.warningOrange)),
              Expanded(child: _Stat(label: AppStrings.salaryPaid, value: balance.totalSalaryPaid, color: AppColors.primaryGreen)),
              Expanded(
                child: _Stat(
                  label: AppStrings.remainingPayable,
                  value: balance.remainingPayable,
                  color: balance.remainingPayable > 0 ? AppColors.expenseRed : AppColors.primaryGreen,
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

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.payment});

  final WorkerPayment payment;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, // = right edge under RTL
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      StatusBadge(
                        label: WorkerDisplay.paymentTypeLabel(payment.paymentType),
                        color: WorkerDisplay.paymentTypeColor(payment.paymentType),
                      ),
                      const SizedBox(width: 8),
                      Text(DateFormat('d MMMM yyyy', 'ur').format(payment.paymentDate), style: AppTextStyles.caption),
                    ],
                  ),
                  if (payment.forMonth != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${AppStrings.fieldForMonth}: ${DateFormat('MMMM yyyy', 'ur').format(payment.forMonth!)}',
                        style: AppTextStyles.caption,
                        textAlign: TextAlign.right,
                      ),
                    ),
                ],
              ),
            ),
            Text(
              AppNumberFormat.precise(payment.amount),
              textDirection: TextDirection.ltr,
              style: AppTextStyles.title.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}
