import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../../../domain/entities/evento.dart';
import '../../providers/plan_provider.dart';
import 'plan_dialog.dart';

/// Franja del feed del escáner: estado del plan de comidas del evento.
///
/// Sin plan muestra el botón "Crear plan"; con plan, tres métricas con ícono
/// (`person-check`, `ticket`, `cart`) y su número. Solo el Total es tocable y
/// abre el diálogo para editar el plan. Las palabras (`Cont`, `Disp`, `Total`)
/// viven en la etiqueta de accesibilidad, no en la vista.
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
    final restantes = planProvider.restantes(
      eventoActual,
      DateTime.now(),
      consumidas,
    );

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
            icon: const _Icono(nombre: 'cart', tamano: 20),
            label: const Text('Crear plan'),
          ),
        ),
      );
    }

    final agotado = restantes == 0;
    final colorScheme = Theme.of(context).colorScheme;
    final colorDisp = agotado ? colorScheme.error : colorScheme.primary;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: verticalPadding),
      child: Semantics(
        label:
            'Escaneados $consumidas, disponibles $restantes, '
            'total $limite',
        child: Row(
          children: [
            Expanded(
              child: Align(
                key: const ValueKey('plan_cont'),
                alignment: Alignment.centerLeft,
                child: _Metrica(icono: 'person-check', valor: '$consumidas'),
              ),
            ),
            Expanded(
              child: Align(
                key: const ValueKey('plan_disp'),
                alignment: Alignment.center,
                child: _Metrica(
                  icono: 'ticket',
                  valor: '$restantes',
                  color: colorDisp,
                ),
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
                      child: _Metrica(icono: 'cart', valor: '$limite'),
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

/// Ícono de Akar Icons (MIT) servido desde `assets/images/icons/`.
class _Icono extends StatelessWidget {
  final String nombre;
  final double tamano;

  /// Si es null hereda el color del `IconTheme` (botones) o del texto.
  final Color? color;

  const _Icono({required this.nombre, this.tamano = 18, this.color});

  @override
  Widget build(BuildContext context) {
    final colorFinal =
        color ??
        IconTheme.of(context).color ??
        Theme.of(context).colorScheme.onSurface;
    return SvgPicture.asset(
      'assets/images/icons/$nombre.svg',
      width: tamano,
      height: tamano,
      colorFilter: ColorFilter.mode(colorFinal, BlendMode.srcIn),
    );
  }
}

/// Ícono + número en una sola línea, sin etiqueta visible.
class _Metrica extends StatelessWidget {
  final String icono;
  final String valor;
  final Color? color;

  const _Metrica({required this.icono, required this.valor, this.color});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final colorNumero = color ?? colorScheme.onSurface;
    final colorIcono = color == null
        ? colorScheme.onSurface.withValues(alpha: 0.6)
        : colorNumero.withValues(alpha: 0.75);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Icono(nombre: icono, color: colorIcono),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            valor,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: colorNumero,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
