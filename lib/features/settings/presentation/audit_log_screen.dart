import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/skeleton_box.dart';
import '../domain/audit_log_entry.dart';
import 'providers/audit_log_list_state.dart';
import 'providers/audit_log_providers.dart';

const _auditedTables = [
  'animals', 'milk_entries', 'milk_sales', 'customer_payments', 'expenses',
  'supplier_purchases', 'supplier_payments', 'worker_payments',
  'animal_treatments', 'medicines',
];

String _tableLabel(String? key) {
  switch (key) {
    case 'animals':
      return AppStrings.animals;
    case 'milk_entries':
      return AppStrings.milkRecord;
    case 'milk_sales':
      return AppStrings.milkSales;
    case 'customer_payments':
      return '${AppStrings.customers} - ${AppStrings.paymentLabel}';
    case 'expenses':
      return AppStrings.expenses;
    case 'supplier_purchases':
      return AppStrings.suppliersTitle;
    case 'supplier_payments':
      return '${AppStrings.suppliersTitle} - ${AppStrings.paymentLabel}';
    case 'worker_payments':
      return '${AppStrings.workersTitle} - ${AppStrings.paymentLabel}';
    case 'animal_treatments':
      return AppStrings.treatment;
    case 'medicines':
      return AppStrings.medicines;
    default:
      return AppStrings.allTables;
  }
}

String _actionLabel(String action) {
  switch (action) {
    case 'insert':
      return AppStrings.actionCreated;
    case 'update':
      return AppStrings.actionUpdated;
    case 'delete':
      return AppStrings.actionDeleted;
    default:
      return action;
  }
}

Color _actionColor(String action) {
  switch (action) {
    case 'insert':
      return AppColors.primaryGreen;
    case 'delete':
      return AppColors.expenseRed;
    default:
      return AppColors.warningOrange;
  }
}

class AuditLogScreen extends ConsumerStatefulWidget {
  const AuditLogScreen({super.key});

  @override
  ConsumerState<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends ConsumerState<AuditLogScreen> {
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
    final nearBottom =
        _scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200;
    if (nearBottom) {
      ref.read(auditLogListProvider.notifier).loadMore();
    }
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: now,
    );
    if (picked != null) {
      ref.read(auditLogFiltersProvider.notifier).state = ref.read(auditLogFiltersProvider).copyWith(
            from: picked.start,
            to: picked.end,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final listState = ref.watch(auditLogListProvider);
    final filters = ref.watch(auditLogFiltersProvider);

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: const Text(AppStrings.auditLogTitle)),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _FilterChip(
                  label: AppStrings.allTables,
                  selected: filters.tableName == null,
                  onTap: () {
                    ref.read(auditLogFiltersProvider.notifier).state =
                        filters.copyWith(clearTableName: true);
                  },
                ),
                for (final table in _auditedTables) ...[
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: _tableLabel(table),
                    selected: filters.tableName == table,
                    onTap: () {
                      ref.read(auditLogFiltersProvider.notifier).state =
                          filters.copyWith(tableName: table);
                    },
                  ),
                ],
                const SizedBox(width: 8),
                _FilterChip(
                  label: filters.from == null
                      ? AppStrings.customRange
                      : '${DateFormat('d/M').format(filters.from!)} - ${DateFormat('d/M').format(filters.to!)}',
                  selected: filters.from != null,
                  icon: Icons.calendar_month_outlined,
                  onTap: _pickDateRange,
                ),
                if (filters.from != null) ...[
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: AppStrings.removeFilters,
                    selected: false,
                    onTap: () {
                      ref.read(auditLogFiltersProvider.notifier).state = filters.copyWith(clearRange: true);
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primaryGreen,
              onRefresh: () => ref.read(auditLogListProvider.notifier).refresh(),
              child: _buildBody(listState),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(AuditLogListState listState) {
    if (listState.isLoading) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [SkeletonBox(height: 72), SizedBox(height: 10), SkeletonBox(height: 72), SizedBox(height: 10), SkeletonBox(height: 72)],
      );
    }
    if (listState.error != null && listState.items.isEmpty) {
      return ErrorStateView(onRetry: () => ref.read(auditLogListProvider.notifier).refresh());
    }
    if (listState.items.isEmpty) {
      return const EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.receipt_long_outlined);
    }
    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: listState.items.length + (listState.hasMore ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (index >= listState.items.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
          );
        }
        final entry = listState.items[index];
        return Card(
          child: ListTile(
            onTap: () => _showDetail(context, entry),
            leading: CircleAvatar(
              backgroundColor: _actionColor(entry.action).withValues(alpha: 0.12),
              child: Icon(Icons.history_rounded, color: _actionColor(entry.action), size: 20),
            ),
            title: Text(
              '${_tableLabel(entry.tableName)} - ${_actionLabel(entry.action)}',
              style: AppTextStyles.body,
              textAlign: TextAlign.right,
            ),
            subtitle: Text(
              '${entry.performedByName ?? '-'} • ${DateFormat('d MMM yyyy, hh:mm a').format(entry.createdAt)}',
              style: AppTextStyles.caption,
              textAlign: TextAlign.right,
            ),
            trailing: const Icon(Icons.chevron_left_rounded, color: AppColors.textSecondary),
          ),
        );
      },
    );
  }

  void _showDetail(BuildContext context, AuditLogEntry entry) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _AuditDetailSheet(entry: entry),
    );
  }
}

const _internalKeys = {'id', 'farm_id', 'created_at', 'updated_at', 'created_by'};

class _AuditDetailSheet extends StatelessWidget {
  const _AuditDetailSheet({required this.entry});
  final AuditLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final oldMap = entry.oldValues ?? const {};
    final newMap = entry.newValues ?? const {};
    final keys = {...oldMap.keys, ...newMap.keys}
        .where((k) => !_internalKeys.contains(k))
        .where((k) => oldMap[k].toString() != newMap[k].toString())
        .toList()
      ..sort();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${_tableLabel(entry.tableName)} - ${_actionLabel(entry.action)}',
              style: AppTextStyles.title,
              textAlign: TextAlign.right,
            ),
            const SizedBox(height: 4),
            Text(
              DateFormat('d MMMM yyyy, hh:mm a').format(entry.createdAt),
              style: AppTextStyles.caption,
              textAlign: TextAlign.right,
            ),
            const SizedBox(height: 16),
            if (keys.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(AppStrings.noChangesRecorded, style: AppTextStyles.body, textAlign: TextAlign.center),
              )
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final key in keys)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(key, style: AppTextStyles.caption),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${newMap[key] ?? '-'}',
                                    style: AppTextStyles.body.copyWith(color: AppColors.primaryGreen, fontWeight: FontWeight.w600),
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                                const Icon(Icons.arrow_back_rounded, size: 14, color: AppColors.textSecondary),
                                Expanded(
                                  child: Text(
                                    '${oldMap[key] ?? '-'}',
                                    style: AppTextStyles.body.copyWith(color: AppColors.textSecondary, decoration: TextDecoration.lineThrough),
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap, this.icon});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryGreen : AppColors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? AppColors.primaryGreen : AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: selected ? AppColors.white : AppColors.textSecondary),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: AppTextStyles.caption.copyWith(
                color: selected ? AppColors.white : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
