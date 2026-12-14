import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../dashboard/domain/date_range.dart';
import '../../../dashboard/presentation/widgets/date_filter_bar.dart';
import '../providers/reports_providers.dart';

/// Shared chrome for every report screen: title + PDF/CSV export actions in
/// the app bar, and the shared date-range filter above the report body.
class ReportScaffold extends ConsumerWidget {
  const ReportScaffold({
    required this.title,
    required this.child,
    this.onExportPdf,
    this.onExportCsv,
    super.key,
  });

  final String title;
  final Widget child;
  final VoidCallback? onExportPdf;
  final VoidCallback? onExportCsv;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(reportsDateRangeProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: AppStrings.exportPdf,
            onPressed: onExportPdf,
          ),
          IconButton(
            icon: const Icon(Icons.table_chart_outlined),
            tooltip: AppStrings.exportCsv,
            onPressed: onExportCsv,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DateFilterBar(
              selected: range,
              onPresetSelected: (preset) {
                ref.read(reportsDateRangeProvider.notifier).state =
                    DashboardDateRange.forPreset(preset);
              },
              onCustomRangeSelected: (customRange) {
                ref.read(reportsDateRangeProvider.notifier).state = customRange;
              },
            ),
            const SizedBox(height: 16),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
