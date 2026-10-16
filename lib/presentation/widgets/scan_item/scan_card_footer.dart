import 'package:flutter/material.dart';
import '../../../domain/entities/evento.dart';
import '../../../domain/entities/scan_record.dart';
import 'scan_item_constants.dart';

/// Pie de la tarjeta: fecha del escaneo de referencia y badge de estado.
///
/// En denegado, el badge lleva cuántas veces se denegó el evento de
/// referencia ese día (sin contar el primer pase válido): ×1 en el primero.
class ScanCardFooter extends StatelessWidget {
  final ScanRecord record;
  final ScanStatus statusMostrado;
  final EventoScan? ref;
  final List<Evento> eventosFiltrados;

  const ScanCardFooter({
    super.key,
    required this.record,
    required this.statusMostrado,
    required this.ref,
    required this.eventosFiltrados,
  });

  @override
  Widget build(BuildContext context) {
    // Wrap y no Row: con el tipo combinado ("Acceso múltiple y cruzado") el
    // badge puede no caber junto a la fecha en pantallas angostas; así baja
    // a la línea siguiente en vez de desbordar.
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 4,
      children: [
        Text(
          // La fecha es la del escaneo de referencia (el que matchea el
          // filtro); sin él, la última actividad del registro.
          ScanItemConstants.formatDate(ref?.timestamp ?? record.ultimoEscaneo),
          style: const TextStyle(fontSize: ScanItemConstants.infoFontSize),
        ),
        _buildStatusBadge(statusMostrado, ref),
      ],
    );
  }

  Widget _buildStatusBadge(ScanStatus statusMostrado, EventoScan? ref) {
    if (statusMostrado == ScanStatus.notReserved ||
        statusMostrado == ScanStatus.inactive) {
      return const SizedBox.shrink();
    }

    final (bgColor, textColor, baseText) = switch (statusMostrado) {
      ScanStatus.reserved =>
        (Colors.green.shade100, Colors.green.shade800, 'Reservado'),
      ScanStatus.inactive =>
        (Colors.orange.shade100, Colors.orange.shade800, 'Usuario Inactivo'),
      ScanStatus.denied => (
          Colors.red.shade100,
          Colors.red.shade800,
          // El tipo sale de las puertas de la tupla (evento, día).
          ref == null
              ? 'Acceso Denegado'
              : ScanItemConstants.etiquetaDenegado(
                  record.tiposDenegadoEnDia(ref)),
        ),
      ScanStatus.notReserved =>
        (Colors.green.shade100, Colors.green.shade800, 'Reservado'),
    };

    var texto = baseText;
    if (statusMostrado == ScanStatus.denied && ref != null) {
      final veces = _vecesDenegado(ref);
      if (veces > 0) {
        texto = '$baseText ×$veces';
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: textColor,
          fontSize: ScanItemConstants.badgeFontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  /// Intentos denegados del evento de [ref] ese día. 0 si no hay entrada
  /// (dato viejo sin `status` por evento, por ejemplo).
  int _vecesDenegado(EventoScan ref) {
    final denegados = record.denegadosDelDia(ref, filtro: eventosFiltrados);
    for (final denegado in denegados) {
      if (denegado.evento == ref.evento) return denegado.veces;
    }
    return 0;
  }
}
