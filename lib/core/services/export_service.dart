import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
// The `pdf` package only auto-shapes Arabic/Urdu text when built with
// --dart-define=use_arabic=true, which this app's build command doesn't set
// (and can't, from inside the app). Its shaping table lives in this internal
// file; there's no public API for it, so it's imported directly by path.
// ignore: implementation_imports
import 'package:pdf/src/pdf/font/arabic.dart' as arabic;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../constants/app_strings.dart';

/// Shared PDF/CSV export for every report screen.
class ExportService {
  ExportService._();

  static const _primaryGreen = PdfColor.fromInt(0xFF16A34A);
  static const _lightGreenBg = PdfColor.fromInt(0xFFEAF7EF);
  static const _border = PdfColor.fromInt(0xFFE5E7EB);
  static const _textSecondary = PdfColor.fromInt(0xFF6B7280);

  static pw.Font? _regular;
  static pw.Font? _bold;

  static Future<void> _loadFonts() async {
    if (_regular != null && _bold != null) return;
    final regularData = await rootBundle.load('assets/fonts/NotoNaskhArabic-Regular.ttf');
    final boldData = await rootBundle.load('assets/fonts/NotoNaskhArabic-Bold.ttf');
    _regular = pw.Font.ttf(regularData);
    _bold = pw.Font.ttf(boldData);
  }

  /// Shapes Arabic/Urdu letters into their correct joined forms (the
  /// package's own shaping table -- the same routine it would apply itself
  /// if use_arabic were on) AND reverses word order, since every pw.Text
  /// below renders as textDirection.ltr to avoid a second, conflicting
  /// reorder pass (see the big comment at the top of exportReportPdf).
  /// arabic.convert() already puts each word's own letters in correct
  /// visual order but leaves word order untouched (logical/reading order);
  /// rendered left-to-right that reading order comes out backwards, so the
  /// word list itself is reversed here too. Safe on mixed or pure-Latin/
  /// number strings -- non-Arabic characters and single-word strings pass
  /// through unaffected.
  static String _shape(String text) => arabic.convert(text).split(' ').reversed.join(' ');

  /// [summary] renders as a row of label/value cards under the header.
  /// [tableHeaders]/[tableRows] are given in natural right-to-left reading
  /// order (first header = first/rightmost column) -- reversed internally,
  /// since the table layout itself has no RTL column concept, only RTL text.
  /// [totalRow], if given, is appended as a bold, highlighted final row.
  static Future<void> exportReportPdf({
    required String farmName,
    required String reportTitle,
    required String periodLabel,
    List<MapEntry<String, String>> summary = const [],
    List<String> tableHeaders = const [],
    List<List<String>> tableRows = const [],
    List<String>? totalRow,
  }) async {
    await _loadFonts();
    final regular = _regular!;
    final bold = _bold!;
    final generatedOn = _todayLabel();

    final doc = pw.Document(theme: pw.ThemeData.withFont(base: regular, bold: bold));

    final hasTable = tableHeaders.isNotEmpty;
    final dataRows = [...tableRows, ?totalRow];
    final totalRowIndex = totalRow != null ? dataRows.length : -1;

    // Ambient Directionality stays RTL throughout (it drives Wrap child
    // order and CrossAxisAlignment.end = right -- layout concerns, not text
    // shaping). Every individual pw.Text below that holds a _shape()'d
    // string sets its OWN textDirection: ltr instead, which overrides the
    // ambient direction for just that widget's glyph rendering. Without that
    // per-widget override, the pdf package's automatic bidi step would
    // re-reverse text _shape() already reordered into final visual form --
    // that double pass is what was scrambling every Urdu word's letters.
    doc.addPage(
      pw.MultiPage(
        textDirection: pw.TextDirection.rtl,
        header: (context) => pw.Directionality(
          textDirection: pw.TextDirection.rtl,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(_shape(farmName), textDirection: pw.TextDirection.ltr, style: pw.TextStyle(font: bold, fontSize: 20)),
              pw.SizedBox(height: 6),
              pw.Text(_shape(reportTitle), textDirection: pw.TextDirection.ltr, style: pw.TextStyle(font: bold, fontSize: 15, color: _primaryGreen)),
              pw.SizedBox(height: 8),
              pw.Text('${_shape(AppStrings.reportPeriod)}: $periodLabel', textDirection: pw.TextDirection.ltr, style: pw.TextStyle(font: regular, fontSize: 10, color: _textSecondary)),
              pw.SizedBox(height: 3),
              pw.Text('${_shape(AppStrings.reportGeneratedOn)}: $generatedOn', textDirection: pw.TextDirection.ltr, style: pw.TextStyle(font: regular, fontSize: 10, color: _textSecondary)),
              pw.SizedBox(height: 10),
              pw.Divider(color: _border, thickness: 1),
              pw.SizedBox(height: 4),
            ],
          ),
        ),
        build: (context) => [
          if (summary.isNotEmpty)
            pw.Directionality(
              textDirection: pw.TextDirection.rtl,
              child: pw.Wrap(
                spacing: 10,
                runSpacing: 8,
                children: summary
                    .map(
                      (e) => pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: pw.BoxDecoration(
                          color: _lightGreenBg,
                          borderRadius: pw.BorderRadius.circular(6),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.end,
                          children: [
                            pw.Text(e.value, style: pw.TextStyle(font: bold, fontSize: 14, color: _primaryGreen)),
                            pw.SizedBox(height: 4),
                            pw.Text(_shape(e.key), textDirection: pw.TextDirection.ltr, style: pw.TextStyle(font: regular, fontSize: 9, color: _textSecondary)),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          if (hasTable) ...[
            pw.SizedBox(height: 20),
            pw.TableHelper.fromTextArray(
              // Reversed so the first logical column (e.g. نام) lands as the
              // rightmost -- the table layout places array index 0 at the
              // left edge regardless of textDirection, which only affects
              // text shaping/alignment inside each cell, not column order.
              headers: tableHeaders.reversed.map(_shape).toList(),
              data: [
                for (var r = 0; r < dataRows.length; r++)
                  dataRows[r].reversed.map(_shape).toList(),
              ],
              headerStyle: pw.TextStyle(font: bold, fontSize: 10, color: PdfColors.white),
              headerDecoration: pw.BoxDecoration(color: _primaryGreen),
              headerPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              headerAlignment: pw.Alignment.centerRight,
              // ltr for the same reason as every other pw.Text here -- the
              // header/cell strings are already _shape()'d into final
              // visual order; rtl here would reorder them a second time.
              headerDirection: pw.TextDirection.ltr,
              cellStyle: pw.TextStyle(font: regular, fontSize: 9),
              cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              cellAlignment: pw.Alignment.centerRight,
              tableDirection: pw.TextDirection.ltr,
              border: pw.TableBorder.all(color: _border, width: 0.6),
              oddRowDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF7FAF8)),
              cellDecoration: (index, data, rowNum) =>
                  rowNum == totalRowIndex ? const pw.BoxDecoration(color: _lightGreenBg) : const pw.BoxDecoration(),
              textStyleBuilder: (index, data, rowNum) => rowNum == totalRowIndex
                  ? pw.TextStyle(font: bold, fontSize: 9.5, color: _primaryGreen)
                  : null,
            ),
          ],
          if (!hasTable && summary.isEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 40),
              child: pw.Center(
                child: pw.Text(_shape(AppStrings.noRecordsInPeriod), textDirection: pw.TextDirection.ltr, style: pw.TextStyle(font: regular, fontSize: 13)),
              ),
            ),
        ],
      ),
    );

    final bytes = await doc.save();
    await Printing.sharePdf(bytes: bytes, filename: '${_fileSafe(reportTitle)}.pdf');
  }

  static Future<void> exportReportCsv({
    required String reportTitle,
    required List<String> headers,
    required List<List<dynamic>> rows,
  }) async {
    final csvString = const ListToCsvConverter().convert([headers, ...rows]);
    final bytes = Uint8List.fromList(utf8.encode(csvString));
    await Share.shareXFiles([
      XFile.fromData(bytes, name: '${_fileSafe(reportTitle)}.csv', mimeType: 'text/csv'),
    ]);
  }

  static String _todayLabel() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
  }

  static String _fileSafe(String title) => title.replaceAll(RegExp(r'[^\w؀-ۿ]+'), '_');
}
