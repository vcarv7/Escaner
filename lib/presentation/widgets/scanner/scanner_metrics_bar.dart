import 'package:material_ui/material_ui.dart';

import '../../../core/theme/scanner_theme.dart';
import '../../../core/utils/plan_utils.dart';
import '../common/akar_icon.dart';

/// Barra de métricas del escáner: personas escaneadas hoy, comensales
/// disponibles del plan y total del plan.
///
/// Las tres métricas se reparten la fila —izquierda / centro / derecha—. El
/// centro muestra lo que queda del plan y concentra la advertencia: ámbar con
/// menos de 10 comensales y rojo con el plan agotado. El total es el único
/// tocable: abre el diálogo para agregar o quitar comensales.
class ScannerMetricsBar extends StatelessWidget {
  /// Escaneos de hoy del evento seleccionado.
  final int personas;

  /// Pases válidos locales del evento/día (lo que descuenta el plan).
  final int consumidas;

  /// Total del plan; `null` cuando no hay plan creado.
  final int? limite;

  final VoidCallback? onEditarPlan;

  const ScannerMetricsBar({
    super.key,
    required this.personas,
    required this.consumidas,
    required this.limite,
    this.onEditarPlan,
  });

  @override
  Widget build(BuildContext context) {
    final total = limite;
    final restantes = total == null
        ? null
        : (total - consumidas) < 0
        ? 0
        : (total - consumidas);
    final agotado = restantes == 0;
    // La alerta es la misma que en la franja del plan: menos de 10 comidas
    // disponibles. No se mezcla con el porcentaje del plan.
    final pocas = hayPocasComidas(restantes);
    final alerta = agotado || pocas;

    final colorDisponibles = agotado
        ? ScannerTheme.dangerFg
        : (pocas ? ScannerTheme.warnFg : ScannerTheme.ink);
    final fondoDisponibles = agotado
        ? ScannerTheme.dangerBg
        : (pocas ? ScannerTheme.warnBg : ScannerTheme.brand50);
    final bordeDisponibles = agotado
        ? ScannerTheme.dangerBorder
        : (pocas ? ScannerTheme.warnBorder : null);

    final aviso = agotado
        ? '. Plan agotado'
        : (pocas ? '. Quedan pocos comensales' : '');
    final etiquetaDisponibles = total == null
        ? 'Sin plan creado'
        : 'Comensales disponibles: $restantes de $total$aviso';
    final etiquetaPlan = total == null
        ? 'Sin plan. Toca para crear uno'
        : 'Total del plan: $total. Toca para editarlo';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xCCFFFFFF),
        borderRadius: BorderRadius.circular(ScannerTheme.radiusBar),
        // El borde completo cambia de color: la advertencia se ve desde lejos.
        border: Border.all(
          color: alerta
              ? colorDisponibles.withValues(alpha: 0.55)
              : const Color(0x99E2E8F0),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _Metrica(
              alignment: Alignment.centerLeft,
              icono: Icons.how_to_reg_rounded,
              colorIcono: ScannerTheme.inkSoft,
              colorFondo: ScannerTheme.neutralBg,
              valor: personas,
              colorValor: ScannerTheme.ink,
              etiqueta: 'Escaneados hoy: $personas',
            ),
          ),
          const _Separador(),
          Expanded(
            child: _Metrica(
              alignment: Alignment.center,
              icono: Icons.restaurant,
              colorIcono: alerta ? colorDisponibles : ScannerTheme.brand600,
              colorFondo: fondoDisponibles,
              valor: restantes,
              valorTexto: total == null ? '—' : '$restantes',
              colorValor: alerta ? colorDisponibles : ScannerTheme.ink,
              bordeValor: alerta ? bordeDisponibles : null,
              etiqueta: etiquetaDisponibles,
              claveEstado: agotado
                  ? const ValueKey('metrics_restantes_agotado')
                  : (pocas ? const ValueKey('metrics_restantes_alerta') : null),
            ),
          ),
          const _Separador(),
          Expanded(
            child: _Metrica(
              alignment: Alignment.centerRight,
              iconoAsset: 'plan',
              colorIcono: ScannerTheme.inkSoft,
              colorFondo: ScannerTheme.neutralBg,
              valor: total,
              valorTexto: total == null ? 'Sin plan' : '$total',
              colorValor: ScannerTheme.ink,
              etiqueta: etiquetaPlan,
              onTap: onEditarPlan,
              mostrarLapiz: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _Metrica extends StatelessWidget {
  final Alignment alignment;

  /// Ícono Material. Se ignora cuando se pasa [iconoAsset].
  final IconData? icono;

  /// Ícono de `assets/images/icons` (Akar). Tiene prioridad sobre [icono]:
  /// el plan usa el mismo ícono en toda la app.
  final String? iconoAsset;
  final Color colorIcono;
  final Color colorFondo;
  final int? valor;

  /// Sustituye al número cuando el valor no es numérico (p. ej. "Sin plan").
  final String? valorTexto;
  final Color colorValor;

  /// Borde del número cuando hay advertencia (ámbar/rojo).
  final Color? bordeValor;
  final String etiqueta;
  final VoidCallback? onTap;
  final bool mostrarLapiz;
  final Key? claveEstado;

  const _Metrica({
    required this.alignment,
    this.icono,
    this.iconoAsset,
    required this.colorIcono,
    required this.colorFondo,
    required this.valor,
    this.valorTexto,
    required this.colorValor,
    this.bordeValor,
    required this.etiqueta,
    this.onTap,
    this.mostrarLapiz = false,
    this.claveEstado,
  }) : assert(
         icono != null || iconoAsset != null,
         'La métrica necesita icono o iconoAsset',
       );

  @override
  Widget build(BuildContext context) {
    final contenido = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(color: colorFondo, shape: BoxShape.circle),
          child: iconoAsset != null
              ? AkarIcon(nombre: iconoAsset!, tamano: 22, color: colorIcono)
              : Icon(icono, size: 22, color: colorIcono),
        ),
        const SizedBox(width: 8),
        Container(
          padding: bordeValor == null
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: bordeValor == null
              ? null
              : BoxDecoration(
                  color: colorFondo,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: bordeValor!, width: 1.2),
                ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                valorTexto ?? '$valor',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: colorValor,
                  height: 1,
                ),
              ),
              if (mostrarLapiz && onTap != null) ...[
                const SizedBox(width: 5),
                const Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: ScannerTheme.inkMuted,
                ),
              ],
            ],
          ),
        ),
      ],
    );

    // `scaleDown` solo actúa cuando la pantalla es muy angosta: mantiene las
    // tres métricas en su columna sin recortar números ni el lápiz.
    final visual = Align(
      alignment: alignment,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(key: claveEstado, child: contenido),
      ),
    );

    return Semantics(
      label: etiqueta,
      button: onTap != null,
      child: onTap == null
          ? visual
          : InkWell(
              key: const ValueKey('metrics_plan'),
              borderRadius: BorderRadius.circular(10),
              onTap: onTap,
              // 44 dp de alto para que el lápiz se pueda tocar sin apuntar.
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: visual,
              ),
            ),
    );
  }
}

class _Separador extends StatelessWidget {
  const _Separador();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 5),
      child: SizedBox(
        width: 1,
        height: 24,
        child: ColoredBox(color: Color(0x99E2E8F0)),
      ),
    );
  }
}
