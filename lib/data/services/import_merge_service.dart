import 'package:uuid/uuid.dart';
import '../../domain/entities/persona.dart';
import '../../domain/entities/scan_record.dart';
import 'excel_import_service.dart';

/// Resumen de una importación, para el mensaje al operador.
class ImportResumen {
  /// Pases válidos agregados (registros nuevos y eventos en registros que ya
  /// existían).
  final int accesosImportados;

  /// Duplicados detectados (misma persona + evento + día con otro pase):
  /// quedaron registrados como denegados.
  final int duplicadosDenegados;

  /// Pases idénticos que ya estaban (reimportación): no se tocaron.
  final int omitidos;

  const ImportResumen({
    required this.accesosImportados,
    required this.duplicadosDenegados,
    required this.omitidos,
  });
}

class ImportMergeResult {
  final List<ScanRecord> records;
  final ImportResumen resumen;

  const ImportMergeResult({required this.records, required this.resumen});
}

/// Unifica las filas de una lista de accesos importada con los escaneos
/// locales. Puro: no toca disco ni UI.
///
/// Reglas por (persona, evento, día):
/// - No existe → pase válido (`reserved`).
/// - Existe con otro pase (otra hora u otra puerta) → `denied`: el duplicado
///   de dos puertas queda reportado.
/// - Existe un pase idéntico (mismo evento, día, hora al segundo y puerta) →
///   se omite: es la misma fila que regresa en una lista ya unificada.
class ImportMergeService {
  ImportMergeService._();

  static ImportMergeResult merge(
    List<ScanRecord> actuales,
    List<FilaImportada> filas,
    Persona? Function(String codigo) resolverPersona,
  ) {
    final records = List<ScanRecord>.from(actuales);
    var accesos = 0;
    var duplicados = 0;
    var omitidos = 0;

    final porCredencial = <String, List<FilaImportada>>{};
    for (final fila in filas) {
      porCredencial
          .putIfAbsent(fila.credencial.toUpperCase(), () => [])
          .add(fila);
    }

    for (final entry in porCredencial.entries) {
      final filasPersona = [...entry.value]
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

      // El registro local puede haber nacido con el código de barras
      // (codigoSolapin) en vez del solapín: la credencial del archivo se
      // busca contra ambos para no duplicar la tarjeta.
      final index = records.indexWhere((r) =>
          r.code.toUpperCase() == entry.key ||
          (r.personaSolapine ?? '').toUpperCase() == entry.key);
      final existente = index == -1 ? null : records[index];
      final eventos = List<EventoScan>.from(existente?.eventos ?? const []);

      for (final fila in filasPersona) {
        final mismoDia = eventos.any((e) =>
            e.evento == fila.evento &&
            _mismoDia(e.timestamp, fila.timestamp));
        if (!mismoDia) {
          eventos.add(EventoScan(
            evento: fila.evento,
            timestamp: fila.timestamp,
            puerta: _puerta(fila),
            status: ScanStatus.reserved,
          ));
          accesos++;
          continue;
        }
        final mismoPase = eventos.any((e) =>
            e.evento == fila.evento &&
            _mismoSegundo(e.timestamp, fila.timestamp) &&
            (e.puerta ?? '') == fila.puerta);
        if (mismoPase) {
          omitidos++;
          continue;
        }
        eventos.add(EventoScan(
          evento: fila.evento,
          timestamp: fila.timestamp,
          puerta: _puerta(fila),
          status: ScanStatus.denied,
        ));
        duplicados++;
      }

      if (eventos.length == (existente?.eventos.length ?? 0)) continue;
      eventos.sort((a, b) => a.timestamp.compareTo(b.timestamp));

      if (existente == null) {
        final persona = resolverPersona(entry.key);
        final primera = filasPersona.first;
        records.add(ScanRecord(
          id: const Uuid().v4(),
          code: entry.key,
          type: ScanType.solapine,
          scannedAt: eventos.first.timestamp,
          personaId: persona?.idPersona,
          personaSolapine: primera.credencial,
          personaNombre: primera.nombre,
          personaArea: primera.area.isEmpty ? null : primera.area,
          categoriaResidente: persona?.categoriaResidente ?? 1,
          eventos: eventos,
          status: eventos.last.status,
        ));
      } else {
        final areaActual = existente.personaArea ?? '';
        records[index] = existente.copyWith(
          eventos: eventos,
          status: eventos.last.status,
          personaArea: areaActual.isEmpty ? _areaDe(filasPersona) : areaActual,
        );
      }
    }

    return ImportMergeResult(
      records: records,
      resumen: ImportResumen(
        accesosImportados: accesos,
        duplicadosDenegados: duplicados,
        omitidos: omitidos,
      ),
    );
  }

  static String? _puerta(FilaImportada fila) =>
      fila.puerta.isEmpty ? null : fila.puerta;

  static String? _areaDe(List<FilaImportada> filas) {
    for (final fila in filas) {
      if (fila.area.isNotEmpty) return fila.area;
    }
    return null;
  }

  static bool _mismoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool _mismoSegundo(DateTime a, DateTime b) =>
      _mismoDia(a, b) &&
      a.hour == b.hour &&
      a.minute == b.minute &&
      a.second == b.second;
}
