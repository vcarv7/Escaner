import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../domain/entities/evento.dart';
import '../../providers/plan_provider.dart';
import 'plan_dialog.dart';

/// Franja del feed del escáner: gestiona el plan de comidas del evento
/// seleccionado.
///
/// Sin plan muestra el botón "Crear plan"; con plan, los números restantes
/// —tocarlos abre el diálogo para editarlo—. Sin evento no muestra nada
/// (el escaneo está bloqueado por otra carencia).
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
      child: InkWell(
        key: const ValueKey('plan_restante'),
        borderRadius: BorderRadius.circular(8),
        onTap: () => PlanDialog.show(
          context,
          evento: eventoActual,
          consumidas: consumidas,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Icon(
                Icons.restaurant,
                size: 20,
                color: agotado ? colorScheme.error : colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Quedan $restantes de $limite',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: agotado ? colorScheme.error : colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'comidas',
                style: TextStyle(
                  fontSize: 14,
                  color: colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
