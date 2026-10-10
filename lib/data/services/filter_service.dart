import '../../domain/entities/scan_record.dart';
import '../../presentation/providers/settings_provider.dart';

class FilterService {
  static List<ScanRecord> aplicarFiltros(List<ScanRecord> records, FiltroData filtro) {
    return records.where((record) => coincide(record, filtro)).toList();
  }

  /// Un registro coincide si ALGÚN [EventoScan] cumple TODAS las dimensiones a
  /// la vez: fecha del escaneo + evento + puerta. Evaluarlas por separado
  /// dejaba pasar falsos positivos (evento de un día con puerta de otro) y la
  /// fecha del registro (primer escaneo) ocultaba reescaneos de otro día.
  ///
  /// Sin eventos (datos viejos) solo se evalúa la fecha del registro y se
  /// exige que no haya filtros de evento ni puerta.
  static bool coincide(ScanRecord record, FiltroData filtro) {
    if (record.eventos.isEmpty) {
      return filtro.eventos.isEmpty &&
          filtro.puertas.isEmpty &&
          filtro.fechaEnRango(record.scannedAt);
    }
    return record.eventos.any((e) => _eventoCumple(e, filtro));
  }

  /// Último escaneo que cumple el filtro completo: es la referencia visual de
  /// la tarjeta (fila, badge, fecha, denegados del día). Fallback al último
  /// intento del registro; null solo si no hay eventos.
  static EventoScan? ultimoIntentoCoincidente(
    ScanRecord record,
    FiltroData filtro,
  ) {
    if (record.eventos.isEmpty) return null;
    for (final intento in record.eventos.reversed) {
      if (_eventoCumple(intento, filtro)) return intento;
    }
    return record.eventos.last;
  }

  /// Ordena por la hora del escaneo que matchea el filtro (más reciente
  /// primero). El listado usa esto para el orden y el top-3 de visibles.
  static List<ScanRecord> ordenarPorIntentoCoincidente(
    List<ScanRecord> records,
    FiltroData filtro,
  ) {
    DateTime clave(ScanRecord record) =>
        ultimoIntentoCoincidente(record, filtro)?.timestamp ?? record.scannedAt;

    return List<ScanRecord>.from(records)
      ..sort((a, b) => clave(b).compareTo(clave(a)));
  }

  static bool _eventoCumple(EventoScan intento, FiltroData filtro) {
    return filtro.fechaEnRango(intento.timestamp) &&
        (filtro.eventos.isEmpty || filtro.eventos.contains(intento.evento)) &&
        (filtro.puertas.isEmpty || filtro.puertas.contains(intento.puerta));
  }
}
