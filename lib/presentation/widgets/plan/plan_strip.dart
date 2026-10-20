import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../domain/entities/evento.dart';
import '../../providers/plan_provider.dart';
import 'plan_dialog.dart';

/// Franja del feed del escáner: estado del plan de comidas del evento.
///
/// Sin plan muestra el botón "Crear plan"; con plan, tres métricas:
/// `Cont` (escaneados) · `Disp` (disponibles) · `Total` (límite). Solo el
/// Total es tocable y abre el diálogo para editar el plan.
class PlanStrip extends StatelessWidget {
  final Evento? evento;

  /// Pases válidos locales del evento/día: lo que descuenta el plan.
  final int consumidas;

  const PlanStrip({
    super.key,
    required this.evento,
    required this.consumidas,
  });

  @override
  Widget build(BuildContext context) {
    final eventoActual = evento;
    if (eventoActual == null) return const SizedBox.shrink();

    final planProvider = context.watch<PlanProvider>();
    final limite = planProvider.limiteDe(eventoActual, DateTime.now());
    final restantes =
        planProvider.restantes(eventoActual, DateTime.now(), consumidas);

    final screenHeight = MediaQuery.of(context).size.height;
    final verticalPadding = screenHeight < 600 ? 4.0 : 8.0;

    if (limite == null) {
      return Padding(
        padding:
            EdgeInsets.symmetric(horizontal: 16, vertical: verticalPadding),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const ValueKey('plan_crear'),
            onPressed: () => PlanDialog.show(
              context,
              evento: eventoActual,
              consumidas: consumidas,
            ),
            icon: const Icon(Icons.restaurant_menu, size: 20),
            label: const Text('Crear plan'),
          ),
        ),
      );
    }

    final agotado = restantes == 0;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: verticalPadding),
      child: Semantics(
        label: 'Escaneados $consumidas, disponibles $restantes, '
            'total $limite',
        child: Row(
          children: [
            Expanded(
              child: _Metrica(label: 'Cont', valor: '$consumidas'),
            ),
            Expanded(
              child: _Metrica(
                label: 'Disp',
                valor: '$restantes',
                align: TextAlign.center,
                color: agotado ? colorScheme.error : colorScheme.primary,
              ),
            ),
            Expanded(
              child: Semantics(
                button: true,
                label: 'Total $limite',
                hint: 'Toca para editar el plan',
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
                      child: _Metrica(
                        label: 'Total',
                        valor: '$limite',
                        align: TextAlign.right,
                      ),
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

/// Etiqueta fina + número en negrita, en una sola línea ("Cont 4").
class _Metrica extends StatelessWidget {
  final String label;
  final String valor;
  final TextAlign align;
  final Color? color;

  const _Metrica({
    required this.label,
    required this.valor,
    this.align = TextAlign.left,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label ',
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          TextSpan(
            text: valor,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: color ?? colorScheme.onSurface,
            ),
          ),
        ],
      ),
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
