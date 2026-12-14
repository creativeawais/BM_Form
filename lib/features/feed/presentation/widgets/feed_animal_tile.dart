import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_number_format.dart';
import '../../../animals/domain/animal.dart';
import '../../../animals/presentation/widgets/animal_avatar.dart';
import '../../domain/feed_rate.dart';
import '../feed_item_display.dart';

class FeedItemControllers {
  FeedItemControllers({String quantityText = '', String rateText = ''})
      : quantity = TextEditingController(text: quantityText),
        rate = TextEditingController(text: rateText);

  final TextEditingController quantity;
  final TextEditingController rate;

  double get qtyVal => double.tryParse(quantity.text.trim()) ?? 0;
  double get rateVal => double.tryParse(rate.text.trim()) ?? 0;
  double get cost => qtyVal * rateVal;

  // Rate-only with no quantity isn't a real entry -- nothing to charge for.
  bool get isTouched => quantity.text.trim().isNotEmpty;

  void dispose() {
    quantity.dispose();
    rate.dispose();
  }
}

// One animal's row in the daily entry list -- collapsed shows just the
// day's running total for this animal, expanded shows all 5 items with
// their own live-updating quantity/rate/cost fields.
class FeedAnimalTile extends StatelessWidget {
  const FeedAnimalTile({
    required this.animal,
    required this.rates,
    required this.itemControllers,
    required this.isExpanded,
    required this.onToggleExpanded,
    required this.onChanged,
    super.key,
  });

  final Animal animal;
  final List<FeedRate> rates;
  final Map<String, FeedItemControllers> itemControllers;
  final bool isExpanded;
  final VoidCallback onToggleExpanded;
  final VoidCallback onChanged;

  double get _animalTotal =>
      itemControllers.values.fold(0.0, (sum, c) => sum + c.cost);

  @override
  Widget build(BuildContext context) {
    final sortedRates = FeedItemDisplay.sorted<FeedRate>(rates, (r) => r.itemKey);

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onToggleExpanded,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  AnimalAvatar(imagePath: animal.imagePath, updatedAt: animal.updatedAt, size: 44),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start, // = right edge under RTL
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          animal.displayName,
                          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(animal.tagNumber, style: AppTextStyles.caption, textAlign: TextAlign.right),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    AppNumberFormat.precise(_animalTotal),
                    textDirection: TextDirection.ltr,
                    style: AppTextStyles.title.copyWith(
                      fontWeight: FontWeight.w800,
                      color: _animalTotal > 0 ? AppColors.warningOrange : AppColors.textSecondary,
                    ),
                  ),
                  Icon(
                    isExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Column(
                children: [
                  const Divider(height: 1, color: AppColors.border),
                  const SizedBox(height: 8),
                  for (final rate in sortedRates)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: _ItemRow(
                        rate: rate,
                        controllers: itemControllers[rate.itemKey]!,
                        onChanged: onChanged,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.rate, required this.controllers, required this.onChanged});

  final FeedRate rate;
  final FeedItemControllers controllers;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    if (rate.isPooled) {
      // Wanda/Silage: this animal's share of the shared daily total, set by
      // the nightly automation -- never a per-animal editable field. Editing
      // the pool total happens on the feed-rates screen instead.
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, // = right edge under RTL
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  rate.itemNameUrdu,
                  style: AppTextStyles.body,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  AppStrings.pooledShareHint,
                  style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                  textAlign: TextAlign.right,
                ),
              ],
            ),
          ),
          SizedBox(
            width: 90,
            child: Text(
              AppNumberFormat.precise(controllers.cost),
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w700,
                color: controllers.cost > 0 ? AppColors.warningOrange : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 3,
          child: Text(
            rate.itemNameUrdu,
            style: AppTextStyles.body,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 6),
        _NumField(
          label: '${AppStrings.fieldQuantity} (${FeedItemDisplay.unitLabel(rate.unit)})',
          controller: controllers.quantity,
          onChanged: onChanged,
        ),
        const SizedBox(width: 6),
        _NumField(
          label: AppStrings.fieldRatePerUnit,
          controller: controllers.rate,
          onChanged: onChanged,
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 60,
          child: Text(
            AppNumberFormat.precise(controllers.cost),
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.w700,
              color: controllers.cost > 0 ? AppColors.warningOrange : AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _NumField extends StatelessWidget {
  const _NumField({required this.label, required this.controller, required this.onChanged});

  final String label;
  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 76,
      child: TextField(
        controller: controller,
        onChanged: (_) => onChanged(),
        textAlign: TextAlign.center,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d{0,6}(\.\d{0,2})?')),
        ],
        style: AppTextStyles.caption,
        decoration: InputDecoration(
          isDense: true,
          labelText: label,
          labelStyle: AppTextStyles.caption.copyWith(fontSize: 10),
          contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.border),
          ),
        ),
      ),
    );
  }
}
