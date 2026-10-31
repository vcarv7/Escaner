import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/evento.dart';
import '../../providers/plan_provider.dart';
import '../common/akar_icon.dart';
import '../common/siga_progress_bar.dart';
import 'plan_dialog.dart';

/// Cabecera del panel del escáner: contexto del evento, pases consumidos del
/// día, barra del plan y total.
///
/// Jerarquía: el número grande (consumidos) es lo que el operador mira de
/// reojo; la barra traduce el plan a algo visual; el total es lo único tocable
/// y abre el diálogo para agregar o quitar comidas.
class PlanStrip extends StatelessWidget {
  final Evento? evento;

  /// Pases válidos locales del evento/día: lo que descuenta el plan.
  final int consumidas;

  /// Puerta seleccionada en el AppBar. Se muestra junto al evento para que el
  /// operador vea su contexto completo en el panel.
  final String? puerta;

  const PlanStrip({
    super.key,
    required this.evento,
    required this.consumidas,
    this.puerta,
  });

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _contexto(context, eventoActual, puerta),
            const SizedBox(height: 8),
            SizedBox(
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
          ],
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
        : (pocas ? '. Quedan pocos comensales' : '');
    final progreso = limite == 0 ? 0.0 : (consumidas / limite).clamp(0.0, 1.0);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: verticalPadding),
      child: Semantics(
        label:
            'Escaneados $consumidas, disponibles $restantes, '
            'total $limite$aviso',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: _contexto(context, eventoActual, puerta)),
                Semantics(
                  button: true,
                  label: 'Total $limite',
                  hint: 'Toca para agregar o quitar comensales',
                  child: InkWell(
                    key: const ValueKey('plan_total'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => PlanDialog.show(
                      context,
                      evento: eventoActual,
                      consumidas: consumidas,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AkarIcon(
                            nombre: 'plan',
                            tamano: 24,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '$limite',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Row(
                  key: const ValueKey('plan_cont'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AkarIcon(
                      nombre: 'consumidas',
                      tamano: 24,
                      color: colorScheme.onSurface.withValues(alpha: 0.8),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '$consumidas',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SigaProgressBar(value: progreso, color: colorDisp),
                ),
                const SizedBox(width: 12),
                Container(
                  key: pocas
                      ? const ValueKey('plan_disp_alerta')
                      : (agotado
                            ? const ValueKey('plan_disp_agotado')
                            : null),
                  padding: pocas || agotado
                      ? const EdgeInsets.symmetric(horizontal: 8, vertical: 3)
                      : EdgeInsets.zero,
                  decoration: pocas || agotado
                      ? BoxDecoration(
                          color: colorDisp.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: colorDisp, width: 1.2),
                        )
                      : null,
                  child: Row(
                    key: const ValueKey('plan_disp'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AkarIcon(
                        nombre: 'disponibles',
                        tamano: 24,
                        color: colorDisp,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$restantes',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: colorDisp,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// "Doble desayuno · [puerta] 111": el operador ve el contexto completo del
  /// escaneo sin mirar el AppBar. El evento se recorta si es largo.
  Widget _contexto(BuildContext context, Evento evento, String? puerta) {
    final colorScheme = Theme.of(context).colorScheme;
    final titulo = Text(
      evento.displayName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: colorScheme.onSurface,
      ),
    );

    if (puerta == null) return titulo;

    return Row(
      children: [
        Flexible(child: titulo),
        const SizedBox(width: 8),
        Icon(
          Icons.door_front_door,
          size: 20,
          color: colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Text(
          puerta,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
