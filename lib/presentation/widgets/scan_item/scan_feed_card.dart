import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/scanner_theme.dart';
import '../../../domain/entities/evento.dart';
import '../../../domain/entities/scan_record.dart';
import 'scan_avatar.dart';
import 'scan_item_constants.dart';

/// Tarjeta del escáner: ocupa todo el alto disponible.
///
/// Arriba va el nombre en una línea (aprovecha todo el ancho); debajo, siempre
/// la foto a la izquierda —lo más grande que permita el ancho— y a su derecha
/// el solapín, el badge Interno/Externo, el evento y la puerta. Al pie, fijo:
/// fecha y hora, y debajo el origen (Escaneado/Torpedo), el estado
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
    // código queda solo en el bloque de datos, junto a la foto.
    final titulo = sinPersona ? null : nombre;
    final tipo = record.categoriaResidente == 1 ? 'Interno' : 'Externo';
    final status = intento?.status ?? record.status;
    final estado = _estado(status);
    final fecha = intento?.timestamp ?? record.ultimoEscaneo;
    final motivo = status == ScanStatus.denied
        ? _motivoDenegado(intento)
        : null;
    // Evento y puerta del intento mostrado; el header es el fallback.
    final eventoMostrado = intento?.evento.displayName ?? evento?.displayName;
    final puertaMostrada = intento?.puerta ?? puerta;
    final origen = _origen(intento);
    final colorBorde = estado.color.withValues(alpha: 0.35);

    return Material(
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
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Foto lo más grande posible sin romper la fila: mitad del
                  // ancho disponible, acotada a 176 dp y respetando el ancho
                  // mínimo de la columna de datos de la derecha.
                  const gapFoto = 14.0;
                  const infoMinWidth = 132.0;
                  final fotoMax = constraints.maxWidth - gapFoto - infoMinWidth;
                  final fotoTamano = math.max(
                    0.0,
                    math.min(
                      (constraints.maxWidth * 0.5).clamp(96.0, 176.0),
                      fotoMax,
                    ),
                  );

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Nombre en una sola línea y arriba de todo: con un
                      // nombre largo se aprovecha el ancho completo.
                      if (titulo != null) ...[
                        Text(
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
                        const SizedBox(height: 10),
                      ],
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ScanAvatar(
                            texto: titulo ?? record.code,
                            semilla: record.code,
                            personaId: record.personaId,
                            tamano: fotoTamano,
                          ),
                          const SizedBox(width: gapFoto),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  record.code,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    color: ScannerTheme.inkSoft,
                                  ),
                                ),
                                // Sin persona no hay categoría: no se inventa
                                // Interno/Externo para un ingreso manual.
                                if (!sinPersona) ...[
                                  const SizedBox(height: 8),
                                  _BadgeTipo(texto: tipo),
                                ],
                                if (eventoMostrado != null) ...[
                                  const SizedBox(height: 10),
                                  _DatoContexto(
                                    icono: Icons.restaurant,
                                    texto: eventoMostrado,
                                  ),
                                ],
                                if (puertaMostrada != null) ...[
                                  const SizedBox(height: 6),
                                  _DatoContexto(
                                    icono: Icons.door_front_door,
                                    texto: 'Puerta $puertaMostrada',
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          _Resultado(
            estado: estado,
            fecha: fecha,
            motivo: motivo,
            origen: origen,
          ),
        ],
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

  /// Chip de origen del intento. Un intento importado (lista de otro equipo)
  /// se muestra como tal antes que como escaneado: es la verdad del dato. Los
  /// registros viejos sin canal se leen como escaneados.
  static ({String texto, IconData icono, Color fondo, Color borde, Color color})?
  _origen(EventoScan? intento) {
    if (intento == null) return null;
    if (intento.origen == OrigenScan.importado) {
      return (
        texto: 'Importado',
        icono: Icons.file_download_outlined,
        fondo: ScannerTheme.brand50,
        borde: ScannerTheme.brand100,
        color: ScannerTheme.brand700,
      );
    }
    if (intento.canal == CanalIngreso.manual) {
      return (
        texto: CanalIngreso.manual.displayName,
        icono: Icons.person_add_alt_1_rounded,
        fondo: ScannerTheme.warnBg,
        borde: ScannerTheme.warnBorder,
        color: ScannerTheme.warnFg,
      );
    }
    return (
      texto: CanalIngreso.escaneado.displayName,
      icono: Icons.qr_code_scanner_rounded,
      fondo: ScannerTheme.neutralBg,
      borde: const Color(0xFFE2E8F0),
      color: ScannerTheme.neutralFg,
    );
  }
}

/// Pie fijo de la tarjeta: fecha y hora en su propia fila y, debajo, el origen
/// del intento (Escaneado/Torpedo/Importado) con el estado del escaneo y su
/// motivo.
///
/// El padding derecho reserva el recorte del FAB: nada de texto queda debajo
/// del botón.
class _Resultado extends StatelessWidget {
  final ({String texto, IconData icono, Color fondo, Color borde, Color color})
  estado;
  final DateTime fecha;
  final String? motivo;

  /// Origen del intento; null cuando el registro no tiene eventos.
  final ({String texto, IconData icono, Color fondo, Color borde, Color color})?
  origen;

  const _Resultado({
    required this.estado,
    required this.fecha,
    this.motivo,
    this.origen,
  });

  @override
  Widget build(BuildContext context) {
    final fechaHora = _fechaHora(fecha);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 72, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(height: 1, color: Color(0x66E2E8F0)),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.schedule,
                size: 16,
                color: ScannerTheme.inkMuted,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  fechaHora,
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
          ),
          const SizedBox(height: 6),
          // Origen y estado con todo el ancho del pie: ninguno de los dos se
          // recorta, y si no caben en una línea el Wrap baja el segundo.
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (origen != null) _ChipOrigen(origen: origen!),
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

  /// Fecha y hora del escaneo en dd/mm/aa: "08/11/26 · 17:31".
  static String _fechaHora(DateTime fecha) {
    String dos(int n) => n.toString().padLeft(2, '0');
    return '${dos(fecha.day)}/${dos(fecha.month)}/${dos(fecha.year % 100)} '
        '· ${dos(fecha.hour)}:${dos(fecha.minute)}';
  }
}

class _BadgeTipo extends StatelessWidget {
  final String texto;

  const _BadgeTipo({required this.texto});

  @override
  Widget build(BuildContext context) {
    final interno = texto == 'Interno';
    return Container(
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

/// Chip del origen del intento: Escaneado, Torpedo o Importado. El estado
/// manda la jerarquía; este chip explica cómo entró el pase.
class _ChipOrigen extends StatelessWidget {
  final ({String texto, IconData icono, Color fondo, Color borde, Color color})
  origen;

  const _ChipOrigen({required this.origen});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: origen.fondo,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: origen.borde),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(origen.icono, size: 15, color: origen.color),
          const SizedBox(width: 4),
          Text(
            origen.texto,
            maxLines: 1,
            style: TextStyle(
              color: origen.color,
              fontSize: ScanItemConstants.badgeFontSize,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ],
      ),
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

/// Línea de contexto de la tarjeta: evento y puerta debajo del badge
/// Interno/Externo. Ocupa todo el ancho de la columna de datos, así el bloque
/// llega hasta el margen interno de la tarjeta.
class _DatoContexto extends StatelessWidget {
  final IconData icono;
  final String texto;

  const _DatoContexto({required this.icono, required this.texto});

  @override
  Widget build(BuildContext context) {
    return Row(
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
