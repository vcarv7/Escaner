import 'dart:convert';
import 'dart:typed_data';

import '../../domain/entities/evento.dart';
import '../../domain/entities/scan_record.dart';
import 'excel_import_service.dart';

/// Lector del JSON de la lista de accesos (`siga-lista-accesos` v1).
///
/// Acepta el sobre versionado o un array plano por compatibilidad. Cada ítem
/// se mapea a [FilaImportada], igual que las filas del Excel, para reutilizar
/// el merge y las validaciones de importación.
class JsonImportService {
  JsonImportService._();

  static const String formato = 'siga-lista-accesos';
  static const int version = 1;

  /// Parsea [bytes] (UTF-8). Devuelve null si el formato no es reconocible.
  static ImportParseResult? parse(Uint8List bytes) {
    final dynamic root;
    try {
      root = jsonDecode(utf8.decode(bytes));
    } catch (_) {
      return null;
    }

    final List<dynamic> accesos;
    if (root is Map<String, dynamic>) {
      if (root['formato'] != formato || root['version'] != version) {
        return null;
      }
      final lista = root['accesos'];
      if (lista is! List) return null;
      accesos = lista;
    } else if (root is List) {
      // Array plano: aceptado por compatibilidad con exportadores simples.
      accesos = root;
    } else {
      return null;
    }

    final filas = <FilaImportada>[];
    var invalidas = 0;

    for (final item in accesos) {
      if (item is! Map) {
        invalidas++;
        continue;
      }
      final solapin = _texto(item['solapin'] ?? item['credencial']);
      final evento = Evento.fromString(_texto(item['evento']));
      final fecha = _parseFecha(_texto(item['fecha']));
      final hora = _parseHora(_texto(item['hora']));
      if (solapin.isEmpty || evento == null || fecha == null || hora == null) {
        invalidas++;
        continue;
      }

      filas.add(
        FilaImportada(
          credencial: solapin.toUpperCase(),
          nombre: _texto(item['nombre']),
          area: _texto(item['area']),
          evento: evento,
          timestamp: DateTime(
            fecha.year,
            fecha.month,
            fecha.day,
            hora.hour,
            hora.minute,
            hora.second,
          ),
          puerta: _texto(item['puerta']),
          status: _estado(_texto(item['estado'])),
        ),
      );
    }

    return ImportParseResult(filas: filas, invalidas: invalidas);
  }

  static String _texto(dynamic value) =>
      value == null ? '' : value.toString().trim();

  /// Fecha local `yyyy-MM-dd`.
  static DateTime? _parseFecha(String texto) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(texto);
    if (match == null) return null;
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final fecha = DateTime(year, month, day);
    // DateTime normaliza fechas imposibles (31/02): rechazarlas.
    if (fecha.year != year || fecha.month != month || fecha.day != day) {
      return null;
    }
    return fecha;
  }

  /// Hora local `HH:mm` o `HH:mm:ss`.
  static ({int hour, int minute, int second})? _parseHora(String texto) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})(?::(\d{2}))?$').firstMatch(texto);
    if (match == null) return null;
    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final second = int.parse(match.group(3) ?? '0');
    if (hour > 23 || minute > 59 || second > 59) return null;
    return (hour: hour, minute: minute, second: second);
  }

  /// `Denegado` (sin distinguir mayúsculas) marca rechazo; el resto, acceso.
  static ScanStatus _estado(String texto) =>
      texto.trim().toLowerCase() == 'denegado'
      ? ScanStatus.denied
      : ScanStatus.reserved;
}
