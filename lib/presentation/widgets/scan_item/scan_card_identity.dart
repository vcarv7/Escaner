import 'package:flutter/material.dart';
import '../../../domain/entities/scan_record.dart';
import 'scan_item_constants.dart';

/// Identidad del registro en la tarjeta: badge (iniciales o ícono por tipo),
/// nombre según el estado, solapín y categoría.
class ScanCardIdentity extends StatelessWidget {
  final ScanRecord record;
  final ScanStatus statusMostrado;

  const ScanCardIdentity({
    super.key,
    required this.record,
    required this.statusMostrado,
  });

  @override
  Widget build(BuildContext context) {
    final isSolapine = record.type == ScanType.solapine;

    return Row(
      children: [
        _buildBadge(isSolapine),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildNombre(statusMostrado),
              const SizedBox(height: 4),
              _buildSolapin(),
              const SizedBox(height: 6),
              _buildCategoria(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNombre(ScanStatus statusMostrado) {
    if (statusMostrado == ScanStatus.reserved ||
        statusMostrado == ScanStatus.denied) {
      if (record.personaNombre != null) {
        return Text(
          record.personaNombre!,
          style: TextStyle(
            fontSize: ScanItemConstants.nombreFontSize,
            fontWeight: FontWeight.w600,
            color: statusMostrado == ScanStatus.denied
                ? ScanItemColors.denied
                : null,
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        );
      }
      return const SizedBox.shrink();
    }

    // `inactive` = código fuera del catálogo (el sync baja solo activos): se
    // muestra como "Usuario Inactivo". `notReserved` es legacy: no se asigna.
    final label = statusMostrado == ScanStatus.inactive
        ? 'Usuario Inactivo'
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
    // Ingreso manual fuera del catálogo: sin persona no hay categoría que
    // mostrar; la tarjeta queda solo con el solapín.
    if (record.sinPersona) return const SizedBox.shrink();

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

  Widget _buildBadge(bool isSolapine) {
    final bgColor = ScanItemColors.getBackgroundColor(isSolapine);
    final color = ScanItemColors.getTypeColor(isSolapine);
    final badgeSize = ScanItemConstants.badgeIconSize;
    final iniciales = ScanItemConstants.inicialesDe(record.personaNombre ?? '');

    return Container(
      width: badgeSize,
      height: badgeSize,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: iniciales.isEmpty
          // Sin nombre (defensivo): icono por tipo.
          ? Icon(
              isSolapine
                  ? ScanItemConstants.getSolapineIcon()
                  : ScanItemConstants.getTarjetaIcon(),
              color: color,
              size: 28,
            )
          // Con nombre: iniciales ("Victor Cardoso" → "VC").
          : Center(
              child: Text(
                iniciales,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
    );
  }
}
