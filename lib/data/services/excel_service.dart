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

    for (var col = 0; col < ExcelService.headers.length; col++) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0)).value =
          TextCellValue(ExcelService.headers[col]);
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
  /// Encabezados de la lista de accesos: el mismo formato que el reporte
  /// "Lista de accesos" del Sistema Integrado de Alimentación.
  static const List<String> headers = [
    'Nombre',
    'Credencial',
    'Área',
    'Fecha de acceso',
    'Hora de acceso',
    'Evento',
    'Complejo',
    'Comedor',
    'Puerta',
  ];

  /// Filas del export, en el formato de la lista de accesos oficial: una por
  /// pase CONCEDIDO (`reserved`), ordenadas por hora descendente. Los intentos
  /// denegados son rechazos, no accesos: no entran (el reporte oficial tampoco
  /// tiene columna de estado).
  ///
  /// - `Evento` usa el nombre visible del evento ("Desayuno", "Doble desayuno"):
  ///   el sistema oficial registra el doble como evento hijo y su lista muestra
  ///   ese mismo nombre.
  /// - `Complejo`/`Comedor` se derivan del número de puerta (1er dígito
  ///   complejo, 2do comedor): puerta 121 → CC1, C2.
  /// - Un registro viejo sin eventos (dato corrupto) deja una fila con la
  ///   fecha/hora del escaneo y sin datos de evento, solo si quedó concedido.
  static List<List<String>> buildRows(List<ScanRecord> records) {
    final filas = <(DateTime, List<String>)>[];

    for (final record in records) {
      final nombre = record.personaNombre ?? '';
      final credencial = record.personaSolapine ?? '';
      final area = record.personaArea ?? '';

      if (record.eventos.isEmpty) {
        if (record.status != ScanStatus.reserved) continue;
        final local = record.scannedAt.toLocal();
        filas.add((
          local,
          [
            nombre,
            credencial,
            area,
            DateUtils.formatDateOnly(local),
            DateUtils.formatTimeOnly(local),
            '',
            '',
            '',
            '',
          ],
        ));
        continue;
      }

      for (final eventoScan in record.eventos) {
        if (eventoScan.status != ScanStatus.reserved) continue;
        final local = eventoScan.timestamp.toLocal();
        final puerta = eventoScan.puerta ?? '';
        final (complejo, comedor) = _complejoYComedor(puerta);
        filas.add((
          local,
          [
            nombre,
            credencial,
            area,
            DateUtils.formatDateOnly(local),
            DateUtils.formatTimeOnly(local),
            eventoScan.evento.displayName,
            complejo,
            comedor,
            puerta,
          ],
        ));
      }
    }

    filas.sort((a, b) => b.$1.compareTo(a.$1));
    return [for (final fila in filas) fila.$2];
  }

  /// Complejo y comedor codificados en el número de puerta: '121' → 'CC1' y
  /// 'C2'. Sin número válido (dato viejo) ambas celdas quedan vacías.
  static (String, String) _complejoYComedor(String puerta) {
    if (puerta.length < 2) return ('', '');
    final complejo = int.tryParse(puerta[0]);
    final comedor = int.tryParse(puerta[1]);
    if (complejo == null || comedor == null) return ('', '');
    return ('CC$complejo', 'C$comedor');
  }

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
