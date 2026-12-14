import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../constants/app_formatters.dart';
import '../constants/app_strings.dart';
import '../db/database_helper.dart';
import '../models/daily_stock_model.dart';
import '../models/stock_store.dart';
import '../models/vehicle_loading_model.dart';
import '../services/backup_service.dart';
import '../services/pdf_service.dart';
import '../widgets/total_summary_card.dart';
import '../widgets/trend_chart.dart';
import '../widgets/vehicle_card.dart';

enum TrendRange { last7Days, lastMonth, custom }

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _databaseHelper = DatabaseHelper.instance;
  final _pdfService = PdfService();
  final _backupService = BackupService();

  DateTime _selectedDate = DateTime.now();
  DateTime _rangeStart = DateTime.now().subtract(const Duration(days: 6));
  DateTime _rangeEnd = DateTime.now();
  TrendRange _range = TrendRange.last7Days;
  List<DailyStock> _stocks = [];
  List<VehicleLoadingEntry> _vehicles = [];
  List<TrendPoint> _trendPoints = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final store = context.read<StockStore>();
      _selectedDate = store.selectedDate;
      _loadHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final totalProduction = _stocks.fold<double>(
      0,
      (sum, stock) => sum + stock.production,
    );
    final totalLoading = _stocks.fold<double>(
      0,
      (sum, stock) => sum + stock.loading,
    );
    final totalLiveStock = _stocks.fold<double>(
      0,
      (sum, stock) => sum + stock.liveStock,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F2),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B5E20),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          AppStrings.history,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.exportBackup,
            onPressed: _shareBackup,
            icon: const Icon(Icons.backup_outlined),
          ),
          IconButton(
            tooltip: AppStrings.importBackup,
            onPressed: _importBackup,
            icon: const Icon(Icons.restore_outlined),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF1B5E20)),
            )
          : Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    color: const Color(0xFF1B5E20),
                    onRefresh: _loadHistory,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                      children: [
                        _DatePickerCard(
                          selectedDate: _selectedDate,
                          onPick: _pickDate,
                          onMove: (days) {
                            setState(() {
                              _selectedDate = _selectedDate.add(
                                Duration(days: days),
                              );
                            });
                            _loadHistory();
                          },
                        ),
                        const SizedBox(height: 12),
                        _ActionCard(
                          onReport: _shareReport,
                          onBackup: _shareBackup,
                        ),
                        const SizedBox(height: 12),
                        _TrendCard(
                          range: _range,
                          points: _trendPoints,
                          onRangeChanged: _changeTrendRange,
                        ),
                        const SizedBox(height: 12),
                        _SectionTitle(title: AppStrings.stockProductionTable),
                        if (_stocks.isEmpty)
                          const _EmptyCard(message: AppStrings.noData)
                        else
                          ..._stocks.map((stock) => _ReadOnlyStockCard(stock)),
                        const SizedBox(height: 12),
                        _SectionTitle(title: AppStrings.vehiclesLoaded),
                        if (_vehicles.isEmpty)
                          const _EmptyCard(message: AppStrings.noVehicleToday)
                        else
                          ..._vehicles.map(
                            (vehicle) => VehicleCard(
                              vehicle: vehicle,
                              readOnly: true,
                              onEdit: () {},
                              onDelete: () {},
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                TotalSummaryCard(
                  totalProduction: totalProduction,
                  totalLoading: totalLoading,
                  totalLiveStock: totalLiveStock,
                ),
              ],
            ),
    );
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    final dateKey = AppFormatters.formatStorageDate(_selectedDate);
    final stocks = await _databaseHelper.getStocksForDate(dateKey);
    final vehicles = await _databaseHelper.getVehicleLoadingsForDate(
      dateKey,
      StockStore.feedTypes,
    );
    final trendPoints = await _loadTrendPoints();
    if (!mounted) return;
    setState(() {
      _stocks = _sortStocks(stocks);
      _vehicles = vehicles;
      _trendPoints = trendPoints;
      _isLoading = false;
    });
  }

  Future<List<TrendPoint>> _loadTrendPoints() async {
    final range = await _resolvedRange();
    final grouped = await _databaseHelper.getStocksForRange(
      AppFormatters.formatStorageDate(range.$1),
      AppFormatters.formatStorageDate(range.$2),
    );
    final points = <TrendPoint>[];
    var cursor = DateTime(range.$1.year, range.$1.month, range.$1.day);
    final end = DateTime(range.$2.year, range.$2.month, range.$2.day);
    while (!cursor.isAfter(end)) {
      final rows = grouped[AppFormatters.formatStorageDate(cursor)] ?? [];
      points.add(
        TrendPoint(
          date: cursor,
          production: rows.fold(0, (sum, stock) => sum + stock.production),
          loading: rows.fold(0, (sum, stock) => sum + stock.loading),
        ),
      );
      cursor = cursor.add(const Duration(days: 1));
    }
    return points;
  }

  Future<(DateTime, DateTime)> _resolvedRange() async {
    final today = DateTime.now();
    if (_range == TrendRange.lastMonth) {
      return (today.subtract(const Duration(days: 29)), today);
    }
    if (_range == TrendRange.custom) {
      return (_rangeStart, _rangeEnd);
    }
    return (today.subtract(const Duration(days: 6)), today);
  }

  Future<void> _pickDate() async {
    final stockStore = context.read<StockStore>();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      locale: const Locale('ur', 'PK'),
      helpText: AppStrings.pickDate,
      cancelText: AppStrings.cancel,
      confirmText: AppStrings.continueText,
    );
    if (picked == null) return;
    await HapticFeedback.selectionClick();
    if (!mounted) return;
    setState(() => _selectedDate = picked);
    await stockStore.loadDate(picked);
    await _loadHistory();
  }

  Future<void> _changeTrendRange(TrendRange range) async {
    if (range == TrendRange.custom) {
      final start = await _pickRangeDate(AppStrings.fromDate, _rangeStart);
      if (start == null) return;
      final end = await _pickRangeDate(AppStrings.toDate, _rangeEnd);
      if (end == null) return;
      setState(() {
        _rangeStart = start;
        _rangeEnd = end.isBefore(start) ? start : end;
      });
    }
    setState(() => _range = range);
    final points = await _loadTrendPoints();
    if (!mounted) return;
    setState(() => _trendPoints = points);
  }

  Future<DateTime?> _pickRangeDate(String helpText, DateTime initialDate) {
    return showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      locale: const Locale('ur', 'PK'),
      helpText: helpText,
      cancelText: AppStrings.cancel,
      confirmText: AppStrings.continueText,
    );
  }

  Future<void> _shareReport() async {
    await HapticFeedback.mediumImpact();
    await _pdfService.shareDailyReport(
      date: _selectedDate,
      stocks: _stocks,
      vehicles: _vehicles,
    );
  }

  Future<void> _shareBackup() async {
    await HapticFeedback.mediumImpact();
    await _backupService.shareBackup();
  }

  Future<void> _importBackup() async {
    await HapticFeedback.mediumImpact();
    final imported = await _backupService.importBackup();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          imported ? AppStrings.backupImported : AppStrings.backupFailed,
        ),
      ),
    );
    await context.read<StockStore>().loadDate(_selectedDate);
    await _loadHistory();
  }

  List<DailyStock> _sortStocks(List<DailyStock> rows) {
    return [...rows]..sort(
      (a, b) => StockStore.feedTypes
          .indexOf(a.feedType)
          .compareTo(StockStore.feedTypes.indexOf(b.feedType)),
    );
  }
}

class _DatePickerCard extends StatelessWidget {
  const _DatePickerCard({
    required this.selectedDate,
    required this.onPick,
    required this.onMove,
  });

  final DateTime selectedDate;
  final VoidCallback onPick;
  final ValueChanged<int> onMove;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.10),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            IconButton(
              tooltip: AppStrings.previousDate,
              onPressed: () => onMove(-1),
              icon: const Icon(Icons.chevron_right),
              color: const Color(0xFF1B5E20),
            ),
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onPick,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      const Text(
                        AppStrings.date,
                        style: TextStyle(
                          color: Color(0xFF686057),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          AppFormatters.formatDate(selectedDate),
                          style: const TextStyle(
                            fontFamily: 'Roboto',
                            color: Color(0xFF1B5E20),
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: AppStrings.nextDate,
              onPressed: () => onMove(1),
              icon: const Icon(Icons.chevron_left),
              color: const Color(0xFF1B5E20),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({required this.onReport, required this.onBackup});

  final VoidCallback onReport;
  final VoidCallback onBackup;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.10),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: onReport,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text(AppStrings.generateReport),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF1B5E20),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 10),
            IconButton.filledTonal(
              tooltip: AppStrings.dataBackup,
              onPressed: onBackup,
              icon: const Icon(Icons.backup_outlined),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({
    required this.range,
    required this.points,
    required this.onRangeChanged,
  });

  final TrendRange range;
  final List<TrendPoint> points;
  final ValueChanged<TrendRange> onRangeChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.10),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    AppStrings.trend,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1B5E20),
                    ),
                  ),
                ),
                DropdownButton<TrendRange>(
                  value: range,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(
                      value: TrendRange.last7Days,
                      child: Text(AppStrings.last7Days),
                    ),
                    DropdownMenuItem(
                      value: TrendRange.lastMonth,
                      child: Text(AppStrings.lastMonth),
                    ),
                    DropdownMenuItem(
                      value: TrendRange.custom,
                      child: Text(AppStrings.customRange),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) onRangeChanged(value);
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: const [
                _LegendDot(
                  color: Color(0xFF1B5E20),
                  label: AppStrings.production,
                ),
                SizedBox(width: 14),
                _LegendDot(color: Color(0xFFD4A017), label: AppStrings.loading),
              ],
            ),
            const SizedBox(height: 10),
            TrendChart(points: points),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF1B5E20),
          fontSize: 19,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFF686057),
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ReadOnlyStockCard extends StatelessWidget {
  const _ReadOnlyStockCard(this.stock);

  final DailyStock stock;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      color: const Color(0xFFFDFDFD),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.symmetric(vertical: 7),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.lock_outline,
                  color: Color(0xFF686057),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    stock.feedType,
                    style: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF163B19),
                    ),
                  ),
                ),
                const Spacer(),
                const Text(
                  AppStrings.lockedView,
                  style: TextStyle(
                    color: Color(0xFF686057),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _ReadOnlyRow(
              label: AppStrings.openingStock,
              value: stock.openingStock,
            ),
            _ReadOnlyRow(label: AppStrings.production, value: stock.production),
            _ReadOnlyRow(label: AppStrings.loading, value: stock.loading),
            const Divider(height: 22),
            _ReadOnlyRow(
              label: AppStrings.currentStock,
              value: stock.liveStock,
              highlight: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadOnlyRow extends StatelessWidget {
  const _ReadOnlyRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final double value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              color: highlight
                  ? const Color(0xFF1B5E20)
                  : const Color(0xFF444444),
              fontSize: highlight ? 16 : 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              AppFormatters.formatNumber(value),
              style: TextStyle(
                fontFamily: 'Roboto',
                color: highlight
                    ? const Color(0xFFD4A017)
                    : const Color(0xFF444444),
                fontSize: highlight ? 22 : 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
