import 'package:material_ui/material_ui.dart';
import '../../../core/theme/scanner_theme.dart';
import '../../../domain/entities/evento.dart';
import '../../../domain/entities/scan_record.dart';
import 'scan_item_constants.dart';

/// Resumen de eventos de la tarjeta: los denegados del día con su contador
/// ("pasó ×N" va aparte, en el badge) y el intento de referencia (el último
/// del filtro, o el último global sin filtro). El acumulado completo sigue
/// en el Excel.
class ScanCardEvents extends StatelessWidget {
  final ScanRecord record;
  final EventoScan? referencia;
  final List<Evento> eventosFiltrados;

  const ScanCardEvents({
    super.key,
    required this.record,
    required this.referencia,
    required this.eventosFiltrados,
  });

  @override
  Widget build(BuildContext context) {
    final ref = referencia;
    if (record.eventos.isEmpty || ref == null) {
      return const SizedBox.shrink();
    }

    final denegados = record.denegadosDelDia(ref, filtro: eventosFiltrados);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final denegado in denegados)
          _buildEventoRow(
            evento: denegado.evento,
            puerta: denegado.ultimo.puerta,
            denegado: true,
          ),
        if (!denegados.any((d) => d.evento == ref.evento))
          _buildEventoRow(
            evento: ref.evento,
            puerta: ref.puerta,
            denegado: ref.status == ScanStatus.denied,
          ),
      ],
    );
  }

  Widget _buildEventoRow({
    required Evento evento,
    String? puerta,
    required bool denegado,
  }) {
    final color = denegado ? ScannerTheme.dangerFg : ScannerTheme.brand700;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: [
          Icon(
            denegado ? Icons.block : Icons.restaurant,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              evento.displayName,
              style: TextStyle(
                fontSize: ScanItemConstants.infoFontSize,
                color: color,
                decoration: denegado ? TextDecoration.lineThrough : null,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          if (puerta != null) ...[
            const SizedBox(width: 8),
            const Icon(
              Icons.door_front_door,
              size: 15,
              color: ScannerTheme.inkMuted,
            ),
            const SizedBox(width: 4),
            Text(
              puerta,
              style: const TextStyle(
                fontSize: 14,
                color: ScannerTheme.inkSoft,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
