import 'package:flutter/material.dart';

import '../constants/app_formatters.dart';
import '../constants/app_strings.dart';

class TotalSummaryCard extends StatelessWidget {
  const TotalSummaryCard({
    super.key,
    required this.totalProduction,
    required this.totalLoading,
    required this.totalLiveStock,
  });

  final double totalProduction;
  final double totalLoading;
  final double totalLiveStock;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: Color(0xFF1B5E20),
        boxShadow: [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: _TotalItem(
                label: AppStrings.totalProduction,
                value: totalProduction,
                highlight: true,
              ),
            ),
            Expanded(
              child: _TotalItem(
                label: AppStrings.totalLoading,
                value: totalLoading,
              ),
            ),
            Expanded(
              child: _TotalItem(
                label: AppStrings.totalStock,
                value: totalLiveStock,
                highlight: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TotalItem extends StatelessWidget {
  const _TotalItem({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final double value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.white.withValues(alpha: 0.82),
          ),
        ),
        const SizedBox(height: 4),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            _formatNumber(value),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: highlight ? const Color(0xFFD4A017) : Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  String _formatNumber(double value) {
    return AppFormatters.formatNumber(value);
  }
}
