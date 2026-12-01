import 'package:material_ui/material_ui.dart';
import '../../../core/theme/scanner_theme.dart';
import '../../../domain/entities/evento.dart';
import '../../../domain/entities/scan_record.dart';
import 'scan_item_constants.dart';
import 'scan_origin_chip.dart';

/// Pie de la tarjeta: fecha del escaneo de referencia, origen del ingreso y
/// badge de estado.
///
/// El origen (Escaneado/Torpedo) es el del intento de referencia —el que
/// matchea el filtro—, así que al filtrar por Torpedo la tarjeta entera se
/// lee como torpedo.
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
    final origen = scanOriginDe(ref);

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 4,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.schedule, size: 15, color: ScannerTheme.inkMuted),
            const SizedBox(width: 4),
            Text(
              // La fecha es la del escaneo de referencia (el que matchea el
              // filtro); sin él, la última actividad del registro.
              ScanItemConstants.formatDate(
                ref?.timestamp ?? record.ultimoEscaneo,
              ),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: ScannerTheme.inkSoft,
              ),
            ),
          ],
        ),
        // Origen antes del estado: el estado manda la jerarquía y el chip
        // explica cómo entró el pase.
        if (origen != null) ScanOriginChip(origen: origen),
        _buildStatusBadge(statusMostrado, ref),
      ],
    );
  }

  Widget _buildStatusBadge(ScanStatus statusMostrado, EventoScan? ref) {
    switch (statusMostrado) {
      case ScanStatus.notReserved:
      case ScanStatus.inactive:
        return const SizedBox.shrink();
      case ScanStatus.reserved:
        return _badge(
          texto: 'Acceso Exitoso',
          icono: Icons.check_rounded,
          fondo: ScannerTheme.okBg,
          borde: ScannerTheme.okBorder,
          color: ScannerTheme.okFg,
        );
      case ScanStatus.denied:
        final baseText = ref == null
            ? 'Acceso Denegado'
            : ScanItemConstants.etiquetaDenegado(
                record.tiposDenegadoEnDia(ref),
              );
        var texto = baseText;
        if (ref != null) {
          final veces = _vecesDenegado(ref);
          if (veces > 0) {
            texto = '$baseText ×$veces';
          }
        }
        return _badge(
          texto: texto,
          icono: Icons.block_rounded,
          fondo: ScannerTheme.dangerBg,
          borde: ScannerTheme.dangerBorder,
          color: ScannerTheme.dangerFg,
        );
    }
  }

  Widget _badge({
    required String texto,
    required IconData icono,
    required Color fondo,
    required Color borde,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borde),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 15, color: color),
          const SizedBox(width: 4),
          Text(
            texto,
            style: TextStyle(
              color: color,
              fontSize: ScanItemConstants.badgeFontSize,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ],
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
