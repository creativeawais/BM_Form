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
import '../domain/worker.dart';
import '../domain/worker_balance.dart';
import 'providers/worker_providers.dart';

class WorkersListScreen extends ConsumerWidget {
  const WorkersListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(workerSelectedMonthProvider);
    final workersAsync = ref.watch(workersProvider);
    final balancesAsync = ref.watch(workerBalancesProvider);

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: Text(AppStrings.workersTitle)),
      body: Column(
        children: [
          _MonthSelector(month: month),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primaryGreen,
              onRefresh: () async {
                ref.invalidate(workersProvider);
                ref.invalidate(workerBalancesProvider);
              },
              child: workersAsync.when(
                data: (workers) {
                  if (workers.isEmpty) {
                    return ListView(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 60),
                          child: EmptyStateView(
                            message: AppStrings.noWorkersFound,
                            icon: Icons.engineering_outlined,
                            actionLabel: AppStrings.addFirstWorker,
                            onAction: () => context.push('/workers/add'),
                          ),
                        ),
                      ],
                    );
                  }
                  final balances = balancesAsync.valueOrNull ?? const <WorkerBalance>[];
                  final balanceById = {for (final b in balances) b.workerId: b};
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: workers.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final worker = workers[index];
                      return _WorkerCard(
                        worker: worker,
                        balance: balanceById[worker.id] ?? WorkerBalance.zero,
                      );
                    },
                  );
                },
                loading: () => ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: 6,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => const SkeletonBox(height: 100, borderRadius: 16),
                ),
                error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(workersProvider)),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryGreen,
        onPressed: () => context.push('/workers/add'),
        child: const Icon(Icons.add_rounded, color: AppColors.white),
      ),
    );
  }
}

class _MonthSelector extends ConsumerWidget {
  const _MonthSelector({required this.month});

  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
            onPressed: () {
              ref.read(workerSelectedMonthProvider.notifier).state = DateTime(month.year, month.month - 1, 1);
            },
          ),
          Expanded(
            child: Center(
              child: Text(DateFormat('MMMM yyyy', 'ur').format(month), style: AppTextStyles.title),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded, color: AppColors.textSecondary),
            onPressed: () {
              ref.read(workerSelectedMonthProvider.notifier).state = DateTime(month.year, month.month + 1, 1);
            },
          ),
        ],
      ),
    );
  }
}

class _WorkerCard extends StatelessWidget {
  const _WorkerCard({required this.worker, required this.balance});

  final Worker worker;
  final WorkerBalance balance;

  @override
  Widget build(BuildContext context) {
    final owed = balance.remainingPayable > 0;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/workers/${worker.id}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start, // = right edge under RTL
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(worker.name, style: AppTextStyles.title, textAlign: TextAlign.right),
                        if (worker.phone != null && worker.phone!.isNotEmpty)
                          Text(worker.phone!, style: AppTextStyles.caption, textAlign: TextAlign.right, textDirection: TextDirection.ltr),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        AppNumberFormat.precise(worker.monthlySalary ?? 0),
                        textDirection: TextDirection.ltr,
                        style: AppTextStyles.title.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(AppStrings.fieldMonthlySalary, style: AppTextStyles.caption),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _Stat(label: AppStrings.advanceTaken, value: balance.totalAdvances, color: AppColors.warningOrange)),
                  Expanded(child: _Stat(label: AppStrings.salaryPaid, value: balance.totalSalaryPaid, color: AppColors.primaryGreen)),
                  Expanded(
                    child: _Stat(
                      label: AppStrings.remainingPayable,
                      value: balance.remainingPayable,
                      color: owed ? AppColors.expenseRed : AppColors.primaryGreen,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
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
          style: AppTextStyles.body.copyWith(color: color, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(label, style: AppTextStyles.caption, textAlign: TextAlign.center, maxLines: 2),
      ],
    );
  }
}
