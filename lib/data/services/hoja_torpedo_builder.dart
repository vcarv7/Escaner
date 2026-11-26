import '../../core/utils/edad_utils.dart';
import '../../core/utils/puerta_utils.dart';
import '../../domain/entities/evento.dart';
import '../../domain/entities/hoja_torpedo.dart';
import '../../domain/entities/scan_record.dart';

/// Construye las hojas del "Modelo de Torpedos y Autorizos".
///
/// Reglas acordadas con el negocio:
/// - Solo accesos REALES: los intentos `reserved`. Un denegado (inactivo, fuera
///   de plan, duplicado) no es un acceso, y la plantilla no tiene columna para
///   distinguirlo.
/// - Un acceso por persona, evento y día: se queda el `reserved` más temprano.
///   Cubre el duplicado (el segundo intento del día ya es `denied`) y el
///   cruzado (la misma persona en dos puertas del mismo evento): comió una vez.
///   Eventos distintos del mismo día son filas distintas, porque son accesos
///   distintos.
/// - Una hoja por (día, evento, puerta): la cabecera de la plantilla tiene un
///   solo FECHA / EVENTO / PUERTA.
class HojaTorpedoBuilder {
  const HojaTorpedoBuilder._();

  /// Nombres del nomenclador que tienen columna propia. Se comparan en
  /// minúsculas: producción los sirve así ("visitante") y el seed de QA los
  /// crea capitalizados ("Visitante").
  static const String _visitante = 'visitante';
  static const String _estudiante = 'estudiante';
  static const String _familiar = 'familiar';

  /// Edad a partir de la cual un familiar deja de ser "Niñ". Es la misma que
  /// usa el backend (`EDAD_ADULTO` en `persona_edad.py`).
  static const int edadAdulto = 18;

  /// Categoría de la hoja para una persona.
  ///
  /// [categoriaNombre] es el NOMBRE del nomenclador, no el id: los ids los
  /// edita el admin y no se pueden hardcodear. [categoriaResidente] solo decide
  /// cuando la categoría no tiene columna propia; `null` cuenta como externo,
  /// igual que en el parte diario del backend.
  static TipoCategoria clasificar({
    required String? categoriaNombre,
    required int? categoriaResidente,
    required String? ci,
    required DateTime fecha,
  }) {
    switch ((categoriaNombre ?? '').trim().toLowerCase()) {
      case _visitante:
        return TipoCategoria.visitante;
      case _estudiante:
        return TipoCategoria.estudiante;
      case _familiar:
        final edad = EdadUtils.edadDesdeCi(ci, hoy: fecha);
        if (edad != null && edad < edadAdulto) return TipoCategoria.nino;
        return TipoCategoria.familiar;
      default:
        // Directivo, evaluador, eventual, profesor, extranjero, postgrado,
        // tercerizado, trabajador, servicios y Torpedo: trabajador por
        // residencia. Es la regla del parte diario del backend.
        return categoriaResidente == 1
            ? TipoCategoria.trabajadorInterno
            : TipoCategoria.trabajadorExterno;
    }
  }

  /// Hojas del reporte, ordenadas por fecha, evento y puerta.
  ///
  /// [categoriaNombreDe] resuelve el nombre de la categoría de una persona por
  /// su id (`ScanRecord.personaId`). Devuelve `null` si la persona no está en
  /// el catálogo; en ese caso la fila se clasifica por residencia.
  static List<HojaTorpedo> build({
    required List<ScanRecord> records,
    required String? Function(String? personaId) categoriaNombreDe,
  }) {
    final intentos = <_Intento>[];
    for (final record in records) {
      // Las tarjetas de alimentación se escanean y se reportan, pero la
      // plantilla oficial del Sistema Integrado de Alimentación no tiene
      // columna para el tipo de credencial: meterlas acá imprimiría el número
      // de tarjeta como NOMBRE y como "No. Solapín", y la clasificaría como
      // T.Ext sumándola al total de autorizados. Hasta que se defina su lugar
      // en el modelo, quedan fuera del PDF (en el Excel sí se listan).
      if (record.esTarjeta) continue;
      for (final intento in record.eventos) {
        if (intento.status != ScanStatus.reserved) continue;
        intentos.add(_Intento(record, intento));
      }
    }
    // Ascendente: el primero de cada clave es el acceso que vale.
    intentos.sort((a, b) => a.intento.timestamp.compareTo(b.intento.timestamp));

    final grupos = <String, _Grupo>{};
    final vistos = <String>{};
    for (final item in intentos) {
      final fecha = _dia(item.intento.timestamp);
      final evento = item.intento.evento;
      final clavePersona = '${item.record.clavePersona}|'
          '${evento.name}|${fecha.toIso8601String()}';
      if (!vistos.add(clavePersona)) continue;

      final puerta = (item.intento.puerta ?? '').trim();
      final claveHoja = '${fecha.toIso8601String()}|${evento.name}|$puerta';
      grupos
          .putIfAbsent(claveHoja, () => _Grupo(fecha, evento, puerta))
          .items
          .add(item);
    }

    final ordenados = grupos.values.toList()
      ..sort((a, b) {
        final porFecha = a.fecha.compareTo(b.fecha);
        if (porFecha != 0) return porFecha;
        final porEvento = a.evento.index.compareTo(b.evento.index);
        if (porEvento != 0) return porEvento;
        return a.puerta.compareTo(b.puerta);
      });

    return [
      for (final grupo in ordenados)
        HojaTorpedo(
          complejo: PuertaUtils.complejoYComedor(grupo.puerta).$1,
          comedor: PuertaUtils.complejoYComedor(grupo.puerta).$2,
          fecha: grupo.fecha,
          evento: grupo.evento,
          puerta: grupo.puerta,
          filas: [
            for (final item in grupo.items) _fila(item, categoriaNombreDe),
          ],
        ),
    ];
  }

  static FilaTorpedo _fila(
    _Intento item,
    String? Function(String? personaId) categoriaNombreDe,
  ) {
    final record = item.record;
    final solapin = record.credencialVisible;
    final nombre = (record.personaNombre ?? '').trim();
    final motivo = (item.intento.motivo ?? '').trim();

    return FilaTorpedo(
      // Sin persona en el catálogo (ingreso manual de un código desconocido)
      // la hoja muestra solo el solapín, igual que la tarjeta.
      nombre: nombre.isNotEmpty ? nombre : (solapin ?? ''),
      solapin: solapin,
      motivo: motivo.isEmpty ? null : motivo,
      area: (record.personaArea ?? '').trim(),
      categoria: clasificar(
        categoriaNombre: categoriaNombreDe(record.personaId),
        categoriaResidente: record.categoriaResidente,
        ci: record.personaCi,
        fecha: _dia(item.intento.timestamp),
      ),
    );
  }

  /// Identidad de la persona para deduplicar: la resuelve el propio registro
  /// ([ScanRecord.clavePersona]) para que la pantalla y el PDF agrupen igual.
  static DateTime _dia(DateTime valor) =>
      DateTime(valor.year, valor.month, valor.day);
}

class _Intento {
  final ScanRecord record;
  final EventoScan intento;

  const _Intento(this.record, this.intento);
}

class _Grupo {
  final DateTime fecha;
  final Evento evento;
  final String puerta;
  final List<_Intento> items = [];

  _Grupo(this.fecha, this.evento, this.puerta);
}
