import 'package:flutter/material.dart';

import '../constants/app_formatters.dart';
import '../constants/app_strings.dart';
import '../models/daily_stock_model.dart';
import '../models/stock_store.dart';

class FeedCard extends StatefulWidget {
  const FeedCard({super.key, required this.stock, required this.store});

  final DailyStock stock;
  final StockStore store;

  @override
  State<FeedCard> createState() => _FeedCardState();
}

class _FeedCardState extends State<FeedCard> {
  late final TextEditingController _openingController;
  late final TextEditingController _productionController;
  late final TextEditingController _loadingController;

  @override
  void initState() {
    super.initState();
    _openingController = TextEditingController();
    _productionController = TextEditingController();
    _loadingController = TextEditingController();
    _syncControllers();
  }

  @override
  void didUpdateWidget(covariant FeedCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stock != widget.stock) {
      _syncControllers();
    }
  }

  @override
  void dispose() {
    _openingController.dispose();
    _productionController.dispose();
    _loadingController.dispose();
    super.dispose();
  }

  void _syncControllers() {
    _setControllerValue(_openingController, widget.stock.openingStock);
    _setControllerValue(_productionController, widget.stock.production);
    _setControllerValue(_loadingController, widget.stock.loading);
  }

  void _setControllerValue(TextEditingController controller, double value) {
    final next = _formatNumber(value);
    if (controller.text == next) return;

    controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  String _formatNumber(double value) {
    return AppFormatters.formatNumber(value);
  }

  @override
  Widget build(BuildContext context) {
    final canEditOpening = widget.store.canEditOpeningStock(
      widget.stock.feedType,
    );
    final liveStock = widget.stock.liveStock;
    final isLow = liveStock <= 0;
    final liveColor = isLow ? const Color(0xFFC62828) : const Color(0xFFD4A017);

    return Card(
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.10),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B5E20).withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.inventory_2_outlined,
                    color: Color(0xFF1B5E20),
                  ),
                ),
                const SizedBox(width: 12),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    widget.stock.feedType,
                    style: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF163B19),
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isLow
                        ? const Color(0xFFFFEBEE)
                        : const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isLow ? AppStrings.lowStock : AppStrings.healthy,
                    style: TextStyle(
                      color: isLow
                          ? const Color(0xFFC62828)
                          : const Color(0xFF1B5E20),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _StockField(
              label: AppStrings.openingStock,
              controller: _openingController,
              enabled: canEditOpening,
              onChanged: (value) =>
                  widget.store.updateOpeningStock(widget.stock.feedType, value),
            ),
            const SizedBox(height: 10),
            _StockField(
              label: AppStrings.production,
              controller: _productionController,
              enabled: true,
              onChanged: (value) =>
                  widget.store.updateProduction(widget.stock.feedType, value),
            ),
            const SizedBox(height: 10),
            _StockField(
              label: AppStrings.loading,
              controller: _loadingController,
              enabled: false,
            ),
            const Divider(height: 26),
            Row(
              children: [
                Text(
                  AppStrings.currentStock,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2A2A),
                  ),
                ),
                const Spacer(),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    _formatNumber(liveStock),
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: liveColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StockField extends StatelessWidget {
  const _StockField({
    required this.label,
    required this.controller,
    required this.enabled,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF444444),
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 132,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: TextField(
              controller: controller,
              enabled: enabled,
              onChanged: onChanged,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Roboto',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: enabled ? const Color(0xFF1F1F1F) : Colors.grey.shade700,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: enabled ? Colors.white : const Color(0xFFF0F0F0),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: Color(0xFFD4A017),
                    width: 2,
                  ),
                ),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
