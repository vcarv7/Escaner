import 'package:uuid/uuid.dart';
import '../../domain/entities/evento.dart';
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

  /// true si el merge agregó intentos o corrigió estados: el provider persiste
  /// y la UI avisa cuando pasa (incluye el saneo sin altas nuevas).
  final bool huboCambios;

  /// Tuplas (persona, evento, día) que tocó el archivo y quedaron con acceso
  /// múltiple (misma puerta 2+). Una tupla con ambos tipos suma acá y en
  /// [cruzados].
  final int multiples;

  /// Tuplas tocadas que quedaron cruzadas (2+ puertas distintas).
  final int cruzados;

  const ImportResumen({
    required this.accesosImportados,
    required this.duplicadosDenegados,
    required this.omitidos,
    required this.huboCambios,
    required this.multiples,
    required this.cruzados,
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
/// - No existe la tupla → el intento entra como válido (`reserved`), salvo que
///   la propia fila venga marcada `Denegado` en el archivo.
/// - Existe otro intento ese día (otra hora u otra puerta) → entra `denied`.
/// - Pase idéntico (mismo evento, día, hora al segundo y puerta) → se omite.
/// - Al cerrar cada tupla se canoniza: el intento MÁS TEMPRANO queda válido y
///   el resto denegados, sin importar el origen. Así se sana, al reimportar,
///   cualquier tupla que un import viejo haya dejado torcida.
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
    var huboCambios = false;
    var multiples = 0;
    var cruzados = 0;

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
      final eventosAntes = List<EventoScan>.from(eventos);

      for (final fila in filasPersona) {
        final mismoPase = eventos.any((e) =>
            e.evento == fila.evento &&
            _mismoSegundo(e.timestamp, fila.timestamp) &&
            (e.puerta ?? '') == fila.puerta);

        if (mismoPase) {
          omitidos++;
        } else {
          final yaHabiaEseDia = eventos.any((e) =>
              e.evento == fila.evento && _mismoDia(e.timestamp, fila.timestamp));
          eventos.add(EventoScan(
            evento: fila.evento,
            timestamp: fila.timestamp,
            puerta: _puerta(fila),
            status: yaHabiaEseDia || fila.status == ScanStatus.denied
                ? ScanStatus.denied
                : ScanStatus.reserved,
            origen: OrigenScan.importado,
            // El canal viene del archivo: así el torpedo de otro equipo sigue
            // siendo un torpedo acá y no un escaneo.
            canal: fila.canal,
          ));
          if (yaHabiaEseDia || fila.status == ScanStatus.denied) {
            duplicados++;
          } else {
            accesos++;
          }
        }

        // Aunque la fila se omita (reimportación), la tupla se canoniza: así
        // se sanan los estados torcidos que dejaron imports viejos.
        _normalizarDia(eventos, fila.evento, fila.timestamp);
      }

      eventos.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      eventosAntes.sort((a, b) => a.timestamp.compareTo(b.timestamp));

      // La persona del catálogo puede tener un CI que el registro no tiene:
      // de sus primeros 6 dígitos sale la edad que muestra la card. Se
      // resuelve ANTES del corte por "no cambiaron los eventos", porque
      // reimportar el mismo archivo es justo el caso en el que el CI se
      // rellena (los registros escaneados antes de que el CI entrara en la
      // app nunca lo tuvieron).
      final persona = resolverPersona(entry.key);
      final faltaCi =
          existente != null && existente.personaCi == null && persona?.ci != null;

      if (_mismosEventos(eventosAntes, eventos) && !faltaCi) continue;
      huboCambios = true;

      final ScanRecord actualizado;
      if (existente == null) {
        final primera = filasPersona.first;
        // La credencial guardada es la PÚBLICA: si el catálogo conoce a la
        // persona, su solapín manda sobre lo que trae el archivo (que puede
        // venir con el código de barras). `code` conserva la credencial del
        // archivo para que la reimportación siga reconociendo la fila.
        final solapinCatalogo = persona?.solapin.trim() ?? '';
        final esTarjeta = primera.tipoCredencial == ScanType.tarjeta;
        actualizado = ScanRecord(
          id: const Uuid().v4(),
          code: entry.key,
          // El tipo del archivo manda al CREAR. Los archivos viejos traen
          // solapín por default, así que siguen creando solapines.
          type: primera.tipoCredencial,
          scannedAt: eventos.first.timestamp,
          personaId: persona?.idPersona,
          // En una tarjeta la credencial presentada es su número impreso, no
          // el solapín público de la persona (que además no se podría resolver
          // desde el número en un equipo sin catálogo).
          personaSolapine: !esTarjeta && solapinCatalogo.isNotEmpty
              ? solapinCatalogo
              : primera.credencial,
          personaNombre: primera.nombre,
          personaArea: primera.area.isEmpty ? null : primera.area,
          personaCi: persona?.ci,
          categoriaResidente: persona?.categoriaResidente,
          tarjetaTipo: esTarjeta ? primera.tipoTarjeta : null,
          eventos: eventos,
          status: eventos.last.status,
        );
        records.add(actualizado);
      } else {
        final areaActual = existente.personaArea ?? '';
        actualizado = existente.copyWith(
          eventos: eventos,
          status: eventos.last.status,
          personaArea: areaActual.isEmpty ? _areaDe(filasPersona) : areaActual,
          // Rellena el CI que le falte al registro (el que no tenía la app
          // cuando se escaneó) sin tocar el que ya tenía.
          personaCi: existente.personaCi ?? persona?.ci,
          // Tampoco se tocan `type` ni `tarjetaTipo`: un solapín ya escaneado
          // no se convierte en tarjeta por reimportar un archivo, y una
          // tarjeta local no se degrada a solapín. Reescribirlo alteraría el
          // historial de la credencial.
        );
        records[index] = actualizado;
      }

      // Resumen por tipo: las tuplas que tocó el archivo y quedaron
      // denegadas, contadas por tipo (una tupla con ambos suma en las dos).
      for (final (evento, dia) in _tuplasDe(filasPersona)) {
        final referencia = actualizado.eventos.lastWhere(
          (e) => e.evento == evento && _mismoDia(e.timestamp, dia),
        );
        final tipos = actualizado.tiposDenegadoEnDia(referencia);
        if (tipos.contains(TipoDenegado.multiple)) multiples++;
        if (tipos.contains(TipoDenegado.cruzado)) cruzados++;
      }
    }

    return ImportMergeResult(
      records: records,
      resumen: ImportResumen(
        accesosImportados: accesos,
        duplicadosDenegados: duplicados,
        omitidos: omitidos,
        huboCambios: huboCambios,
        multiples: multiples,
        cruzados: cruzados,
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

  /// Canoniza la tupla (evento, día): el intento MÁS TEMPRANO queda válido y
  /// el resto denegados, sin importar el origen. Un grupo de un solo intento
  /// conserva su estado: un denegado suelto no se convierte en válido.
  ///
  /// Sin esto, un pase importado más temprano que el local dejaba al local
  /// "reservado" (la tarjeta no mostraba el denegado que el resumen contaba) y
  /// las tuplas torcidas de imports viejos no se sanaban al reimportar.
  static void _normalizarDia(
    List<EventoScan> eventos,
    Evento evento,
    DateTime dia,
  ) {
    final indices = <int>[
      for (var i = 0; i < eventos.length; i++)
        if (eventos[i].evento == evento &&
            _mismoDia(eventos[i].timestamp, dia))
          i,
    ];
    if (indices.length < 2) return;

    indices
        .sort((a, b) => eventos[a].timestamp.compareTo(eventos[b].timestamp));
    for (var pos = 0; pos < indices.length; pos++) {
      final i = indices[pos];
      final esperado = pos == 0 ? ScanStatus.reserved : ScanStatus.denied;
      if (eventos[i].status == esperado) continue;
      final e = eventos[i];
      eventos[i] = EventoScan(
        evento: e.evento,
        timestamp: e.timestamp,
        puerta: e.puerta,
        status: esperado,
        origen: e.origen,
        // El canal se conserva: canonizar el estado no puede volver escaneado
        // un torpedo.
        canal: e.canal,
      );
    }
  }

  /// true si las dos listas tienen los mismos intentos (evento, hora, puerta,
  /// estado y canal) en el mismo orden.
  static bool _mismosEventos(List<EventoScan> a, List<EventoScan> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].evento != b[i].evento ||
          a[i].timestamp != b[i].timestamp ||
          (a[i].puerta ?? '') != (b[i].puerta ?? '') ||
          a[i].status != b[i].status ||
          a[i].origen != b[i].origen ||
          a[i].canal != b[i].canal) {
        return false;
      }
    }
    return true;
  }

  /// Tuplas (evento, día) que toca una lista de filas del archivo.
  static Set<(Evento, DateTime)> _tuplasDe(List<FilaImportada> filas) => {
        for (final fila in filas)
          (
            fila.evento,
            DateTime(
                fila.timestamp.year, fila.timestamp.month, fila.timestamp.day),
          ),
      };

  static bool _mismoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool _mismoSegundo(DateTime a, DateTime b) =>
      _mismoDia(a, b) &&
      a.hour == b.hour &&
      a.minute == b.minute &&
      a.second == b.second;
}
