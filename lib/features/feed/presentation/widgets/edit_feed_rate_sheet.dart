import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/feed_rate.dart';
import '../feed_item_display.dart';
import '../providers/feed_providers.dart';

Future<void> showEditFeedRateSheet(BuildContext context, FeedRate rate) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _EditFeedRateSheet(rate: rate),
  );
}

class _EditFeedRateSheet extends ConsumerStatefulWidget {
  const _EditFeedRateSheet({required this.rate});

  final FeedRate rate;

  @override
  ConsumerState<_EditFeedRateSheet> createState() => _EditFeedRateSheetState();
}

class _EditFeedRateSheetState extends ConsumerState<_EditFeedRateSheet> {
  late final TextEditingController _rate;
  late final TextEditingController _qty;
  bool _isSaving = false;
  String? _error;

  String _fmt(double v) {
    var s = v.toStringAsFixed(2);
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    return s;
  }

  @override
  void initState() {
    super.initState();
    _rate = TextEditingController(text: _fmt(widget.rate.ratePerUnit));
    _qty = TextEditingController(text: _fmt(widget.rate.defaultQty));
  }

  @override
  void dispose() {
    _rate.dispose();
    _qty.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final rate = double.tryParse(_rate.text.trim());
    // Pooled items (Wanda/Silage) always carry a fixed qty of 1 -- the field
    // is hidden below, so this can't be tampered with via the UI.
    final qty = widget.rate.isPooled ? 1.0 : double.tryParse(_qty.text.trim());
    if (rate == null || rate < 0 || qty == null || qty < 0) {
      setState(() => _error = AppStrings.invalidNumber);
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await ref.read(feedRepositoryProvider).updateRate(
            itemKey: widget.rate.itemKey,
            rate: rate,
            defaultQty: qty,
          );
      ref.invalidate(feedActiveRatesProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.feedRateUpdatedSuccess),
          backgroundColor: AppColors.primaryDarkGreen,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = AppStrings.genericError);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.rate.itemNameUrdu, style: AppTextStyles.h2, textAlign: TextAlign.right),
            const SizedBox(height: 4),
            Text(
              '${AppStrings.effectiveFrom}: '
              '${widget.rate.effectiveFrom.year}-${widget.rate.effectiveFrom.month.toString().padLeft(2, '0')}-'
              '${widget.rate.effectiveFrom.day.toString().padLeft(2, '0')}',
              style: AppTextStyles.caption,
              textAlign: TextAlign.right,
              textDirection: TextDirection.ltr,
            ),
            const SizedBox(height: 16),
            if (widget.rate.isPooled)
              _SheetField(label: AppStrings.pooledTotalFieldLabel, controller: _rate)
            else
              Row(
                children: [
                  Expanded(
                    child: _SheetField(
                      label: '${AppStrings.fieldRatePerUnit} '
                          '(${FeedItemDisplay.unitLabel(widget.rate.unit)})',
                      controller: _rate,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SheetField(
                      label: '${AppStrings.fieldDefaultQty} '
                          '(${FeedItemDisplay.unitLabel(widget.rate.unit)})',
                      controller: _qty,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.lightGreenBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                widget.rate.isPooled
                    ? AppStrings.pooledEditConfirmInfo
                    : AppStrings.editFeedRateConfirmInfo,
                style: AppTextStyles.caption,
                textAlign: TextAlign.right,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: AppTextStyles.caption.copyWith(color: AppColors.expenseRed),
                textAlign: TextAlign.right,
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.primaryGreen),
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white),
                      )
                    : Text(AppStrings.save, style: AppTextStyles.button),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetField extends StatelessWidget {
  const _SheetField({required this.label, required this.controller});

  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      textAlign: TextAlign.center,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d{0,6}(\.\d{0,2})?')),
      ],
      decoration: InputDecoration(labelText: label, isDense: true),
    );
  }
}
