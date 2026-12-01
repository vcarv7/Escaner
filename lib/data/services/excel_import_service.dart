import 'package:excel_community/excel_community.dart';
import 'package:flutter/foundation.dart';
import '../../core/utils/texto_utils.dart';
import '../../domain/entities/evento.dart';
import '../../domain/entities/scan_record.dart';

/// Una fila válida de la lista de accesos importada desde un Excel.
class FilaImportada {
  final String credencial;
  final String nombre;
  final String area;
  final Evento evento;
  final DateTime timestamp;
  final String puerta;

  /// Estado declarado en el archivo (columna `Estado`). Los archivos sin esa
  /// columna (formato viejo) dejan todo como `reserved`: el merge reconstruye
  /// los rechazos por inferencia (el más temprano de la tupla manda).
  final ScanStatus status;

  /// Canal de ingreso declarado en el archivo (columna `Origen`): "Escaneado"
  /// o "Torpedo". Los archivos sin esa columna (formato viejo, sistema
  /// oficial) se leen como escaneados: no hay forma de reconstruirlo.
  final CanalIngreso canal;

  /// Credencial declarada (columna `Tipo de credencial`). Los archivos sin
  /// esa columna (formato viejo) se leen como solapines: es el único valor
  /// seguro para no cambiar el tipo de lo que ya estaba.
  final ScanType tipoCredencial;

  /// Nombre del nomenclador en `Tipo de tarjeta`. Vacío/null en solapines y
  /// en archivos sin la columna.
  final String? tipoTarjeta;

  const FilaImportada({
    required this.credencial,
    required this.nombre,
    required this.area,
    required this.evento,
    required this.timestamp,
    required this.puerta,
    this.status = ScanStatus.reserved,
    this.canal = CanalIngreso.escaneado,
    this.tipoCredencial = ScanType.solapine,
    this.tipoTarjeta,
  });
}

/// Resultado del parseo: filas válidas y cuántas se descartaron.
class ImportParseResult {
  final List<FilaImportada> filas;
  final int invalidas;

  const ImportParseResult({required this.filas, required this.invalidas});
}

/// Lector del xlsx de la lista de accesos (el mismo formato que exporta la
/// app): encabezados mapeados por nombre (tolera tildes y mayúsculas) y celdas
/// de fecha/hora tanto en texto como nativas de Excel (por si el archivo viene
/// del sistema oficial). Todo local: la importación funciona sin conexión.
class ExcelImportService {
  ExcelImportService._();

  /// Encabezados mínimos para reconocer el archivo como lista de accesos.
  /// La columna de identidad es `Solapín`; se acepta `Credencial` como alias
  /// legado para no romper los archivos exportados antes del cambio.
  static const List<String> _requeridos = [
    'fecha de acceso',
    'hora de acceso',
    'evento',
  ];

  /// Parsea [bytes] (xlsx). Devuelve null si ninguna hoja tiene el formato de
  /// la lista de accesos.
  static ImportParseResult? parse(Uint8List bytes) {
    final Excel excel;
    try {
      excel = Excel.decodeBytes(bytes);
    } catch (_) {
      return null;
    }

    for (final sheet in excel.tables.values) {
      final resultado = _parseSheet(sheet);
      if (resultado != null) return resultado;
    }
    return null;
  }

  static ImportParseResult? _parseSheet(Sheet sheet) {
    final rows = sheet.rows;
    if (rows.isEmpty) return null;

    final columnas = <String, int>{};
    for (var i = 0; i < rows.first.length; i++) {
      final texto = normalizarEncabezado(_textoDe(rows.first[i]?.value));
      if (texto.isNotEmpty && !columnas.containsKey(texto)) {
        columnas[texto] = i;
      }
    }
    if (!_requeridos.every(columnas.containsKey)) return null;

    final columnaSolapin = columnas.containsKey('solapin')
        ? 'solapin'
        : (columnas.containsKey('credencial') ? 'credencial' : null);
    if (columnaSolapin == null) return null;

    final filas = <FilaImportada>[];
    var invalidas = 0;

    for (final row in rows.skip(1)) {
      final textos = [for (final data in row) _textoDe(data?.value).trim()];
      if (textos.every((t) => t.isEmpty)) continue; // fila vacía

      String textoDe(String columna) {
        final i = columnas[columna];
        if (i == null || i < 0 || i >= textos.length) return '';
        return textos[i];
      }

      final credencial = textoDe(columnaSolapin);
      final fecha = parseFecha(_celda(row, columnas['fecha de acceso']));
      final hora = parseHora(_celda(row, columnas['hora de acceso']));
      final evento = Evento.fromString(textoDe('evento'));
      if (credencial.isEmpty ||
          fecha == null ||
          hora == null ||
          evento == null) {
        invalidas++;
        continue;
      }
      filas.add(
        FilaImportada(
          credencial: credencial.toUpperCase(),
          nombre: textoDe('nombre'),
          area: textoDe('area'),
          evento: evento,
          timestamp: DateTime(
            fecha.year,
            fecha.month,
            fecha.day,
            hora.hour,
            hora.minute,
            hora.second,
          ),
          puerta: textoDe('puerta'),
          status: _estadoDe(textoDe('estado')),
          canal: _canalDe(textoDe('origen')),
          tipoCredencial: _tipoCredencialDe(textoDe('tipo de credencial')),
          tipoTarjeta: _tipoTarjetaDe(textoDe('tipo de tarjeta')),
        ),
      );
    }

    return ImportParseResult(filas: filas, invalidas: invalidas);
  }

  static CellValue? _celda(List<Data?> row, int? index) {
    if (index == null || index < 0 || index >= row.length) return null;
    return row[index]?.value;
  }

  /// Texto plano de una celda, sea texto, número o fecha/hora nativa de Excel.
  static String _textoDe(CellValue? value) => switch (value) {
    null => '',
    TextCellValue v => v.value.toString(),
    IntCellValue v => v.value.toString(),
    DoubleCellValue v => v.value.toString(),
    DateCellValue v => _fechaTexto(v.year, v.month, v.day),
    DateTimeCellValue v => _fechaTexto(v.year, v.month, v.day),
    TimeCellValue v => _horaTexto(v.hour, v.minute, v.second),
    _ => '',
  };

  /// Estado de la fila según la columna `Estado` del archivo: "Denegado"
  /// (sin distinguir mayúsculas) marca rechazo; cualquier otro valor —o la
  /// ausencia de la columna— deja el intento como concedido.
  static ScanStatus _estadoDe(String texto) =>
      texto.trim().toLowerCase() == 'denegado'
      ? ScanStatus.denied
      : ScanStatus.reserved;

  /// Canal de ingreso según la columna `Origen` del archivo: "Torpedo" (o
  /// "Manual") marca el ingreso a mano; cualquier otro valor —o la ausencia de
  /// la columna— se lee como escaneado.
  static CanalIngreso _canalDe(String texto) {
    final normalizado = texto.trim().toLowerCase();
    return normalizado == 'torpedo' || normalizado == 'manual'
        ? CanalIngreso.manual
        : CanalIngreso.escaneado;
  }

  /// Tipo de credencial del archivo: solo "Tarjeta" marca una tarjeta; todo
  /// lo demás —incluidas las celdas vacías de los archivos viejos— es solapín.
  /// Se compara normalizado para tolerar tildes y mayúsculas.
  static ScanType _tipoCredencialDe(String texto) =>
      normalizarTexto(texto) == 'tarjeta'
          ? ScanType.tarjeta
          : ScanType.solapine;

  /// Tipo de tarjeta del nomenclador: texto libre, se conserva tal cual
  /// (recortado). Vacío → null.
  static String? _tipoTarjetaDe(String texto) {
    final limpio = texto.trim();
    return limpio.isEmpty ? null : limpio;
  }

  /// Fecha de la celda: texto `dd/MM/yyyy` (o `dd/MM/yy`) o fecha nativa.
  @visibleForTesting
  static DateTime? parseFecha(CellValue? value) {
    switch (value) {
      case DateCellValue v:
        return DateTime(v.year, v.month, v.day);
      case DateTimeCellValue v:
        return DateTime(v.year, v.month, v.day);
      default:
        return _parseFechaTexto(_textoDe(value).trim());
    }
  }

  /// Hora de la celda: texto `HH:mm[:ss]` o hora nativa de Excel.
  @visibleForTesting
  static ({int hour, int minute, int second})? parseHora(CellValue? value) {
    switch (value) {
      case TimeCellValue v:
        return (hour: v.hour, minute: v.minute, second: v.second);
      case DateTimeCellValue v:
        return (hour: v.hour, minute: v.minute, second: v.second);
      default:
        return _parseHoraTexto(_textoDe(value).trim());
    }
  }

  /// Normaliza un encabezado: minúsculas, sin tildes y espacios colapsados.
  @visibleForTesting
  static String normalizarEncabezado(String texto) {
    const conTilde = 'áéíóúüñ';
    const sinTilde = 'aeiouun';
    var resultado = texto.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    for (var i = 0; i < conTilde.length; i++) {
      resultado = resultado.replaceAll(conTilde[i], sinTilde[i]);
    }
    return resultado;
  }

  static DateTime? _parseFechaTexto(String texto) {
    final match = RegExp(
      r'^(\d{1,2})/(\d{1,2})/(\d{2}|\d{4})$',
    ).firstMatch(texto);
    if (match == null) return null;
    final day = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    var year = int.parse(match.group(3)!);
    if (year < 100) year += 2000;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    return DateTime(year, month, day);
  }

  static ({int hour, int minute, int second})? _parseHoraTexto(String texto) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})(?::(\d{2}))?$').firstMatch(texto);
    if (match == null) return null;
    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final second = int.parse(match.group(3) ?? '0');
    if (hour > 23 || minute > 59 || second > 59) return null;
    return (hour: hour, minute: minute, second: second);
  }

  static String _fechaTexto(int year, int month, int day) {
    final d = day.toString().padLeft(2, '0');
    final m = month.toString().padLeft(2, '0');
    return '$d/$m/$year';
  }

  static String _horaTexto(int hour, int minute, int second) {
    final h = hour.toString().padLeft(2, '0');
    final mi = minute.toString().padLeft(2, '0');
    final s = second.toString().padLeft(2, '0');
    return '$h:$mi:$s';
  }
}
