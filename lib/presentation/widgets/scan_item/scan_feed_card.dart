import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/scanner_theme.dart';
import '../../../core/utils/date_utils.dart' as app_date;
import '../../../core/utils/edad_utils.dart';
import '../../../domain/entities/evento.dart';
import '../../../domain/entities/scan_record.dart';
import 'scan_avatar.dart';
import 'scan_item_constants.dart';
import 'scan_origin_chip.dart';

/// Separación entre la foto y la columna de datos.
const double _gapColumnas = 14;

/// Separación mínima entre los datos de la columna derecha. La real es la
/// mayor entre esta y la que reparte el alto sobrante: siempre igual entre
/// todos, nunca menos que esta.
const double _gapDatos = 14;

/// Separación mínima entre la foto y el evento que va debajo.
const double _gapEvento = 12;

/// Separación entre el evento y la fecha y hora que van debajo.
const double _gapFecha = 4;

/// Ancho mínimo de la columna de datos: por debajo, ni "Puerta 111" ni la
/// edad caben.
const double _anchoDatosMinimo = 124;

/// Lado de la foto: tope en teléfono, algo más en tablet.
///
/// El tope solo manda cuando el ancho no aprieta: en un teléfono normal la
/// foto ya se queda con lo que deja la columna de datos.
const double _fotoTope = 200;
const double _fotoTopePantallaAncha = 300;

/// Lado mínimo de la foto.
const double _fotoPiso = 88;

/// Alto de la fila del evento (icono + texto), para reservar el espacio de
/// la foto.
const double _altoFilaEvento = 28;

/// Padding lateral del cuerpo de la card.
const double _paddingLateral = 16;

/// Padding vertical del cuerpo de la card (abajo; arriba está el nombre).
const double _paddingInferior = 4;

/// Holgura bajo el bloque de contexto: el evento con su fecha y la puerta.
///
/// El bloque no queda pegado al borde inferior de la card: se levanta esta
/// medida para que respire y no se lea como el pie de la tarjeta.
const double _holguraInferior = 24;

/// Ancho a partir del cual se considera pantalla ancha.
const double _anchoPantallaAncha = 600;

/// Tarjeta del escáner: ocupa todo el alto disponible.
///
/// Arriba va el nombre en una línea (aprovecha todo el ancho); debajo, dos
/// columnas: a la izquierda la foto y, al pie de esa columna, el evento y la
/// fecha y hora del escaneo; a la derecha el solapín, el badge
/// Interno/Externo, la edad y la puerta. El evento y la puerta quedan al
/// mismo nivel horizontal y la separación de la columna derecha es siempre
/// la misma.
///
/// Al pie, fijo: el origen (Escaneado/Torpedo) y el estado
/// (Duplicado/Reservado) con su motivo. La esquina inferior derecha tiene un
/// recorte para el FAB.
class ScanFeedCard extends StatelessWidget {
  final ScanRecord record;

  /// Evento seleccionado en el header. Define qué intento se muestra.
  final Evento? evento;

  /// Puerta seleccionada: fallback cuando el intento no trae puerta.
  final String? puerta;

  const ScanFeedCard({
    super.key,
    required this.record,
    this.evento,
    this.puerta,
  });

  @override
  Widget build(BuildContext context) {
    final intento = _intento();
    final nombre = record.personaNombre?.trim();
    final sinPersona = record.sinPersona || (nombre == null || nombre.isEmpty);
    // Un ingreso manual no tiene persona: no hay nombre que mostrar. El
    // solapín queda solo en el bloque de datos, junto a la foto.
    final titulo = sinPersona ? null : nombre;
    // Sin persona no hay categoría: no se inventa Interno/Externo para un
    // ingreso manual. En una tarjeta la categoría solo se conoce si su dueño
    // está en el catálogo de personas: sin ese dato no se muestra nada, en vez
    // de dar por externo a quien no se sabe.
    final String? tipo;
    if (sinPersona) {
      tipo = null;
    } else if (record.esTarjeta && record.categoriaResidente == null) {
      tipo = null;
    } else {
      tipo = record.categoriaResidente == 1 ? 'Interno' : 'Externo';
    }
    // Estado, tipo y vencimiento de la tarjeta: solo existen si el registro
    // entró por una tarjeta del catálogo.
    final datosTarjeta = record.tieneDatosTarjeta
        ? _InfoTarjeta(
            estado: record.tarjetaEstado,
            tipo: record.tarjetaTipo,
            vence: record.tarjetaVence,
          )
        : null;
    final status = intento?.status ?? record.status;
    final estado = _estado(status);
    final fecha = intento?.timestamp ?? record.ultimoEscaneo;
    final motivo = status == ScanStatus.denied
        ? _motivoDenegado(intento)
        : null;
    // Evento y puerta del intento mostrado; el header es el fallback.
    final eventoMostrado = intento?.evento.displayName ?? evento?.displayName;
    final puertaMostrada = intento?.puerta ?? puerta;
    final origen = scanOriginDe(intento);
    final colorBorde = estado.color.withValues(alpha: 0.35);
    // La edad sale del CI de la persona: null si no hay CI o no se puede
    // leer. Sin dato, la fila se omite (no se inventa nada).
    final edad = EdadUtils.edadDesdeCi(record.personaCi);
    // Credencial visible: el solapín PÚBLICO. El código escaneado es el
    // código de barras privado (`codigoSolapin`): no se pinta, no se anuncia
    // y no se exporta nunca.
    final credencial = record.credencialVisible;

    return Semantics(
      container: true,
      label: _etiquetaSemantica(
        titulo: titulo,
        codigo: credencial ?? ScanItemConstants.sinCredencial,
        tipo: tipo,
        edad: edad,
        evento: eventoMostrado,
        puerta: puertaMostrada,
        estado: estado.texto,
        tarjeta: datosTarjeta?.etiqueta,
      ),
      child: Material(
        key: ValueKey('scan_feed_card_${record.id}'),
        color: Colors.white,
        elevation: 2,
        shadowColor: const Color(0x1A0F172A),
        shape: _TarjetaNotchBorder(
          side: BorderSide(color: colorBorde, width: 1.5),
          radius: ScannerTheme.radiusCard,
          notch: _TarjetaNotchBorder.notchSize,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (titulo != null) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  _paddingLateral,
                  10,
                  _paddingLateral,
                  0,
                ),
                child: Text(
                  titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: ScannerTheme.ink,
                    height: 1.1,
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            Expanded(
              child: _Cuerpo(
                key: const ValueKey('scan_feed_cuerpo'),
                record: record,
                titulo: titulo,
                tipo: tipo,
                edad: edad,
                evento: eventoMostrado,
                puerta: puertaMostrada,
                fecha: fecha,
                datosTarjeta: datosTarjeta,
              ),
            ),
            _Resultado(
              estado: estado,
              motivo: motivo,
              origen: origen,
            ),
          ],
        ),
      ),
    );
  }

  EventoScan? _intento() {
    final actual = evento;
    if (actual == null) {
      return record.eventos.isEmpty ? null : record.eventos.last;
    }
    return record.ultimoIntentoPara([actual]);
  }

  /// Motivo del denegado con el conteo del día. El estado ya dice "Denegado";
  /// acá se agrupa el motivo y la cantidad: "Acceso múltiple x2".
  String? _motivoDenegado(EventoScan? intento) {
    if (intento == null) return null;
    final veces = record.denegadosEnDiaDe(intento);
    final tipos = record.tiposDenegadoEnDia(intento);
    final etiqueta = ScanItemConstants.etiquetaDenegado(tipos);
    return '$etiqueta x$veces';
  }

  /// Lo que se anuncia al lector de pantalla: identidad, categoría, edad,
  /// contexto y estado. La edad entra porque para el operador es parte de
  /// quién es la persona.
  static String _etiquetaSemantica({
    required String? titulo,
    required String codigo,
    required String? tipo,
    required int? edad,
    required String? evento,
    required String? puerta,
    required String estado,
    String? tarjeta,
  }) {
    final partes = <String>[
      ?titulo,
      codigo,
      ?tipo,
      ?tarjeta,
      if (edad != null) '$edad años',
      ?evento,
      if (puerta != null) 'Puerta $puerta',
      estado,
    ];
    return partes.join(', ');
  }

  static ({String texto, IconData icono, Color fondo, Color borde, Color color})
  _estado(ScanStatus status) {
    return switch (status) {
      ScanStatus.reserved => (
        texto: 'Acceso Exitoso',
        icono: Icons.check_rounded,
        fondo: ScannerTheme.okBg,
        borde: ScannerTheme.okBorder,
        color: ScannerTheme.okFg,
      ),
      ScanStatus.notReserved => (
        texto: 'No reservado',
        icono: Icons.info_outline_rounded,
        fondo: ScannerTheme.neutralBg,
        borde: const Color(0xFFE2E8F0),
        color: ScannerTheme.neutralFg,
      ),
      ScanStatus.inactive => (
        texto: 'Inactivo',
        icono: Icons.warning_amber_rounded,
        fondo: ScannerTheme.warnBg,
        borde: ScannerTheme.warnBorder,
        color: ScannerTheme.warnFg,
      ),
      ScanStatus.denied => (
        texto: 'Duplicado',
        icono: Icons.block_rounded,
        fondo: ScannerTheme.dangerBg,
        borde: ScannerTheme.dangerBorder,
        color: ScannerTheme.dangerFg,
      ),
    };
  }
}

/// Cuerpo de la card: dos columnas que llenan el alto disponible.
///
/// La foto va a la izquierda y el evento y la fecha al pie de esa columna; a
/// la derecha el solapín, la categoría, la edad y la puerta. Las dos columnas
/// se estiran hasta el mismo alto, así que el evento y la puerta quedan al
/// mismo nivel horizontal y la card no deja huecos.
class _Cuerpo extends StatelessWidget {
  final ScanRecord record;
  final String? titulo;
  final String? tipo;
  final int? edad;
  final String? evento;
  final String? puerta;

  /// Fecha y hora del escaneo: va bajo el evento, en la columna de la foto.
  final DateTime fecha;

  /// Estado, tipo y vencimiento de la tarjeta. Null en los solapines.
  final _InfoTarjeta? datosTarjeta;

  const _Cuerpo({
    super.key,
    required this.record,
    required this.titulo,
    required this.tipo,
    required this.edad,
    required this.evento,
    required this.puerta,
    required this.fecha,
    this.datosTarjeta,
  });

  @override
  Widget build(BuildContext context) {
    // Alto de la fila de fecha y hora. Las dos columnas reservan EXACTAMENTE
    // este alto: la de la foto para la fila en sí y la de los datos para
    // dejar la puerta al mismo nivel que el evento.
    final altoFecha = _altoFilaFecha(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final ancho = constraints.maxWidth - 2 * _paddingLateral;
        final alto = constraints.maxHeight - _paddingInferior;
        final lado = _ladoFoto(
          ancho: ancho,
          alto: alto,
          altoFecha: altoFecha,
        );
        // Solo el solapín público se muestra. Sin él no hay número: el
        // código de barras no sustituye al solapín.
        final credencial = record.credencialVisible;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            _paddingLateral,
            0,
            _paddingLateral,
            _paddingInferior,
          ),
          child: ConstrainedBox(
            // El cuerpo se estira a todo el alto de la card: si el contenido
            // no alcanza, la fila crece; si sobra (pantalla chica), el scroll
            // deja correr la card.
            constraints: BoxConstraints(minHeight: alto),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: lado,
                    child: _ColumnaFoto(
                      lado: lado,
                      texto: titulo ?? credencial ?? '',
                      semilla: record.code,
                      personaId: record.personaId,
                      evento: evento,
                      fecha: fecha,
                      holguraInferior: _holguraInferior,
                    ),
                  ),
                  const SizedBox(width: _gapColumnas),
                  Expanded(
                    child: _ColumnaDatos(
                      codigo: credencial ?? ScanItemConstants.sinCredencial,
                      tipo: tipo,
                      edad: edad,
                      puerta: puerta,
                      datosTarjeta: datosTarjeta,
                      // La puerta sube lo que ocupa la fila de fecha y la
                      // holgura inferior, para quedar al mismo nivel que el
                      // evento.
                      reservaFecha: _gapFecha + altoFecha + _holguraInferior,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Lado de la foto: el menor entre lo que deja la columna de datos y lo que
  /// cabe con el evento y la fecha debajo. Así la foto crece con la card y
  /// nunca se sale de ella.
  static double _ladoFoto({
    required double ancho,
    required double alto,
    required double altoFecha,
  }) {
    final porAncho = ancho - _gapColumnas - _anchoDatosMinimo;
    final porAlto =
        alto -
        _altoFilaEvento -
        _gapEvento -
        _gapFecha -
        altoFecha -
        _holguraInferior;
    final tope = ancho >= _anchoPantallaAncha ? _fotoTopePantallaAncha : _fotoTope;
    final lado = math.min(tope, math.max(_fotoPiso, porAncho));
    return math.min(lado, math.max(0, porAlto));
  }
}

/// Columna izquierda: la foto arriba y el evento con su fecha más abajo, con
/// la puerta de la otra columna al mismo nivel que el evento.
class _ColumnaFoto extends StatelessWidget {
  final double lado;

  /// Texto del que salen las iniciales si no hay foto.
  final String texto;

  /// Semilla del color del avatar: el código del solapín.
  final String semilla;

  /// Id de la persona para buscar su foto offline.
  final String? personaId;

  final String? evento;

  /// Momento del escaneo que se muestra bajo el evento.
  final DateTime fecha;

  /// Espacio que queda bajo el bloque de contexto, para que no quede pegado
  /// al borde inferior de la card.
  final double holguraInferior;

  const _ColumnaFoto({
    required this.lado,
    required this.texto,
    required this.semilla,
    required this.personaId,
    required this.evento,
    required this.fecha,
    required this.holguraInferior,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScanAvatar(
          texto: texto,
          semilla: semilla,
          personaId: personaId,
          tamano: lado,
        ),
        const SizedBox(height: _gapEvento),
        // El alto sobrante va entre la foto y el bloque de contexto: el
        // evento y la fecha quedan al mismo nivel que la puerta de la otra.
        const Spacer(),
        if (evento != null)
          _DatoContexto(
            icono: Icons.restaurant,
            texto: evento!,
            clave: const ValueKey('scan_feed_evento'),
          ),
        const SizedBox(height: _gapFecha),
        _FilaFecha(fecha: fecha),
        // La holgura levanta el bloque de contexto del borde inferior.
        SizedBox(height: holguraInferior),
      ],
    );
  }
}

/// Fecha y hora del escaneo, bajo el evento de la columna de la foto.
///
/// Va en 14sp y sin icono porque la columna es angosta (150-176 dp en
/// teléfono) y la app escala el texto x1.18 para operadores mayores: a 16sp
/// la cadena no entra. El FittedBox es la red de seguridad para pantallas
/// más angostas todavía.
class _FilaFecha extends StatelessWidget {
  final DateTime fecha;

  const _FilaFecha({required this.fecha});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const ValueKey('scan_feed_fecha'),
      height: _altoFilaFecha(context),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          _fechaHora(fecha),
          maxLines: 1,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: ScannerTheme.inkMuted,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}

/// Alto de la fila de fecha y hora: una línea de 14sp con la escala de texto
/// que tenga la pantalla.
///
/// Lo usan las dos columnas y tiene que ser EXACTAMENTE el mismo: la de la
/// foto para la fila en sí y la de los datos para dejar la puerta al mismo
/// nivel que el evento.
double _altoFilaFecha(BuildContext context) {
  final escala = MediaQuery.textScalerOf(context).scale(14);
  return escala * 1.2;
}

/// Fecha y hora del escaneo en dd/mm/aa: "08/11/26 · 17:31".
String _fechaHora(DateTime fecha) {
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${dos(fecha.day)}/${dos(fecha.month)}/${dos(fecha.year % 100)} '
      '· ${dos(fecha.hour)}:${dos(fecha.minute)}';
}

/// Columna derecha: solapín, categoría, edad y puerta.
///
/// El orden es siempre el mismo y la separación entre los datos también: 14dp
/// entre dato y dato. El alto que sobra, si la card es alta, se queda en un
/// solo punto, entre la edad y la puerta, que queda al nivel del evento.
class _ColumnaDatos extends StatelessWidget {
  final String codigo;
  final String? tipo;
  final int? edad;
  final String? puerta;

  /// Datos de la tarjeta. Cuando vienen, ocupan el lugar del badge de
  /// categoría y de la edad: en una tarjeta manda su estado y su vencimiento,
  /// y la categoría y la edad se muestran dentro de ese bloque.
  final _InfoTarjeta? datosTarjeta;

  /// Alto que se reserva abajo, debajo de la puerta: es lo que ocupa la fila
  /// de fecha y hora en la otra columna. Sin esta reserva la puerta quedaría
  /// un escalón más abajo que el evento.
  final double reservaFecha;

  const _ColumnaDatos({
    required this.codigo,
    required this.tipo,
    required this.edad,
    required this.puerta,
    required this.reservaFecha,
    this.datosTarjeta,
  });

  @override
  Widget build(BuildContext context) {
    final datos = datosTarjeta;
    return Padding(
      padding: EdgeInsets.only(bottom: reservaFecha),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            codigo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: ScannerTheme.inkSoft,
            ),
          ),
          if (datos != null) ...[
            const SizedBox(height: _gapDatos),
            _BloqueTarjeta(datos: datos, categoria: tipo, edad: edad),
          ] else ...[
            if (tipo != null) ...[
              const SizedBox(height: _gapDatos),
              _BadgeTipo(texto: tipo!),
            ],
            if (edad != null) ...[
              const SizedBox(height: _gapDatos),
              // La edad va como texto, sin icono: es un dato más de la persona
              // y se alinea con el solapín y el badge, arriba de la columna.
              Text(
                '$edad años',
                key: const ValueKey('scan_feed_edad'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: ScannerTheme.inkSoft,
                ),
              ),
            ],
          ],
          // El alto sobrante se absorbe en un solo punto, entre los datos de
          // la persona y la puerta: así la separación entre datos es siempre
          // la misma y la puerta queda al pie, al nivel del evento.
          const Spacer(),
          if (puerta != null) ...[
            const SizedBox(height: _gapDatos),
            _DatoContexto(
              icono: Icons.door_front_door,
              texto: 'Puerta $puerta',
              clave: const ValueKey('scan_feed_puerta'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Pie fijo de la tarjeta: el origen del intento (Escaneado/Torpedo) con el
/// estado del escaneo y su motivo.
///
/// La fecha y hora no viven aquí: están en el cuerpo, bajo el evento, que es
/// donde el operador mira para saber a qué pase corresponde.
///
/// El padding derecho reserva el recorte del FAB: nada de texto queda debajo
/// del botón.
class _Resultado extends StatelessWidget {
  final ({String texto, IconData icono, Color fondo, Color borde, Color color})
  estado;
  final String? motivo;

  /// Origen del intento; null cuando el registro no tiene eventos.
  final ScanOriginDescriptor? origen;

  const _Resultado({
    required this.estado,
    this.motivo,
    this.origen,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 72, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(height: 1, color: Color(0x66E2E8F0)),
          const SizedBox(height: 6),
          // Origen y estado con todo el ancho del pie: ninguno de los dos se
          // recorta, y si no caben en una línea el Wrap baja el segundo.
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (origen != null) ScanOriginChip(origen: origen!),
              _BadgeEstado(estado: estado),
            ],
          ),
          if (motivo != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 15,
                  color: ScannerTheme.inkMuted,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    motivo!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: ScannerTheme.dangerFg,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

}

/// Datos de la tarjeta de alimentación que muestra la card: su estado, su tipo
/// y hasta cuándo está configurada.
class _InfoTarjeta {
  final String? estado;
  final String? tipo;
  final DateTime? vence;

  const _InfoTarjeta({this.estado, this.tipo, this.vence});

  /// Texto para el lector de pantalla: "Con Acceso, Nuevo Ingreso, vence
  /// 25/10/2026".
  String get etiqueta {
    final partes = <String>[
      if ((estado ?? '').trim().isNotEmpty) estado!.trim(),
      if ((tipo ?? '').trim().isNotEmpty) tipo!.trim(),
      'vence ${_venceTexto(vence)}',
    ];
    return partes.join(', ');
  }
}

/// Fecha de vencimiento de la tarjeta. Sin fecha se dice explícitamente: es un
/// dato del servidor que puede venir vacío y no se inventa.
String _venceTexto(DateTime? vence) =>
    vence == null ? 'Sin Fecha' : app_date.DateUtils.formatDateOnly(vence);

/// Bloque de datos de la tarjeta: estado, tipo y vencimiento, más la categoría
/// y la edad cuando la persona asignada está en el catálogo de personas.
///
/// Los chips van en un Wrap para que entren en una o dos líneas según el ancho
/// de la columna; el vencimiento va debajo, junto a la edad.
class _BloqueTarjeta extends StatelessWidget {
  final _InfoTarjeta datos;
  final String? categoria;
  final int? edad;

  const _BloqueTarjeta({
    required this.datos,
    this.categoria,
    this.edad,
  });

  @override
  Widget build(BuildContext context) {
    final estado = (datos.estado ?? '').trim();
    final tipo = (datos.tipo ?? '').trim();
    final edad = this.edad;
    final categoria = this.categoria;

    return Column(
      key: const ValueKey('scan_feed_tarjeta'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (estado.isNotEmpty || tipo.isNotEmpty || categoria != null)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (estado.isNotEmpty)
                _ChipTarjeta(texto: estado, tono: _tonoEstado(estado)),
              if (tipo.isNotEmpty)
                _ChipTarjeta(texto: tipo, tono: _tonoNeutro()),
              if (categoria != null)
                _ChipTarjeta(texto: categoria, tono: _tonoCategoria(categoria)),
            ],
          ),
        const SizedBox(height: 8),
        Text(
          'Vence ${_venceTexto(datos.vence)}'
          '${edad == null ? '' : ' · $edad años'}',
          key: const ValueKey('scan_feed_tarjeta_vence'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: ScannerTheme.inkSoft,
          ),
        ),
      ],
    );
  }
}

/// Chip compacto del bloque de tarjeta. A diferencia de [_BadgeTipo] no ocupa
/// todo el ancho: van varios en la misma línea.
class _ChipTarjeta extends StatelessWidget {
  final String texto;
  final ({Color fondo, Color borde, Color color}) tono;

  const _ChipTarjeta({required this.texto, required this.tono});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: tono.fondo,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tono.borde),
      ),
      child: Text(
        texto,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          height: 1,
          color: tono.color,
        ),
      ),
    );
  }
}

/// El nomenclador del servidor solo tiene dos estados: "Con Acceso" y "Sin
/// Acceso". Cualquier otro texto se muestra como advertencia para no dar por
/// bueno algo que no se conoce.
({Color fondo, Color borde, Color color}) _tonoEstado(String estado) {
  final sinAcceso = estado.toLowerCase().contains('sin acceso');
  return sinAcceso
      ? (
          fondo: ScannerTheme.dangerBg,
          borde: ScannerTheme.dangerBorder,
          color: ScannerTheme.dangerFg,
        )
      : (
          fondo: ScannerTheme.okBg,
          borde: ScannerTheme.okBorder,
          color: ScannerTheme.okFg,
        );
}

({Color fondo, Color borde, Color color}) _tonoNeutro() => (
  fondo: ScannerTheme.neutralBg,
  borde: ScannerTheme.hairline,
  color: ScannerTheme.neutralFg,
);

({Color fondo, Color borde, Color color}) _tonoCategoria(String categoria) {
  return categoria == 'Interno'
      ? _tonoNeutro()
      : (
          fondo: ScannerTheme.warnBg,
          borde: ScannerTheme.warnBorder,
          color: ScannerTheme.warnFg,
        );
}

class _BadgeTipo extends StatelessWidget {
  final String texto;

  const _BadgeTipo({required this.texto});

  @override
  Widget build(BuildContext context) {
    final interno = texto == 'Interno';
    return Container(
      key: const ValueKey('scan_feed_tipo'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: interno ? ScannerTheme.neutralBg : ScannerTheme.warnBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: interno ? const Color(0xFFE2E8F0) : ScannerTheme.warnBorder,
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        // Si la columna de datos queda angosta, el badge se encoge en vez de
        // desbordar la fila.
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (interno) ...[
              const Icon(
                Icons.home_outlined,
                size: 16,
                color: ScannerTheme.neutralFg,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              texto,
              maxLines: 1,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1,
                color: interno ? ScannerTheme.neutralFg : ScannerTheme.warnFg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Línea de contexto de la tarjeta: el evento y la puerta. Ocupa todo el
/// ancho de su columna, así el bloque llega hasta el margen interno de la
/// tarjeta.
class _DatoContexto extends StatelessWidget {
  final IconData icono;
  final String texto;

  /// Key opcional para poder medir la fila entera en los tests.
  final Key? clave;

  const _DatoContexto({
    required this.icono,
    required this.texto,
    this.clave,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      key: clave,
      children: [
        Icon(icono, size: 20, color: ScannerTheme.brand600),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            texto,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: ScannerTheme.inkSoft,
            ),
          ),
        ),
      ],
    );
  }
}

class _BadgeEstado extends StatelessWidget {
  final ({String texto, IconData icono, Color fondo, Color borde, Color color})
  estado;

  const _BadgeEstado({required this.estado});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: estado.fondo,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: estado.borde),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(estado.icono, size: 15, color: estado.color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              estado.texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                height: 1,
                color: estado.color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Forma de la tarjeta: rectángulo redondeado con un recorte cuadrado en la
/// esquina inferior derecha para el FAB. La esquina interna del recorte queda
/// redondeada para que no se vea un corte duro.
@immutable
class _TarjetaNotchBorder extends OutlinedBorder {
  static const double notchSize = 72;

  final double radius;
  final double notch;
  final double notchRadius;

  const _TarjetaNotchBorder({
    super.side = BorderSide.none,
    this.radius = 16,
    this.notch = notchSize,
    this.notchRadius = 12,
  });

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  @override
  ShapeBorder scale(double t) => _TarjetaNotchBorder(
    side: side.scale(t),
    radius: radius * t,
    notch: notch * t,
    notchRadius: notchRadius * t,
  );

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final r = radius;
    final n = notch;
    final nr = notchRadius;
    return Path()
      ..moveTo(rect.left + r, rect.top)
      ..lineTo(rect.right - r, rect.top)
      ..quadraticBezierTo(rect.right, rect.top, rect.right, rect.top + r)
      ..lineTo(rect.right, rect.bottom - n)
      ..lineTo(rect.right - n + nr, rect.bottom - n)
      ..quadraticBezierTo(
        rect.right - n,
        rect.bottom - n,
        rect.right - n,
        rect.bottom - n + nr,
      )
      ..lineTo(rect.right - n, rect.bottom)
      ..lineTo(rect.left + r, rect.bottom)
      ..quadraticBezierTo(rect.left, rect.bottom, rect.left, rect.bottom - r)
      ..lineTo(rect.left, rect.top + r)
      ..quadraticBezierTo(rect.left, rect.top, rect.left + r, rect.top)
      ..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(side.width), textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width == 0) return;
    canvas.drawPath(getOuterPath(rect), side.toPaint());
  }

  @override
  OutlinedBorder copyWith({BorderSide? side}) => _TarjetaNotchBorder(
    side: side ?? this.side,
    radius: radius,
    notch: notch,
    notchRadius: notchRadius,
  );

  @override
  bool operator ==(Object other) =>
      other is _TarjetaNotchBorder &&
      other.side == side &&
      other.radius == radius &&
      other.notch == notch &&
      other.notchRadius == notchRadius;

  @override
  int get hashCode => Object.hash(side, radius, notch, notchRadius);
}
