import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../constants/app_formatters.dart';
import '../constants/app_strings.dart';
import '../models/daily_stock_model.dart';
import '../models/vehicle_loading_model.dart';
import '../models/stock_store.dart';

class PdfService {
  Future<Uint8List> buildDailyReport({
    required DateTime date,
    required List<DailyStock> stocks,
    required List<VehicleLoadingEntry> vehicles,
  }) async {
    final fontData = await rootBundle.load(
      'assets/fonts/NotoNastaliqUrdu-Regular.ttf',
    );
    final boldFontData = await rootBundle.load(
      'assets/fonts/NotoNastaliqUrdu-Bold.ttf',
    );
    final logoData = await rootBundle.load('assets/icon/sfm_icon.png');
    final font = pw.Font.ttf(fontData);
    final boldFont = pw.Font.ttf(boldFontData);
    final logo = pw.MemoryImage(logoData.buffer.asUint8List());
    final theme = pw.ThemeData.withFont(base: font, bold: boldFont);
    final doc = pw.Document(theme: theme);

    final totalProduction = stocks.fold<double>(
      0,
      (sum, item) => sum + item.production,
    );
    final totalLoading = stocks.fold<double>(
      0,
      (sum, item) => sum + item.loading,
    );
    final totalStock = stocks.fold<double>(
      0,
      (sum, item) => sum + item.liveStock,
    );

    doc.addPage(
      pw.MultiPage(
        textDirection: pw.TextDirection.rtl,
        pageTheme: const pw.PageTheme(margin: pw.EdgeInsets.all(24)),
        build: (context) => [
          _header(logo, date),
          pw.SizedBox(height: 16),
          _sectionTitle(AppStrings.stockProductionTable),
          _stockTable(stocks, totalProduction, totalLoading, totalStock),
          pw.SizedBox(height: 18),
          _sectionTitle(AppStrings.vehicleLoadingTable),
          _vehicleTable(vehicles),
          pw.SizedBox(height: 18),
          pw.Align(
            alignment: pw.Alignment.centerLeft,
            child: pw.Text(
              '${AppStrings.generatedAt}: ${AppFormatters.formatTimestamp(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  Future<void> shareDailyReport({
    required DateTime date,
    required List<DailyStock> stocks,
    required List<VehicleLoadingEntry> vehicles,
  }) async {
    final bytes = await buildDailyReport(
      date: date,
      stocks: stocks,
      vehicles: vehicles,
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'SFM-${AppFormatters.formatStorageDate(date)}.pdf',
    );
  }

  pw.Widget _header(pw.MemoryImage logo, DateTime date) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFF1B5E20),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        children: [
          pw.Image(logo, width: 54, height: 54),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  AppStrings.appUrduName,
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  '${AppStrings.dailySummary} - ${AppFormatters.formatDate(date)}',
                  style: const pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _sectionTitle(String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 16,
          fontWeight: pw.FontWeight.bold,
          color: const PdfColor.fromInt(0xFF1B5E20),
        ),
      ),
    );
  }

  pw.Widget _stockTable(
    List<DailyStock> stocks,
    double totalProduction,
    double totalLoading,
    double totalStock,
  ) {
    final rows = stocks.map((stock) {
      return [
        stock.feedType,
        AppFormatters.formatNumber(stock.openingStock),
        AppFormatters.formatNumber(stock.production),
        AppFormatters.formatNumber(stock.loading),
        AppFormatters.formatNumber(stock.liveStock),
      ];
    }).toList();

    rows.add([
      AppStrings.total,
      '',
      AppFormatters.formatNumber(totalProduction),
      AppFormatters.formatNumber(totalLoading),
      AppFormatters.formatNumber(totalStock),
    ]);

    return _table(
      headers: [
        AppStrings.feed,
        AppStrings.openingStock,
        AppStrings.production,
        AppStrings.loading,
        AppStrings.currentStock,
      ],
      rows: rows,
      totalsRowIndex: rows.length - 1,
    );
  }

  pw.Widget _vehicleTable(List<VehicleLoadingEntry> vehicles) {
    final headers = [
      AppStrings.vehicle,
      ...StockStore.feedTypes,
      AppStrings.total,
    ];
    final rows = vehicles.map((vehicle) {
      return [
        vehicle.vehicleNumber,
        ...StockStore.feedTypes.map(
          (feedType) =>
              AppFormatters.formatNumber(vehicle.amounts[feedType] ?? 0),
        ),
        AppFormatters.formatNumber(vehicle.rowTotal),
      ];
    }).toList();

    if (rows.isEmpty) {
      rows.add([
        AppStrings.noData,
        ...List.filled(StockStore.feedTypes.length, ''),
        '',
      ]);
    }

    return _table(headers: headers, rows: rows);
  }

  pw.Widget _table({
    required List<String> headers,
    required List<List<String>> rows,
    int? totalsRowIndex,
  }) {
    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      border: pw.TableBorder.all(color: PdfColors.grey500, width: 0.5),
      headerDecoration: const pw.BoxDecoration(
        color: PdfColor.fromInt(0xFF1B5E20),
      ),
      headerStyle: pw.TextStyle(
        color: PdfColors.white,
        fontSize: 9,
        fontWeight: pw.FontWeight.bold,
      ),
      cellStyle: const pw.TextStyle(fontSize: 8),
      cellAlignment: pw.Alignment.center,
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      oddRowDecoration: const pw.BoxDecoration(
        color: PdfColor.fromInt(0xFFFAF7F2),
      ),
      rowDecoration: const pw.BoxDecoration(color: PdfColors.white),
    );
  }
}
