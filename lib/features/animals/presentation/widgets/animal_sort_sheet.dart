import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/animal_sort.dart';
import '../providers/animal_providers.dart';

Future<void> showAnimalSortSheet(BuildContext context, WidgetRef ref) {
  final current = ref.read(animalFiltersProvider).sort;

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(AppStrings.sortTitle, style: AppTextStyles.h2, textAlign: TextAlign.right),
              const SizedBox(height: 12),
              RadioGroup<AnimalSort>(
                groupValue: current,
                onChanged: (value) {
                  if (value == null) return;
                  ref.read(animalFiltersProvider.notifier).state =
                      ref.read(animalFiltersProvider).copyWith(sort: value);
                  Navigator.of(context).pop();
                },
                child: Column(
                  children: [
                    for (final sort in AnimalSort.values)
                      RadioListTile<AnimalSort>(
                        value: sort,
                        activeColor: AppColors.primaryGreen,
                        title: Text(
                          _label(sort),
                          style: AppTextStyles.body,
                          textAlign: TextAlign.right,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

String _label(AnimalSort sort) {
  switch (sort) {
    case AnimalSort.milkDesc:
      return AppStrings.sortMilkDesc;
    case AnimalSort.milkAsc:
      return AppStrings.sortMilkAsc;
    case AnimalSort.createdDesc:
      return AppStrings.sortRecentlyAdded;
    case AnimalSort.age:
      return AppStrings.sortByAge;
  }
}
