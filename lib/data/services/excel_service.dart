import 'package:excel_community/excel_community.dart';
import 'package:flutter/foundation.dart';

import '../../core/utils/date_utils.dart';
import '../../core/utils/puerta_utils.dart';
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
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0))
          .value = TextCellValue(
        ExcelService.headers[col],
      );
    }

    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      for (var col = 0; col < row.length; col++) {
        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: i + 1))
            .value = TextCellValue(
          row[col],
        );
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
  /// "Lista de accesos" del Sistema Integrado de Alimentación, más las
  /// columnas `Estado`, `Origen`, `Tipo de credencial` y `Tipo de tarjeta` al
  /// final.
  ///
  /// Estas cuatro van al final a propósito: las nueve primeras columnas son
  /// las del sistema oficial y su parser puede ser posicional. `Estado` y
  /// `Origen` se agregaron antes; los tipos son el par que permite reimportar
  /// una tarjeta en otro equipo sin degradarla a solapín. Agregar al final no
  /// corre nada.
  static const List<String> headers = [
    'Nombre',
    'Solapín',
    'Área',
    'Fecha de acceso',
    'Hora de acceso',
    'Evento',
    'Complejo',
    'Comedor',
    'Puerta',
    'Estado',
    'Origen',
    'Tipo de credencial',
    'Tipo de tarjeta',
  ];

  /// Filas del export, en el formato de la lista de accesos oficial más la
  /// columna `Estado` al final, ordenadas por hora descendente. Incluye los
  /// intentos denegados: la lista es también el reporte general y la fuente de
  /// importación en otro equipo (que reconstruye los tipos con las puertas).
  ///
  /// - `Evento` usa el nombre visible del evento ("Desayuno", "Doble desayuno"):
  ///   el sistema oficial registra el doble como evento hijo y su lista muestra
  ///   ese mismo nombre.
  /// - `Complejo`/`Comedor` se derivan del número de puerta (1er dígito
  ///   complejo, 2do comedor): puerta 121 → CC1, C2.
  /// - `Estado`: "Acceso" para el pase concedido; "Denegado" para el rechazo.
  /// - `Origen`: cómo entró el intento ("Escaneado" por cámara, "Torpedo" a
  ///   mano). Es lo que permite que el otro equipo conserve el canal al
  ///   importar. Un registro viejo sin eventos no tiene intento ni canal: esa
  ///   fila viaja vacía.
  /// - `Tipo de credencial` / `Tipo de tarjeta`: el par que conserva el tipo al
  ///   importar. Un torpedo es un canal, no una credencial: sale como Solapín
  ///   con tipo de tarjeta vacío y se reconoce por `Origen = Torpedo`.
  /// - Un registro viejo sin eventos (dato corrupto) deja una fila con la
  ///   fecha/hora del escaneo y sin datos de evento, si quedó accesible o
  ///   denegado.
  static List<List<String>> buildRows(List<ScanRecord> records) {
    final filas = <(DateTime, List<String>)>[];

    for (final record in records) {
      final nombre = record.personaNombre ?? '';
      // La credencial que viaja es la que se presentó: el solapín público o,
      // en una tarjeta, su número impreso. El código de barras nunca sale del
      // teléfono.
      final credencial = record.credencialVisible ?? '';
      final area = record.personaArea ?? '';
      final tipoCredencial = _tipoCredencial(record);
      final tipoTarjeta = record.tarjetaTipo ?? '';

      if (record.eventos.isEmpty) {
        if (record.status != ScanStatus.reserved &&
            record.status != ScanStatus.denied) {
          continue;
        }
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
            record.status == ScanStatus.reserved ? 'Acceso' : 'Denegado',
            '',
            tipoCredencial,
            tipoTarjeta,
          ],
        ));
        continue;
      }

      for (final eventoScan in record.eventos) {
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
            eventoScan.status == ScanStatus.reserved ? 'Acceso' : 'Denegado',
            eventoScan.canal.displayName,
            tipoCredencial,
            tipoTarjeta,
          ],
        ));
      }
    }

    filas.sort((a, b) => b.$1.compareTo(a.$1));
    return [for (final fila in filas) fila.$2];
  }

  /// `Tipo de credencial` del registro: una tarjeta sigue siendo tarjeta
  /// aunque su credencial visible sea el número impreso en ella.
  static String _tipoCredencial(ScanRecord record) =>
      record.type == ScanType.tarjeta ? 'Tarjeta' : 'Solapín';

  /// Complejo y comedor codificados en el número de puerta: '121' → 'CC1' y
  /// 'C2'. Sin número válido (dato viejo) ambas celdas quedan vacías.
  static (String, String) _complejoYComedor(String puerta) =>
      PuertaUtils.complejoYComedor(puerta);

  static Future<Uint8List?> generateExcelBytes(List<ScanRecord> records) async {
    return compute(_generateExcelBytesSync, records);
  }
}
