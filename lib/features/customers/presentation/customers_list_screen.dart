import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_number_format.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/skeleton_box.dart';
import '../domain/customer.dart';
import '../domain/customer_balance.dart';
import 'providers/customer_providers.dart';

class CustomersListScreen extends ConsumerWidget {
  const CustomersListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customersAsync = ref.watch(customersWithBalanceProvider);

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: Text(AppStrings.customers)),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: _SearchField(),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primaryGreen,
              onRefresh: () async => ref.invalidate(customersWithBalanceProvider),
              child: customersAsync.when(
                data: (rows) {
                  if (rows.isEmpty) {
                    return ListView(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 60),
                          child: EmptyStateView(
                            message: AppStrings.noCustomersFound,
                            icon: Icons.people_alt_outlined,
                            actionLabel: AppStrings.addFirstCustomer,
                            onAction: () => context.push('/customers/add'),
                          ),
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: rows.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final (customer, balance) = rows[index];
                      return _CustomerCard(customer: customer, balance: balance);
                    },
                  );
                },
                loading: () => ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: 6,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => const SkeletonBox(height: 92, borderRadius: 16),
                ),
                error: (_, _) =>
                    ErrorStateView(onRetry: () => ref.invalidate(customersWithBalanceProvider)),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryGreen,
        onPressed: () => context.push('/customers/add'),
        child: const Icon(Icons.add_rounded, color: AppColors.white),
      ),
    );
  }
}

class _SearchField extends ConsumerStatefulWidget {
  const _SearchField();

  @override
  ConsumerState<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends ConsumerState<_SearchField> {
  late final TextEditingController _controller;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      ref.read(customerSearchProvider.notifier).state = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: _onChanged,
      textAlign: TextAlign.right,
      decoration: InputDecoration(
        hintText: AppStrings.searchAnimalsHint,
        filled: true,
        fillColor: AppColors.white,
        prefixIcon: const Icon(Icons.search_rounded),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({required this.customer, required this.balance});

  final Customer customer;
  final CustomerBalance balance;

  @override
  Widget build(BuildContext context) {
    final hasBalance = balance.remainingBalance > 0;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/customers/${customer.id}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, // = right edge under RTL
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(customer.name, style: AppTextStyles.title, textAlign: TextAlign.right),
                    if (customer.phone != null && customer.phone!.isNotEmpty)
                      Text(
                        customer.phone!,
                        style: AppTextStyles.caption,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.ltr,
                      ),
                    if (customer.defaultMilkPrice != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          '${AppStrings.fieldPricePerLitre}: ${AppNumberFormat.precise(customer.defaultMilkPrice!)}',
                          style: AppTextStyles.caption,
                          textAlign: TextAlign.right,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    AppNumberFormat.precise(balance.remainingBalance),
                    textDirection: TextDirection.ltr,
                    style: AppTextStyles.title.copyWith(
                      color: hasBalance ? AppColors.expenseRed : AppColors.primaryGreen,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(AppStrings.remainingBalance, style: AppTextStyles.caption),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
