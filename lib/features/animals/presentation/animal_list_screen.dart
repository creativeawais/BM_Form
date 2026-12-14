import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import 'providers/animal_list_state.dart';
import 'providers/animal_providers.dart';
import 'widgets/animal_filter_sheet.dart';
import 'widgets/animal_list_card.dart';
import 'widgets/animal_list_skeleton.dart';
import 'widgets/animal_sort_sheet.dart';
import 'widgets/animal_status_chip_row.dart';

class AnimalListScreen extends ConsumerStatefulWidget {
  const AnimalListScreen({super.key});

  @override
  ConsumerState<AnimalListScreen> createState() => _AnimalListScreenState();
}

class _AnimalListScreenState extends ConsumerState<AnimalListScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(animalFiltersProvider).search;
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final nearBottom =
        _scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200;
    if (nearBottom) {
      ref.read(animalListProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      ref.read(animalFiltersProvider.notifier).state =
          ref.read(animalFiltersProvider).copyWith(search: value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final listState = ref.watch(animalListProvider);
    final filters = ref.watch(animalFiltersProvider);

    return Scaffold(
      backgroundColor: AppColors.appBg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      textAlign: TextAlign.right,
                      onChanged: _onSearchChanged,
                      decoration: InputDecoration(
                        hintText: AppStrings.searchAnimalsHint,
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: AppColors.white,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.primaryGreen, width: 1.6),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _IconSquareButton(
                    icon: Icons.tune_rounded,
                    isActive: filters.hasAdvancedFilters,
                    onTap: () => showAnimalFilterSheet(context),
                  ),
                  const SizedBox(width: 8),
                  _IconSquareButton(
                    icon: Icons.sort_rounded,
                    isActive: false,
                    onTap: () => showAnimalSortSheet(context, ref),
                  ),
                  const SizedBox(width: 8),
                  _IconSquareButton(
                    icon: Icons.bar_chart_rounded,
                    isActive: false,
                    onTap: () => context.push('/animals/analytics'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: AnimalStatusChipRow(
                selected: filters.status,
                onSelected: (status) {
                  ref.read(animalFiltersProvider.notifier).state = status == null
                      ? filters.copyWith(clearStatus: true)
                      : filters.copyWith(status: status);
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primaryGreen,
                onRefresh: () => ref.read(animalListProvider.notifier).refresh(),
                child: _buildBody(listState),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryGreen,
        onPressed: () => context.push('/animals/add'),
        child: const Icon(Icons.add_rounded, color: AppColors.white),
      ),
    );
  }

  Widget _buildBody(AnimalListState listState) {
    if (listState.isLoading && listState.items.isEmpty) {
      return const AnimalListSkeleton();
    }

    if (listState.error != null && listState.items.isEmpty) {
      return ErrorStateView(
        onRetry: () => ref.read(animalListProvider.notifier).refresh(),
      );
    }

    if (listState.items.isEmpty) {
      return EmptyStateView(
        message: AppStrings.noAnimalsFound,
        icon: Icons.pets_outlined,
        actionLabel: AppStrings.addFirstAnimal,
        onAction: () => context.push('/animals/add'),
      );
    }

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
      itemCount: listState.items.length + (listState.hasMore ? 1 : 0),
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index >= listState.items.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.primaryGreen),
              ),
            ),
          );
        }
        final animal = listState.items[index];
        return AnimalListCard(
          animal: animal,
          onTap: () => context.push('/animals/${animal.id}'),
        );
      },
    );
  }
}

class _IconSquareButton extends StatelessWidget {
  const _IconSquareButton({required this.icon, required this.isActive, required this.onTap});

  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive ? AppColors.primaryGreen : AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isActive ? AppColors.primaryGreen : AppColors.border),
        ),
        child: Icon(icon, color: isActive ? AppColors.white : AppColors.textSecondary),
      ),
    );
  }
}
