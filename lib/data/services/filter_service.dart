import '../../domain/entities/scan_record.dart';
import '../../presentation/providers/settings_provider.dart';

class FilterService {
  static List<ScanRecord> aplicarFiltros(List<ScanRecord> records, FiltroData filtro) {
    return records.where((record) => coincide(record, filtro)).toList();
  }

  /// Un registro coincide si ALGÚN [EventoScan] cumple TODAS las dimensiones a
  /// la vez: fecha del escaneo + evento + puerta + canal de ingreso. Evaluarlas
  /// por separado dejaba pasar falsos positivos (evento de un día con puerta de
  /// otro) y la fecha del registro (primer escaneo) ocultaba reescaneos de otro
  /// día.
  ///
  /// Con tipos de denegado seleccionados se exige además una tupla (evento,
  /// día) con alguno de esos tipos, en alcance de fecha y evento.
  ///
  /// Sin eventos (datos viejos) solo se evalúa la fecha del registro y se
  /// exige que no haya filtros de evento ni puerta.
  static bool coincide(ScanRecord record, FiltroData filtro) {
    if (!_tipoDenegadoCumple(record, filtro)) return false;
    if (record.eventos.isEmpty) {
      return filtro.eventos.isEmpty &&
          filtro.puertas.isEmpty &&
          filtro.canales.isEmpty &&
          filtro.fechaEnRango(record.scannedAt);
    }
    return record.eventos.any((e) => _eventoCumple(e, filtro));
  }

  /// Último escaneo que cumple el filtro completo: es la referencia visual de
  /// la tarjeta (fila, badge, fecha, denegados del día). Con tipos de denegado
  /// seleccionados prefiere el último intento de una tupla que clasifique
  /// (para que la tarjeta muestre el denegado que el filtro busca). Fallback
  /// al último intento del registro; null solo si no hay eventos.
  static EventoScan? ultimoIntentoCoincidente(
    ScanRecord record,
    FiltroData filtro,
  ) {
    if (record.eventos.isEmpty) return null;
    if (filtro.tiposDenegados.isNotEmpty) {
      for (final intento in record.eventos.reversed) {
        if (!_enAlcanceDeTipo(intento, filtro)) continue;
        final tipos = record.tiposDenegadoEnDia(intento);
        if (tipos.any(filtro.tiposDenegados.contains)) return intento;
      }
    }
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
        (filtro.puertas.isEmpty || filtro.puertas.contains(intento.puerta)) &&
        (filtro.canales.isEmpty || filtro.canales.contains(intento.canal));
  }

  /// Torpedos que contaron como pase: personas con al menos un intento manual
  /// concedido dentro del alcance del filtro (fecha + evento + puerta).
  ///
  /// Se cuentan personas, igual que solapines y tarjetas. Un manual rechazado
  /// por duplicado no suma —ya no cogió comida—, pero sí aparece al filtrar
  /// por el canal manual.
  static int contarTorpedosValidos(
    List<ScanRecord> records,
    FiltroData filtro,
  ) {
    return records.where((record) {
      return record.eventos.any(
        (intento) =>
            intento.canal == CanalIngreso.manual &&
            intento.status == ScanStatus.reserved &&
            _eventoCumple(intento, filtro),
      );
    }).length;
  }

  /// Con tipos de denegado seleccionados, el registro debe tener alguna tupla
  /// (evento, día) —en alcance de fecha y evento— con al menos uno de esos
  /// tipos. La puerta no restringe acá: el cruce es, por definición, entre
  /// puertas.
  static bool _tipoDenegadoCumple(ScanRecord record, FiltroData filtro) {
    if (filtro.tiposDenegados.isEmpty) return true;
    for (final intento in record.eventos) {
      if (!_enAlcanceDeTipo(intento, filtro)) continue;
      final tipos = record.tiposDenegadoEnDia(intento);
      if (tipos.any(filtro.tiposDenegados.contains)) return true;
    }
    return false;
  }

  /// Alcance del filtro por tipo: fecha del intento + evento (sin puerta).
  static bool _enAlcanceDeTipo(EventoScan intento, FiltroData filtro) {
    return filtro.fechaEnRango(intento.timestamp) &&
        (filtro.eventos.isEmpty || filtro.eventos.contains(intento.evento));
  }
}
