import 'package:flutter/material.dart';

import '../constants/app_formatters.dart';
import '../constants/app_strings.dart';
import '../models/vehicle_loading_model.dart';

class VehicleCard extends StatelessWidget {
  const VehicleCard({
    super.key,
    required this.vehicle,
    required this.onEdit,
    required this.onDelete,
    this.readOnly = false,
  });

  final VehicleLoadingEntry vehicle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final visibleAmounts = vehicle.amounts.entries
        .where((entry) => entry.value > 0)
        .toList(growable: false);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Card(
        elevation: 4,
        shadowColor: Colors.black.withValues(alpha: 0.12),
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
                      Icons.local_shipping_outlined,
                      color: Color(0xFF1B5E20),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        vehicle.vehicleNumber,
                        style: const TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF163B19),
                        ),
                      ),
                    ),
                  ),
                  if (!readOnly) ...[
                    IconButton(
                      tooltip: AppStrings.edit,
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                      color: const Color(0xFF1B5E20),
                    ),
                    IconButton(
                      tooltip: AppStrings.delete,
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline),
                      color: const Color(0xFFC62828),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              if (visibleAmounts.isEmpty)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF7F2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    AppStrings.noAmountEntered,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF686057),
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: visibleAmounts.map((entry) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF7F2),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE8DFC9)),
                      ),
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          '${entry.key}: ${_formatNumber(entry.value)}',
                          style: const TextStyle(
                            fontFamily: 'Roboto',
                            color: Color(0xFF1B5E20),
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              const Divider(height: 28),
              Row(
                children: [
                  const Text(
                    AppStrings.total,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2A2A2A),
                    ),
                  ),
                  const Spacer(),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      _formatNumber(vehicle.rowTotal),
                      style: const TextStyle(
                        fontFamily: 'Roboto',
                        color: Color(0xFFD4A017),
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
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

  String _formatNumber(double value) {
    return AppFormatters.formatNumber(value);
  }
}
