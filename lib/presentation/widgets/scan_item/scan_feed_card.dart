import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/theme/scanner_theme.dart';
import '../../../data/services/foto_persona_service.dart';
import '../../../domain/entities/evento.dart';
import '../../../domain/entities/scan_record.dart';
import 'scan_item_constants.dart';

/// Tarjeta del escáner: ocupa todo el alto disponible y separa la identidad
/// del resultado del escaneo.
///
/// Arriba solo va la persona/solapín: nombre en una línea, foto, código, tipo
/// y área. Abajo, fijo, el resultado: estado (Denegado/Reservado), motivo y
/// fecha/hora. La esquina inferior derecha tiene un recorte para el FAB.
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
    final titulo = sinPersona ? 'Solapín ${record.code}' : nombre;
    final tipo = record.categoriaResidente == 1 ? 'Interno' : 'Externo';
    final status = intento?.status ?? record.status;
    final estado = _estado(status);
    final fecha = intento?.timestamp ?? record.ultimoEscaneo;
    final area = record.personaArea?.trim();
    final motivo = status == ScanStatus.denied
        ? _motivoDenegado(intento)
        : null;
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
                  final foto = Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _Avatar(
                        texto: sinPersona ? record.code : titulo,
                        semilla: record.code,
                        personaId: record.personaId,
                        tamano: 160,
                      ),
                    ],
                  );

                  final datos = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SeccionLabel(
                        icono: Icons.badge_outlined,
                        texto: 'SOLAPÍN',
                      ),
                      const SizedBox(height: 1),
                      Text(
                        record.code,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: ScannerTheme.inkSoft,
                        ),
                      ),
                      if (area != null && area.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        const _SeccionLabel(
                          icono: Icons.apartment,
                          texto: 'ÁREA',
                        ),
                        const SizedBox(height: 1),
                        Text(
                          area,
                          key: const ValueKey('scan_area'),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w500,
                            height: 1.25,
                            color: ScannerTheme.ink,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      _BadgeTipo(texto: tipo),
                    ],
                  );

                  // En pantallas muy angostas la foto y los datos se apilan.
                  final vertical = constraints.maxWidth < 300;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Nombre en una sola línea: si no entra, elipsis.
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
                      const SizedBox(height: 6),
                      if (vertical) ...[
                        foto,
                        const SizedBox(height: 10),
                        datos,
                      ] else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            foto,
                            const SizedBox(width: 16),
                            Expanded(child: datos),
                          ],
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          _Resultado(estado: estado, fecha: fecha, motivo: motivo),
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
        texto: 'Denegado',
        icono: Icons.block_rounded,
        fondo: ScannerTheme.dangerBg,
        borde: ScannerTheme.dangerBorder,
        color: ScannerTheme.dangerFg,
      ),
    };
  }
}

/// Pie fijo de la tarjeta: estado del escaneo, motivo y fecha/hora.
///
/// El padding derecho reserva el recorte del FAB: nada de texto queda debajo
/// del botón.
class _Resultado extends StatelessWidget {
  final ({String texto, IconData icono, Color fondo, Color borde, Color color})
  estado;
  final DateTime fecha;
  final String? motivo;

  const _Resultado({required this.estado, required this.fecha, this.motivo});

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
              Flexible(
                child: Text(
                  fechaHora,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: ScannerTheme.inkSoft,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: _BadgeEstado(estado: estado),
              ),
              if (motivo != null) ...[
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 15,
                  color: ScannerTheme.inkMuted,
                ),
                Text(
                  motivo!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: ScannerTheme.dangerFg,
                  ),
                ),
              ],
            ],
          ),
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

/// Etiqueta de sección con su ícono: SOLAPÍN, ÁREA.
class _SeccionLabel extends StatelessWidget {
  final IconData icono;
  final String texto;

  const _SeccionLabel({required this.icono, required this.texto});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 18, color: ScannerTheme.inkMuted),
        const SizedBox(width: 4),
        Text(
          texto,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
            height: 1.2,
            color: ScannerTheme.inkMuted,
          ),
        ),
      ],
    );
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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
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
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              height: 1,
              color: interno ? ScannerTheme.neutralFg : ScannerTheme.warnFg,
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
          Text(
            estado.texto,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              height: 1,
              color: estado.color,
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

/// Avatar del feed: foto de la persona (guardada offline por `personaId`) o
/// iniciales sobre un círculo pastel. El color de las iniciales sale de un
/// hash del código: estable entre escaneos.
class _Avatar extends StatefulWidget {
  final String texto;
  final String semilla;
  final String? personaId;
  final double tamano;

  const _Avatar({
    required this.texto,
    required this.semilla,
    this.personaId,
    this.tamano = 48,
  });

  static const _paletas = [
    (
      fondo: ScannerTheme.brand50,
      borde: ScannerTheme.brand100,
      color: ScannerTheme.brand700,
    ),
    (
      fondo: Color(0xFFF3E8FF),
      borde: Color(0xFFE9D5FF),
      color: Color(0xFF7E22CE),
    ),
    (
      fondo: Color(0xFFFEF9C3),
      borde: Color(0xFFFEF08A),
      color: Color(0xFFA16207),
    ),
    (
      fondo: Color(0xFFE0F2FE),
      borde: Color(0xFFBAE6FD),
      color: Color(0xFF0369A1),
    ),
  ];

  String get iniciales {
    final palabras = texto
        .replaceAll(RegExp(r'[()]'), ' ')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (palabras.isEmpty) return '?';
    if (palabras.length == 1) {
      final p = palabras.first;
      return p.length >= 2 ? p.substring(0, 2).toUpperCase() : p.toUpperCase();
    }
    return (palabras[0][0] + palabras[1][0]).toUpperCase();
  }

  @override
  State<_Avatar> createState() => _AvatarState();
}

class _AvatarState extends State<_Avatar> {
  late Future<Uint8List?> _foto = FotoPersonaService().cargarOffline(
    widget.personaId,
  );

  @override
  void didUpdateWidget(covariant _Avatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.personaId != widget.personaId) {
      _foto = FotoPersonaService().cargarOffline(widget.personaId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final iniciales = _buildIniciales();
    if (widget.personaId == null) return iniciales;

    return FutureBuilder<Uint8List?>(
      future: _foto,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null) return iniciales;
        return Container(
          width: widget.tamano,
          height: widget.tamano,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: ScannerTheme.hairline),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.memory(
            bytes,
            width: widget.tamano,
            height: widget.tamano,
            fit: BoxFit.cover,
            gaplessPlayback: true,
          ),
        );
      },
    );
  }

  Widget _buildIniciales() {
    final paleta =
        _Avatar._paletas[widget.semilla.codeUnits.fold<int>(
              0,
              (a, b) => a + b,
            ) %
            _Avatar._paletas.length];
    return Container(
      width: widget.tamano,
      height: widget.tamano,
      decoration: BoxDecoration(
        color: paleta.fondo,
        shape: BoxShape.circle,
        border: Border.all(color: paleta.borde),
      ),
      alignment: Alignment.center,
      child: Text(
        widget.iniciales,
        style: TextStyle(
          fontSize: widget.tamano * 0.3,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: paleta.color,
        ),
      ),
    );
  }
}
