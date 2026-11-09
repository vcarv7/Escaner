import 'package:flutter/material.dart';

import '../../../core/theme/scanner_theme.dart';
import '../common/akar_icon.dart';
import '../scan_item/scan_item_constants.dart';

/// Cabecera de Reporte: resumen del conjunto filtrado y las acciones de
/// importar/exportar.
///
/// Vive dentro del scroll de la lista (debajo del AppBar), así no come alto
/// fijo ni corta la primera card. Los filtros siguen en el AppBar.
class ReporteHeader extends StatelessWidget {
  final int solapineCount;
  final int tarjetaCount;
  final VoidCallback onImportar;
  final VoidCallback onExportar;

  const ReporteHeader({
    super.key,
    required this.solapineCount,
    required this.tarjetaCount,
    required this.onImportar,
    required this.onExportar,
  });

  @override
  Widget build(BuildContext context) {
    final total = solapineCount + tarjetaCount;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (total > 0) ...[
            Semantics(
              container: true,
              label: ScanItemConstants.getCountText(
                solapineCount,
                tarjetaCount,
              ),
              child: ExcludeSemantics(
                child: _Resumen(
                  solapineCount: solapineCount,
                  tarjetaCount: tarjetaCount,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('reporte_importar'),
                  onPressed: onImportar,
                  icon: const AkarIcon(nombre: 'download', tamano: 20),
                  label: const Text('Importar'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ScannerTheme.brand700,
                    minimumSize: const Size.fromHeight(48),
                    side: const BorderSide(color: ScannerTheme.brand100),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        ScannerTheme.radiusBar,
                      ),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey('reporte_exportar'),
                  onPressed: onExportar,
                  icon: const AkarIcon(nombre: 'share-box', tamano: 20),
                  label: const Text('Exportar'),
                  style: FilledButton.styleFrom(
                    backgroundColor: ScannerTheme.brand700,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        ScannerTheme.radiusBar,
                      ),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Resumen segmentado: solapines | tarjetas, con el conteo del filtro.
class _Resumen extends StatelessWidget {
  final int solapineCount;
  final int tarjetaCount;

  const _Resumen({required this.solapineCount, required this.tarjetaCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(ScannerTheme.radiusBar),
        border: Border.all(color: ScannerTheme.hairline),
      ),
      child: Row(
        children: [
          Expanded(
            child: _Metrica(
              key: const ValueKey('reporte_resumen_solapines'),
              icono: Icons.badge_outlined,
              colorIcono: ScannerTheme.brand700,
              fondoIcono: ScannerTheme.brand50,
              valor: solapineCount,
              singular: ScanItemConstants.solapineName,
              plural: ScanItemConstants.solapinesPlural,
            ),
          ),
          const SizedBox(width: 10),
          Container(width: 1, height: 28, color: ScannerTheme.hairline),
          const SizedBox(width: 10),
          Expanded(
            child: _Metrica(
              key: const ValueKey('reporte_resumen_tarjetas'),
              icono: Icons.credit_card,
              colorIcono: ScanItemColors.tarjeta,
              fondoIcono: ScanItemColors.tarjetaBackground,
              valor: tarjetaCount,
              singular: ScanItemConstants.tarjetaName,
              plural: ScanItemConstants.tarjetasPlural,
            ),
          ),
        ],
      ),
    );
  }
}

class _Metrica extends StatelessWidget {
  final IconData icono;
  final Color colorIcono;
  final Color fondoIcono;
  final int valor;
  final String singular;
  final String plural;

  const _Metrica({
    super.key,
    required this.icono,
    required this.colorIcono,
    required this.fondoIcono,
    required this.valor,
    required this.singular,
    required this.plural,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(color: fondoIcono, shape: BoxShape.circle),
          child: Icon(icono, size: 18, color: colorIcono),
        ),
        const SizedBox(width: 8),
        Text(
          '$valor',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            height: 1,
            color: ScannerTheme.ink,
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            valor == 1 ? singular : plural,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              height: 1,
              color: ScannerTheme.inkSoft,
            ),
          ),
        ),
      ],
    );
  }
}
