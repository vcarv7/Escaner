import 'package:flutter/material.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/theme/scanner_theme.dart';
import '../scan_item/scan_item_constants.dart';

/// Cabecera compacta de Reporte: contador del conjunto filtrado y chips de
/// filtros activos en una sola fila.
///
/// Vive dentro del scroll de la lista, debajo del AppBar. No incluye acciones:
/// Importar está en Configuración y Exportar es el FAB de la página.
class ReporteHeader extends StatelessWidget {
  final int solapineCount;
  final int tarjetaCount;
  final List<Widget> filtros;

  const ReporteHeader({
    super.key,
    required this.solapineCount,
    required this.tarjetaCount,
    this.filtros = const [],
  });

  @override
  Widget build(BuildContext context) {
    final mostrarResumen = solapineCount + tarjetaCount > 0;
    if (!mostrarResumen && filtros.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Row(
        children: [
          if (mostrarResumen)
            _ResumenCompacto(
              solapineCount: solapineCount,
              tarjetaCount: tarjetaCount,
            ),
          if (mostrarResumen && filtros.isNotEmpty) const SizedBox(width: 10),
          if (filtros.isNotEmpty)
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final filtro in filtros)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: filtro,
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Contador mini: "2 Solapines · 2 Tarjetas". Sin panel ni números grandes.
class _ResumenCompacto extends StatelessWidget {
  final int solapineCount;
  final int tarjetaCount;

  const _ResumenCompacto({
    required this.solapineCount,
    required this.tarjetaCount,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: ScanItemConstants.getCountText(solapineCount, tarjetaCount),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Metrica(
              key: const ValueKey('reporte_resumen_solapines'),
              icono: Icons.badge_outlined,
              colorIcono: ScannerTheme.brand700,
              valor: solapineCount,
              singular: ScanItemConstants.solapineName,
              plural: ScanItemConstants.solapinesPlural,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                '·',
                style: TextStyle(
                  fontSize: 12,
                  height: 1,
                  color: ScannerTheme.inkMuted,
                ),
              ),
            ),
            _Metrica(
              key: const ValueKey('reporte_resumen_tarjetas'),
              icono: Icons.credit_card,
              colorIcono: ScanItemColors.tarjeta,
              valor: tarjetaCount,
              singular: ScanItemConstants.tarjetaName,
              plural: ScanItemConstants.tarjetasPlural,
            ),
          ],
        ),
      ),
    );
  }
}

class _Metrica extends StatelessWidget {
  final IconData icono;
  final Color colorIcono;
  final int valor;
  final String singular;
  final String plural;

  const _Metrica({
    super.key,
    required this.icono,
    required this.colorIcono,
    required this.valor,
    required this.singular,
    required this.plural,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 14, color: colorIcono),
        const SizedBox(width: 3),
        Text(
          '$valor',
          style: const TextStyle(
            fontSize: AppTypography.title,
            fontWeight: FontWeight.w700,
            height: 1,
            color: ScannerTheme.ink,
          ),
        ),
        const SizedBox(width: 2),
        Text(
          valor == 1 ? singular : plural,
          style: const TextStyle(
            fontSize: AppTypography.meta,
            fontWeight: FontWeight.w500,
            height: 1,
            color: ScannerTheme.inkSoft,
          ),
        ),
      ],
    );
  }
}
