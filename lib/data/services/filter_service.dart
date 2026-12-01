import '../../core/utils/texto_utils.dart';
import '../../domain/entities/acceso_item.dart';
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
  /// La credencial (solapín / tarjeta) y el tipo de tarjeta se evalúan por
  /// registro, antes de mirar eventos: un registro entró con UNA credencial.
  ///
  /// Sin eventos (datos viejos) solo se evalúa la fecha del registro y se
  /// exige que no haya filtros de evento ni puerta.
  static bool coincide(ScanRecord record, FiltroData filtro) {
    if (!_credencialCumple(record, filtro)) return false;
    if (!_tipoDenegadoCumple(record, filtro)) return false;
    if (record.eventos.isEmpty) {
      return filtro.eventos.isEmpty &&
          filtro.puertas.isEmpty &&
          filtro.canales.isEmpty &&
          filtro.fechaEnRango(record.scannedAt);
    }
    return record.eventos.any((e) => _eventoCumple(e, filtro));
  }

  /// Accesos del filtro: una entrada por persona, día y evento —la misma
  /// unidad que una fila del "Modelo de Torpedos y Autorizos"—, ordenadas por
  /// el intento más reciente.
  ///
  /// [aplicarFiltros] devuelve personas, no accesos: una persona con pases en
  /// varios días del rango quedaba como una sola tarjeta (la del último
  /// intento) aunque el PDF las listara todas. También ocultaba el segundo
  /// evento del día (desayuno y almuerzo) bajo una sola tarjeta.
  ///
  /// La referencia de cada acceso es el último intento del grupo que matchea el
  /// filtro completo (fecha + evento + puerta + canal). Con tipos de denegado
  /// seleccionados solo entran los grupos cuya tupla (evento, día) clasifica.
  ///
  /// Sin eventos (datos viejos) no hay día/evento por el que agrupar: se lista
  /// un acceso con la fecha del escaneo, igual que antes.
  static List<AccesoItem> intentosCoincidentes(
    List<ScanRecord> records,
    FiltroData filtro,
  ) {
    final items = <AccesoItem>[];

    for (final record in records) {
      if (!_credencialCumple(record, filtro)) continue;
      if (record.eventos.isEmpty) {
        if (filtro.eventos.isEmpty &&
            filtro.puertas.isEmpty &&
            filtro.canales.isEmpty &&
            filtro.tiposDenegados.isEmpty &&
            filtro.fechaEnRango(record.scannedAt)) {
          items.add(AccesoItem(record: record, clave: record.scannedAt));
        }
        continue;
      }

      final grupos = <String, _GrupoAcceso>{};
      for (final intento in record.eventos) {
        if (!_eventoCumple(intento, filtro)) continue;
        if (!_tipoDenegadoEnIntento(record, intento, filtro)) continue;
        final dia = DateTime(
          intento.timestamp.year,
          intento.timestamp.month,
          intento.timestamp.day,
        );
        final clave = '${dia.toIso8601String()}|${intento.evento.name}';
        grupos.putIfAbsent(clave, () => _GrupoAcceso()).registrar(intento);
      }

      for (final grupo in grupos.values) {
        final referencia = grupo.referencia!;
        items.add(
          AccesoItem(
            record: record,
            intento: referencia,
            clave: referencia.timestamp,
            tienePaseManualValido: grupo.tienePaseManualValido,
          ),
        );
      }
    }

    items.sort((a, b) => b.clave.compareTo(a.clave));
    return items;
  }

  static bool _eventoCumple(EventoScan intento, FiltroData filtro) {
    return filtro.fechaEnRango(intento.timestamp) &&
        (filtro.eventos.isEmpty || filtro.eventos.contains(intento.evento)) &&
        (filtro.puertas.isEmpty || filtro.puertas.contains(intento.puerta)) &&
        (filtro.canales.isEmpty || filtro.canales.contains(intento.canal));
  }

  /// Credencial y tipo de tarjeta, en alcance de registro.
  ///
  /// [FiltroData.tiposTarjeta] solo restringe cuando la tarjeta está incluida
  /// (o no hay filtro de credencial). Si el estado quedara inconsistente —
  /// tipo de tarjeta elegido pero solo solapines seleccionados — se ignora el
  /// tipo en vez de dejar la lista vacía: la UI limpia el tipo al destildar
  /// Tarjeta, así que ese estado no se puede producir desde la app.
  static bool _credencialCumple(ScanRecord record, FiltroData filtro) {
    if (filtro.credenciales.isNotEmpty &&
        !filtro.credenciales.contains(record.type)) {
      return false;
    }
    if (filtro.tiposTarjeta.isEmpty) return true;
    if (filtro.credenciales.isNotEmpty &&
        !filtro.credenciales.contains(ScanType.tarjeta)) {
      return true;
    }
    if (record.type != ScanType.tarjeta) return false;
    final tipo = normalizarTexto(record.tarjetaTipo);
    if (tipo.isEmpty) return false;
    return filtro.tiposTarjeta.any((elegido) => normalizarTexto(elegido) == tipo);
  }

  /// Con tipos de denegado seleccionados, el intento debe pertenecer a una
  /// tupla (evento, día) que clasifique con alguno de esos tipos. La puerta no
  /// restringe acá: el cruce es, por definición, entre puertas.
  static bool _tipoDenegadoEnIntento(
    ScanRecord record,
    EventoScan intento,
    FiltroData filtro,
  ) {
    if (filtro.tiposDenegados.isEmpty) return true;
    return record
        .tiposDenegadoEnDia(intento)
        .any(filtro.tiposDenegados.contains);
  }

  /// Con tipos de denegado seleccionados, el registro debe tener alguna tupla
  /// (evento, día) —en alcance de fecha y evento— con al menos uno de esos
  /// tipos.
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

/// Acumula los intentos de un mismo (persona, día, evento) mientras se recorre
/// un registro: se queda con el más reciente como referencia y recuerda si
/// alguno cogió comida con ingreso manual.
class _GrupoAcceso {
  EventoScan? referencia;
  bool tienePaseManualValido = false;

  void registrar(EventoScan intento) {
    final actual = referencia;
    if (actual == null || intento.timestamp.isAfter(actual.timestamp)) {
      referencia = intento;
    }
    if (intento.canal == CanalIngreso.manual &&
        intento.status == ScanStatus.reserved) {
      tienePaseManualValido = true;
    }
  }
}
