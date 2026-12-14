import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/skeleton_box.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import '../domain/expense_category.dart';
import 'expense_category_display.dart';
import 'providers/expense_providers.dart';

class CategoryManagementScreen extends ConsumerWidget {
  const CategoryManagementScreen({super.key});

  Future<void> _addCategory(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.addCategoryTitle),
        content: TextField(
          controller: controller,
          textAlign: TextAlign.right,
          decoration: InputDecoration(labelText: AppStrings.fieldTitle),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(AppStrings.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primaryGreen),
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(AppStrings.save),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;

    final farmId = ref.read(currentProfileProvider).valueOrNull?.farmId;
    if (farmId == null) return;
    await ref.read(expenseRepositoryProvider).createCategory(name, farmId);
    ref.invalidate(allExpenseCategoriesProvider);
    ref.invalidate(expenseCategoriesProvider);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.categorySavedSuccess), backgroundColor: AppColors.primaryDarkGreen),
    );
  }

  Future<void> _rename(BuildContext context, WidgetRef ref, ExpenseCategory category) async {
    final controller = TextEditingController(text: category.nameUrdu);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.renameCategoryTitle),
        content: TextField(
          controller: controller,
          textAlign: TextAlign.right,
          decoration: InputDecoration(labelText: AppStrings.fieldTitle),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(AppStrings.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primaryGreen),
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(AppStrings.save),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty || name == category.nameUrdu) return;

    await ref.read(expenseRepositoryProvider).renameCategory(category.id, name);
    ref.invalidate(allExpenseCategoriesProvider);
    ref.invalidate(expenseCategoriesProvider);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.categorySavedSuccess), backgroundColor: AppColors.primaryDarkGreen),
    );
  }

  Future<void> _toggleActive(WidgetRef ref, ExpenseCategory category, bool value) async {
    await ref.read(expenseRepositoryProvider).setCategoryActive(category.id, value);
    ref.invalidate(allExpenseCategoriesProvider);
    ref.invalidate(expenseCategoriesProvider);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, ExpenseCategory category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.deleteAction),
        content: Text(AppStrings.deleteExpenseConfirmBody),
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
      final wasDeactivated =
          await ref.read(expenseRepositoryProvider).deleteOrDeactivateCategory(category.id);
      ref.invalidate(allExpenseCategoriesProvider);
      ref.invalidate(expenseCategoriesProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(wasDeactivated ? AppStrings.categoryInUseCannotDelete : AppStrings.categoryDeleted),
          backgroundColor: wasDeactivated ? AppColors.warningOrange : AppColors.primaryDarkGreen,
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.genericError), backgroundColor: AppColors.expenseRed),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(allExpenseCategoriesProvider);

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: Text(AppStrings.categoriesTitle)),
      body: categoriesAsync.when(
        data: (categories) {
          if (categories.isEmpty) {
            return EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.category_outlined);
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: categories.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final category = categories[index];
              return Card(
                child: ListTile(
                  leading: Icon(ExpenseCategoryDisplay.iconFor(category.nameKey), color: AppColors.primaryGreen),
                  title: Text(
                    category.nameUrdu,
                    style: AppTextStyles.body.copyWith(
                      color: category.isActive ? AppColors.textMain : AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.right,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Switch(
                        value: category.isActive,
                        activeThumbColor: AppColors.primaryGreen,
                        onChanged: (v) => _toggleActive(ref, category, v),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        onPressed: () => _rename(context, ref, category),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppColors.expenseRed, size: 20),
                        onPressed: () => _delete(context, ref, category),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: 8,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) => const SkeletonBox(height: 60, borderRadius: 14),
        ),
        error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(allExpenseCategoriesProvider)),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryGreen,
        onPressed: () => _addCategory(context, ref),
        child: const Icon(Icons.add_rounded, color: AppColors.white),
      ),
    );
  }
}
