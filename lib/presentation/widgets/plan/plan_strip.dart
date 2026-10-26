import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/evento.dart';
import '../../providers/plan_provider.dart';
import '../common/akar_icon.dart';
import 'plan_dialog.dart';

/// Franja del feed del escáner: estado del plan de comidas del evento.
///
/// Sin plan muestra el botón "Crear plan"; con plan, tres métricas con ícono
/// (`consumidas`, `disponibles`, `plan`) y su número. Solo el Total es tocable y
/// abre el diálogo para agregar o quitar comidas. Las palabras (`Cont`,
/// `Disp`, `Total`) viven en la etiqueta de accesibilidad, no en la vista.
class PlanStrip extends StatelessWidget {
  final Evento? evento;

  /// Pases válidos locales del evento/día: lo que descuenta el plan.
  final int consumidas;

  const PlanStrip({super.key, required this.evento, required this.consumidas});

  @override
  Widget build(BuildContext context) {
    final eventoActual = evento;
    if (eventoActual == null) return const SizedBox.shrink();

    final planProvider = context.watch<PlanProvider>();
    final limite = planProvider.limiteDe(eventoActual, DateTime.now());
    final restantes =
        planProvider.restantes(eventoActual, DateTime.now(), consumidas) ?? 0;

    final screenHeight = MediaQuery.of(context).size.height;
    final verticalPadding = screenHeight < 600 ? 4.0 : 8.0;

    if (limite == null) {
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: verticalPadding,
        ),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const ValueKey('plan_crear'),
            onPressed: () => PlanDialog.show(
              context,
              evento: eventoActual,
              consumidas: consumidas,
            ),
            icon: const AkarIcon(nombre: 'plan', tamano: 24),
            label: const Text('Crear plan', style: TextStyle(fontSize: 16)),
          ),
        ),
      );
    }

    final agotado = restantes == 0;
    final pocas = restantes > 0 && restantes < 10;
    final colorScheme = Theme.of(context).colorScheme;
    final colorDisp = agotado
        ? colorScheme.error
        : (pocas ? AppTheme.warning : colorScheme.primary);
    final aviso = agotado
        ? '. Plan agotado'
        : (pocas ? '. Quedan pocas comidas' : '');

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: verticalPadding),
      child: Semantics(
        label:
            'Escaneados $consumidas, disponibles $restantes, '
            'total $limite$aviso',
        child: Row(
          children: [
            Expanded(
              child: Align(
                key: const ValueKey('plan_cont'),
                alignment: Alignment.centerLeft,
                child: _Metrica(icono: 'consumidas', valor: '$consumidas'),
              ),
            ),
            Expanded(
              child: Align(
                key: const ValueKey('plan_disp'),
                alignment: Alignment.center,
                child: Container(
                  key: pocas
                      ? const ValueKey('plan_disp_alerta')
                      : (agotado ? const ValueKey('plan_disp_agotado') : null),
                  padding: pocas || agotado
                      ? const EdgeInsets.symmetric(horizontal: 10, vertical: 4)
                      : EdgeInsets.zero,
                  decoration: pocas || agotado
                      ? BoxDecoration(
                          color: colorDisp.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colorDisp, width: 1.2),
                        )
                      : null,
                  child: _Metrica(
                    icono: 'disponibles',
                    valor: '$restantes',
                    color: colorDisp,
                    advertencia: pocas,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Semantics(
                button: true,
                label: 'Total $limite',
                hint: 'Toca para agregar o quitar comidas',
                child: InkWell(
                  key: const ValueKey('plan_total'),
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => PlanDialog.show(
                    context,
                    evento: eventoActual,
                    consumidas: consumidas,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _Metrica(icono: 'plan', valor: '$limite'),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ícono + número en una sola línea, sin etiqueta visible.
class _Metrica extends StatelessWidget {
  final String icono;
  final String valor;
  final Color? color;

  /// Muestra el triángulo de advertencia junto al número (1–9 comidas).
  final bool advertencia;

  const _Metrica({
    required this.icono,
    required this.valor,
    this.color,
    this.advertencia = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final colorNumero = color ?? colorScheme.onSurface;
    final colorIcono = color == null
        ? colorScheme.onSurface.withValues(alpha: 0.8)
        : colorNumero.withValues(alpha: 0.85);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AkarIcon(nombre: icono, tamano: 22, color: colorIcono),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            valor,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: colorNumero,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (advertencia) ...[
          const SizedBox(width: 4),
          Icon(
            Icons.warning_amber_rounded,
            key: const ValueKey('plan_alerta'),
            size: 18,
            color: colorNumero,
          ),
        ],
      ],
    );
  }
}
