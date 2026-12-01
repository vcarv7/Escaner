import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/theme/scanner_theme.dart';
import '../scan_item/scan_item_constants.dart';

/// Cabecera compacta de Reporte: contador del conjunto filtrado y chips de
/// filtros activos, uno debajo del otro para que a 320 dp con la escala grande
/// ninguno se recorte.
///
/// Vive dentro del scroll de la lista, debajo del AppBar. No incluye acciones:
/// Importar está en Configuración y Exportar es el FAB de la página.
class ReporteHeader extends StatelessWidget {
  final int solapineCount;
  final int tarjetaCount;

  /// Torpedos que contaron como pase (válidos) dentro del filtro.
  final int torpedoCount;

  /// Muestra la métrica de torpedos aunque valga 0: al filtrar por Torpedo
  /// interesa ver que ninguno de los listados contó (todos fueron duplicados).
  final bool mostrarTorpedos;

  final List<Widget> filtros;

  const ReporteHeader({
    super.key,
    required this.solapineCount,
    required this.tarjetaCount,
    this.torpedoCount = 0,
    this.mostrarTorpedos = false,
    this.filtros = const [],
  });

  @override
  Widget build(BuildContext context) {
    final verTorpedos = mostrarTorpedos || torpedoCount > 0;
    final mostrarResumen =
        solapineCount + tarjetaCount + torpedoCount > 0 || verTorpedos;
    if (!mostrarResumen && filtros.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (mostrarResumen)
            _ResumenCompacto(
              solapineCount: solapineCount,
              tarjetaCount: tarjetaCount,
              torpedoCount: torpedoCount,
              mostrarTorpedos: verTorpedos,
            ),
          if (mostrarResumen && filtros.isNotEmpty) const SizedBox(height: 6),
          if (filtros.isNotEmpty)
            SingleChildScrollView(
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
        ],
      ),
    );
  }
}

/// Contador mini: "2 Solapines · 2 Tarjetas · 1 Torpedo". Sin panel ni números
/// grandes. En `Wrap` para que a 320 dp con la escala grande baje de línea en
/// vez de desbordar; el punto separador viaja pegado a su métrica.
class _ResumenCompacto extends StatelessWidget {
  final int solapineCount;
  final int tarjetaCount;
  final int torpedoCount;
  final bool mostrarTorpedos;

  const _ResumenCompacto({
    required this.solapineCount,
    required this.tarjetaCount,
    required this.torpedoCount,
    required this.mostrarTorpedos,
  });

  @override
  Widget build(BuildContext context) {
    final metricas = <Widget>[
      _Metrica(
        key: const ValueKey('reporte_resumen_solapines'),
        icono: Icons.badge_outlined,
        colorIcono: ScannerTheme.brand700,
        valor: solapineCount,
        singular: ScanItemConstants.solapineName,
        plural: ScanItemConstants.solapinesPlural,
      ),
      _Metrica(
        key: const ValueKey('reporte_resumen_tarjetas'),
        icono: Icons.credit_card,
        colorIcono: ScanItemColors.tarjeta,
        valor: tarjetaCount,
        singular: ScanItemConstants.tarjetaName,
        plural: ScanItemConstants.tarjetasPlural,
      ),
      if (mostrarTorpedos)
        _Metrica(
          key: const ValueKey('reporte_resumen_torpedos'),
          icono: Icons.person_add_alt_1_rounded,
          colorIcono: ScannerTheme.warnFg,
          valor: torpedoCount,
          singular: ScanItemConstants.torpedoName,
          plural: ScanItemConstants.torpedosPlural,
        ),
    ];

    return Semantics(
      container: true,
      label: ScanItemConstants.getCountText(
        solapineCount,
        tarjetaCount,
        torpedoCount: mostrarTorpedos ? torpedoCount : 0,
      ),
      child: ExcludeSemantics(
        child: Wrap(
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            metricas.first,
            for (final metrica in metricas.skip(1))
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [_PuntoSeparador(), metrica],
              ),
          ],
        ),
      ),
    );
  }
}

class _PuntoSeparador extends StatelessWidget {
  const _PuntoSeparador();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        '·',
        style: TextStyle(
          fontSize: 12,
          height: 1,
          color: ScannerTheme.inkMuted,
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
