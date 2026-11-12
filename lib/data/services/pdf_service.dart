import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/date_utils.dart';
import '../../domain/entities/scan_record.dart';
import 'excel_service.dart';

/// Genera la lista de accesos en PDF con las mismas columnas y filas que el
/// Excel, para que ambos formatos sean equivalentes.
class PdfService {
  PdfService._();

  static Future<Uint8List> generatePdfBytes({
    required List<ScanRecord> records,
    required String filtroResumen,
    DateTime? generadoEn,
  }) async {
    final generado = generadoEn ?? DateTime.now();
    final headers = ExcelService.headers;
    final rows = ExcelService.buildRows(records);

    final base = pw.Font.helvetica();
    final bold = pw.Font.helveticaBold();
    final cellStyle = pw.TextStyle(font: base, fontSize: 7);
    final headerStyle = pw.TextStyle(
      font: bold,
      fontSize: 7,
      color: PdfColors.white,
    );
    final metaStyle = pw.TextStyle(
      font: base,
      fontSize: 8,
      color: PdfColors.grey700,
    );
    final titleStyle = pw.TextStyle(
      font: bold,
      fontSize: 16,
      color: PdfColors.grey900,
    );

    final doc = pw.Document(title: 'Lista de accesos');

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.fromLTRB(18, 18, 18, 18),
        maxPages: 500,
        header: (context) {
          if (context.pageNumber > 1) {
            return pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 6),
              child: pw.Text(
                'Lista de accesos - ${_fechaHora(generado)}',
                style: metaStyle,
              ),
            );
          }
          return pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 10),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Lista de accesos', style: titleStyle),
                pw.SizedBox(height: 2),
                pw.Text('Filtros: $filtroResumen', style: metaStyle),
                pw.Text('Generado: ${_fechaHora(generado)}', style: metaStyle),
              ],
            ),
          );
        },
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Página ${context.pageNumber} de ${context.pagesCount}',
            style: metaStyle,
          ),
        ),
        build: (context) => [
          pw.Table(
            border: const pw.TableBorder(
              top: pw.BorderSide(color: PdfColors.grey400, width: 0.4),
              bottom: pw.BorderSide(color: PdfColors.grey400, width: 0.4),
              horizontalInside: pw.BorderSide(
                color: PdfColors.grey300,
                width: 0.3,
              ),
            ),
            columnWidths: {
              0: const pw.FlexColumnWidth(2.4),
              1: const pw.FlexColumnWidth(1.1),
              2: const pw.FlexColumnWidth(2.0),
              3: const pw.FlexColumnWidth(1.2),
              4: const pw.FlexColumnWidth(1.1),
              5: const pw.FlexColumnWidth(1.3),
              6: const pw.FlexColumnWidth(0.8),
              7: const pw.FlexColumnWidth(0.8),
              8: const pw.FlexColumnWidth(0.8),
              9: const pw.FlexColumnWidth(1.1),
              // `Origen`: el canal de ingreso del intento.
              10: const pw.FlexColumnWidth(0.9),
            },
            children: [
              pw.TableRow(
                repeat: true,
                decoration: const pw.BoxDecoration(color: PdfColors.grey800),
                children: [
                  for (final header in headers)
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(3),
                      child: pw.Text(header, style: headerStyle),
                    ),
                ],
              ),
              for (final row in rows)
                pw.TableRow(
                  children: [
                    for (final cell in row)
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(3),
                        child: pw.Text(cell, style: cellStyle),
                      ),
                  ],
                ),
            ],
          ),
          if (rows.isEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 12),
              child: pw.Text('Sin registros para exportar', style: metaStyle),
            ),
        ],
      ),
    );

    return doc.save();
  }

  static String _fechaHora(DateTime date) {
    return '${DateUtils.formatDateOnly(date)} '
        '${DateUtils.formatTimeOnly(date)}';
  }
}
