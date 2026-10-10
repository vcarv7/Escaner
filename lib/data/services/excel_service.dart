import 'dart:io';
import 'package:excel_community/excel_community.dart';
import 'package:flutter/foundation.dart';
import '../../core/utils/date_utils.dart';
import '../../domain/entities/scan_record.dart';

Uint8List? _generateExcelBytesSync(List<ScanRecord> records) {
  final rows = ExcelService.buildRows(records);
  if (rows.isEmpty) {
    return null;
  }

  try {
    final excel = Excel.createExcel();
    final sheet = excel.tables.values.firstOrNull;

    if (sheet == null) {
      return null;
    }

    const headers = [
      '#',
      'nombre_y_apellidos',
      'solapin',
      'evento',
      'puerta',
      'estado',
      'fecha_hora',
      'tipo',
    ];
    for (var col = 0; col < headers.length; col++) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0)).value =
          TextCellValue(headers[col]);
    }

    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      for (var col = 0; col < row.length; col++) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: i + 1)).value =
            TextCellValue(row[col]);
      }
    }

    final encoded = excel.encode();
    if (encoded == null) {
      return null;
    }

    return Uint8List.fromList(encoded);
  } catch (e) {
    return null;
  }
}

class ExcelService {
  /// Filas del export: una por `EventoScan` (una persona con desayuno y
  /// almuerzo deja dos filas, con su puerta, estado y hora propias). Los
  /// registros se ordenan por última actividad (igual que la lista) y los
  /// eventos quedan en orden cronológico. Un registro sin eventos (dato
  /// viejo/corrupto) deja una fila sin datos de evento.
  static List<List<String>> buildRows(List<ScanRecord> records) {
    final ordenados = List<ScanRecord>.from(records)
      ..sort((a, b) => b.ultimoEscaneo.compareTo(a.ultimoEscaneo));

    final rows = <List<String>>[];
    for (final record in ordenados) {
      final nombre = record.personaNombre ?? '';
      final solapin = record.personaSolapine ?? '';
      final tipo = record.type == ScanType.solapine ? 'solapine' : 'tarjeta';

      if (record.eventos.isEmpty) {
        rows.add([
          '',
          nombre,
          solapin,
          '',
          '',
          _estadoLabel(record.status),
          DateUtils.formatDate(record.scannedAt.toLocal()),
          tipo,
        ]);
        continue;
      }

      for (final eventoScan in record.eventos) {
        rows.add([
          '',
          nombre,
          solapin,
          eventoScan.evento.displayName,
          eventoScan.puerta ?? '',
          _estadoLabel(eventoScan.status),
          DateUtils.formatDate(eventoScan.timestamp.toLocal()),
          tipo,
        ]);
      }
    }

    // El número de fila es presentación, no dato: se asigna al final.
    for (var i = 0; i < rows.length; i++) {
      rows[i][0] = '${i + 1}';
    }
    return rows;
  }

  static String _estadoLabel(ScanStatus status) => switch (status) {
        ScanStatus.reserved => 'Reservado',
        ScanStatus.inactive => 'No encontrado en lista',
        ScanStatus.denied => 'Acceso Denegado',
        ScanStatus.notReserved => 'No reservado',
      };

  static Future<Uint8List?> generateExcelBytes(List<ScanRecord> records) async {
    return compute(_generateExcelBytesSync, records);
  }

  static Future<bool> saveExcel(Uint8List bytes, String filePath) async {
    try {
      final file = File(filePath);
      await file.writeAsBytes(bytes);
      return true;
    } catch (e) {
      return false;
    }
  }
}
