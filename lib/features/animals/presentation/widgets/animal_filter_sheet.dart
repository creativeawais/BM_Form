import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/animal_filters.dart';
import '../animal_status_display.dart';
import '../providers/animal_providers.dart';

Future<void> showAnimalFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => const _AnimalFilterSheet(),
  );
}

class _AnimalFilterSheetState extends ConsumerState<_AnimalFilterSheet> {
  late String? _breed;
  late Set<String> _healthStatuses;
  late bool? _isMilking;
  late bool? _isPregnant;

  @override
  void initState() {
    super.initState();
    final current = ref.read(animalFiltersProvider);
    _breed = current.breed;
    _healthStatuses = {...?current.healthStatuses};
    _isMilking = current.isMilking;
    _isPregnant = current.isPregnant;
  }

  @override
  Widget build(BuildContext context) {
    final breedsAsync = ref.watch(animalBreedsProvider);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppStrings.filterTitle,
                style: AppTextStyles.h2,
                textAlign: TextAlign.right,
              ),
              const SizedBox(height: 20),
              _Label(AppStrings.filterBreed),
              const SizedBox(height: 10),
              breedsAsync.when(
                data: (breeds) {
                  if (breeds.isEmpty) {
                    return Text(
                      AppStrings.noBreedsRecorded,
                      style: AppTextStyles.caption,
                      textAlign: TextAlign.right,
                    );
                  }
                  return _ChipWrap(
                    options: breeds,
                    labelBuilder: (v) => v,
                    selected: _breed,
                    onSelected: (v) => setState(() => _breed = v),
                  );
                },
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
                error: (_, _) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 20),
              // Multi-select: the dashboard's "بیمار جانور" needs both
              // 'sick' and 'under_treatment' selectable at once.
              _Label(AppStrings.filterHealthStatus),
              const SizedBox(height: 10),
              _MultiChipWrap(
                options: AnimalStatusDisplay.healthStatusValues,
                labelBuilder: AnimalStatusDisplay.healthStatusLabel,
                selected: _healthStatuses,
                onToggle: (value, isSelected) {
                  setState(() {
                    if (isSelected) {
                      _healthStatuses.add(value);
                    } else {
                      _healthStatuses.remove(value);
                    }
                  });
                },
              ),
              const SizedBox(height: 20),
              _Label(AppStrings.filterMilkingStatus),
              const SizedBox(height: 10),
              _TriStateChips(
                value: _isMilking,
                onChanged: (v) => setState(() => _isMilking = v),
              ),
              const SizedBox(height: 20),
              _Label(AppStrings.filterPregnancyStatus),
              const SizedBox(height: 10),
              _TriStateChips(
                value: _isPregnant,
                onChanged: (v) => setState(() => _isPregnant = v),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _breed = null;
                          _healthStatuses = {};
                          _isMilking = null;
                          _isPregnant = null;
                        });
                      },
                      child: Text(AppStrings.clearFilters),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.primaryGreen),
                      onPressed: () {
                        final current = ref.read(animalFiltersProvider);
                        ref.read(animalFiltersProvider.notifier).state = AnimalFilters(
                          search: current.search,
                          status: current.status,
                          breed: _breed,
                          healthStatuses: _healthStatuses.isEmpty ? null : _healthStatuses.toList(),
                          isMilking: _isMilking,
                          isPregnant: _isPregnant,
                          sort: current.sort,
                        );
                        Navigator.of(context).pop();
                      },
                      child: Text(AppStrings.applyFilters),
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

class _AnimalFilterSheet extends ConsumerStatefulWidget {
  const _AnimalFilterSheet();

  @override
  ConsumerState<_AnimalFilterSheet> createState() => _AnimalFilterSheetState();
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: AppTextStyles.body, textAlign: TextAlign.right);
  }
}

class _ChipWrap extends StatelessWidget {
  const _ChipWrap({
    required this.options,
    required this.labelBuilder,
    required this.selected,
    required this.onSelected,
  });

  final List<String> options;
  final String Function(String) labelBuilder;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          ChoiceChip(
            label: Text(labelBuilder(option)),
            selected: selected == option,
            selectedColor: AppColors.primaryGreen,
            labelStyle: AppTextStyles.caption.copyWith(
              color: selected == option ? AppColors.white : AppColors.textMain,
            ),
            onSelected: (isSelected) => onSelected(isSelected ? option : null),
          ),
      ],
    );
  }
}

class _MultiChipWrap extends StatelessWidget {
  const _MultiChipWrap({
    required this.options,
    required this.labelBuilder,
    required this.selected,
    required this.onToggle,
  });

  final List<String> options;
  final String Function(String) labelBuilder;
  final Set<String> selected;
  final void Function(String value, bool isSelected) onToggle;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          FilterChip(
            label: Text(labelBuilder(option)),
            selected: selected.contains(option),
            selectedColor: AppColors.primaryGreen,
            checkmarkColor: AppColors.white,
            labelStyle: AppTextStyles.caption.copyWith(
              color: selected.contains(option) ? AppColors.white : AppColors.textMain,
            ),
            onSelected: (isSelected) => onToggle(option, isSelected),
          ),
      ],
    );
  }
}

class _TriStateChips extends StatelessWidget {
  const _TriStateChips({required this.value, required this.onChanged});

  final bool? value;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 8,
      children: [
        ChoiceChip(
          label: Text(AppStrings.filterAny),
          selected: value == null,
          selectedColor: AppColors.primaryGreen,
          labelStyle: AppTextStyles.caption.copyWith(
            color: value == null ? AppColors.white : AppColors.textMain,
          ),
          onSelected: (_) => onChanged(null),
        ),
        ChoiceChip(
          label: Text(AppStrings.yes),
          selected: value == true,
          selectedColor: AppColors.primaryGreen,
          labelStyle: AppTextStyles.caption.copyWith(
            color: value == true ? AppColors.white : AppColors.textMain,
          ),
          onSelected: (_) => onChanged(true),
        ),
        ChoiceChip(
          label: Text(AppStrings.no),
          selected: value == false,
          selectedColor: AppColors.primaryGreen,
          labelStyle: AppTextStyles.caption.copyWith(
            color: value == false ? AppColors.white : AppColors.textMain,
          ),
          onSelected: (_) => onChanged(false),
        ),
      ],
    );
  }
}
