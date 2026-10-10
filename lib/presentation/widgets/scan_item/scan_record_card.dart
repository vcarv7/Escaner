import 'package:flutter/material.dart';
import '../../../domain/entities/evento.dart';
import '../../../domain/entities/scan_record.dart';
import 'scan_item_constants.dart';

class ScanRecordCard extends StatelessWidget {
  final ScanRecord record;

  const ScanRecordCard({
    super.key,
    required this.record,
  });

  @override
  Widget build(BuildContext context) {
    final isSolapine = record.type == ScanType.solapine;
    final screenWidth = MediaQuery.of(context).size.width;

    final card = Semantics(
      container: true,
      label: _buildSemanticsLabel(),
      child: Card(
        margin: const EdgeInsets.only(bottom: ScanItemConstants.cardMargin),
        child: Padding(
          padding: const EdgeInsets.all(ScanItemConstants.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _buildBadge(isSolapine),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildNombre(),
                        const SizedBox(height: 4),
                        _buildSolapin(),
                        const SizedBox(height: 6),
                        _buildCategoria(),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildEventos(context),
              const SizedBox(height: 8),
              _buildBadgeRow(context),
            ],
          ),
        ),
      ),
    );

    if (screenWidth > 600) {
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: card,
      );
    }

    return card;
  }

  String _buildSemanticsLabel() {
    final statusText = _statusLabel();
    final categoriaText = record.categoriaResidente == 1 ? 'Interno' : 'Externo';
    final eventosText = record.eventos.isEmpty
        ? ''
        : ', ${record.eventos.last.evento.displayName}';
    return '${record.personaNombre ?? statusText}, solapín ${record.personaSolapine ?? record.code}, $categoriaText$eventosText, $statusText';
  }

  Widget _buildNombre() {
    if (record.status == ScanStatus.reserved || record.status == ScanStatus.denied) {
      if (record.personaNombre != null) {
        return Text(
          record.personaNombre!,
          style: TextStyle(
            fontSize: ScanItemConstants.nombreFontSize,
            fontWeight: FontWeight.w600,
            color: record.status == ScanStatus.denied
                ? ScanItemColors.denied
                : null,
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        );
      }
      return const SizedBox.shrink();
    }

    // `inactive` hoy significa "no está en la lista" (el catálogo no trae un
    // estado real de la persona). `notReserved` es legacy: no se asigna.
    final label = record.status == ScanStatus.inactive
        ? 'No encontrado en lista'
        : 'No Reservado';

    return Text(
      label,
      style: TextStyle(
        fontSize: ScanItemConstants.nombreFontSize,
        fontWeight: FontWeight.w600,
        color: Colors.orange.shade800,
      ),
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
    );
  }

  Widget _buildSolapin() {
    if (record.personaSolapine != null) {
      return Text(
        'Solapín: ${record.personaSolapine}',
        style: TextStyle(
          fontSize: ScanItemConstants.infoFontSize,
          color: Colors.grey.shade700,
        ),
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildCategoria() {
    final isInterno = record.categoriaResidente == 1;
    final color = isInterno ? Colors.blue : Colors.orange;
    final bgColor = isInterno ? Colors.blue.shade50 : Colors.orange.shade50;
    final label = isInterno ? 'Interno' : 'Externo';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  /// Muestra lo que importa al operador: los eventos denegados del día con su
  /// contador ("pasó ×N") y el último intento del registro. El acumulado
  /// completo sigue en el Excel y en la papelera.
  Widget _buildEventos(BuildContext context) {
    if (record.eventos.isEmpty) return const SizedBox.shrink();

    final referencia = record.eventos.last;
    final denegados = record.denegadosDelDia(referencia);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final denegado in denegados)
          _buildEventoRow(
            context,
            evento: denegado.evento,
            puerta: denegado.ultimo.puerta,
            denegado: true,
            veces: denegado.veces,
          ),
        if (!denegados.any((d) => d.evento == referencia.evento))
          _buildEventoRow(
            context,
            evento: referencia.evento,
            puerta: referencia.puerta,
            denegado: referencia.status == ScanStatus.denied,
          ),
      ],
    );
  }

  Widget _buildEventoRow(
    BuildContext context, {
    required Evento evento,
    String? puerta,
    required bool denegado,
    int veces = 1,
  }) {
    final color = denegado ? Colors.red.shade700 : Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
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
          if (denegado) ...[
            const SizedBox(width: 6),
            _buildDenegadoChip(veces),
          ],
          if (puerta != null) ...[
            const SizedBox(width: 8),
            Icon(
              Icons.door_front_door,
              size: 16,
              color: Colors.grey.shade600,
            ),
            const SizedBox(width: 4),
            Text(
              puerta,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDenegadoChip(int veces) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: Colors.red.shade100,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        veces > 1 ? 'Denegado ×$veces' : 'Denegado',
        style: TextStyle(
          fontSize: 11,
          color: Colors.red.shade800,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildBadgeRow(BuildContext context) {
    return Row(
      children: [
        Text(
          ScanItemConstants.formatDate(record.ultimoEscaneo),
          style: const TextStyle(fontSize: ScanItemConstants.infoFontSize),
        ),
        const SizedBox(width: 12),
        _buildStatusBadge(),
      ],
    );
  }

  Widget _buildStatusBadge() {
    if (record.status == ScanStatus.notReserved ||
        record.status == ScanStatus.inactive) {
      return const SizedBox.shrink();
    }

    final (bgColor, textColor, text) = switch (record.status) {
      ScanStatus.reserved => (Colors.green.shade100, Colors.green.shade800, 'Reservado'),
      ScanStatus.inactive => (Colors.orange.shade100, Colors.orange.shade800, 'No encontrado en lista'),
      ScanStatus.denied => (Colors.red.shade100, Colors.red.shade800, 'Acceso Denegado'),
      ScanStatus.notReserved => (Colors.green.shade100, Colors.green.shade800, 'Reservado'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontSize: ScanItemConstants.badgeFontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  String _statusLabel() {
    return switch (record.status) {
      ScanStatus.reserved => 'Reservado',
      ScanStatus.inactive => 'No encontrado en lista',
      ScanStatus.denied => 'Acceso Denegado',
      ScanStatus.notReserved => 'No reservado',
    };
  }

  Widget _buildBadge(bool isSolapine) {
    final bgColor = ScanItemColors.getBackgroundColor(isSolapine);
    final iconColor = ScanItemColors.getTypeColor(isSolapine);
    final icon = isSolapine
        ? ScanItemConstants.getSolapineIcon()
        : ScanItemConstants.getTarjetaIcon();

    return Container(
      width: ScanItemConstants.badgeIconSize,
      height: ScanItemConstants.badgeIconSize,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        icon,
        color: iconColor,
        size: 28,
      ),
    );
  }
}