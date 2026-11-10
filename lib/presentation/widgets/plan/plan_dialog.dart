import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../domain/entities/evento.dart';
import '../../providers/plan_provider.dart';
import '../overlay/overlay_message.dart';

/// Diálogo para agregar o quitar unidades al plan de un evento.
///
/// Un solo paso —sin cartel de confirmación—: el operador escribe cuántas
/// unidades del evento sumar (o restar, con un número negativo) y el total se
/// actualiza al guardar. Los textos usan la unidad del evento ("desayunos",
/// "almuerzos", "comidas") en singular o plural según la cantidad.
class PlanDialog extends StatefulWidget {
  final Evento evento;
  final int? limiteActual;
  final int consumidas;

  const PlanDialog({
    super.key,
    required this.evento,
    required this.limiteActual,
    required this.consumidas,
  });

  /// Abre el diálogo y, si el operador guarda, ajusta las unidades al plan.
  static Future<void> show(
    BuildContext context, {
    required Evento evento,
    required int consumidas,
  }) async {
    final planProvider = context.read<PlanProvider>();
    final cantidad = await showDialog<int>(
      context: context,
      builder: (_) => PlanDialog(
        evento: evento,
        limiteActual: planProvider.limiteDe(evento, DateTime.now()),
        consumidas: consumidas,
      ),
    );
    if (cantidad == null || !context.mounted) return;

    final nuevoTotal = await planProvider.ajustarComidas(
      evento,
      DateTime.now(),
      cantidad,
    );
    if (!context.mounted) return;
    OverlayMessage.success(
      context,
      'Plan de ${evento.displayName}: $nuevoTotal '
      '${evento.unidadPlanPara(nuevoTotal)}',
    );
  }

  @override
  State<PlanDialog> createState() => _PlanDialogState();
}

class _PlanDialogState extends State<PlanDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  /// Total del plan antes de agregar; sin plan arranca en 0.
  int get _limiteActual => widget.limiteActual ?? 0;

  /// Cantidad tipeada, o 0 si el campo está vacío o inválido.
  int get _cantidad => int.tryParse(_controller.text.trim()) ?? 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _guardar() {
    final cantidad = _cantidad;
    if (cantidad == 0) {
      setState(
        () => _error =
            'Escribe la cantidad de ${widget.evento.unidadPlanPlural} '
            'a agregar o quitar',
      );
      return;
    }
    final nuevoTotal = _limiteActual + cantidad;
    if (nuevoTotal < 0) {
      setState(() => _error = 'El plan no puede quedar en negativo');
      return;
    }
    if (nuevoTotal < widget.consumidas) {
      setState(
        () => _error =
            'El plan no puede quedar por debajo de las '
            '${widget.consumidas} ya escaneadas',
      );
      return;
    }
    Navigator.of(context).pop(cantidad);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final cantidad = _cantidad;
    final nuevoTotal = _limiteActual + cantidad;
    final totalInvalido = nuevoTotal < 0 || nuevoTotal < widget.consumidas;
    final puedeGuardar = cantidad != 0 && !totalInvalido;
    final unidadActual = widget.evento.unidadPlanPara(_limiteActual);
    final unidadNuevo = widget.evento.unidadPlanPara(nuevoTotal);
    final estiloSecundario = TextStyle(
      fontSize: 20,
      color: colorScheme.onSurface.withValues(alpha: 0.8),
    );

    return AlertDialog(
      title: Text('Plan de ${widget.evento.displayName}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const ValueKey('plan_cantidad'),
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(signed: true),
            style: const TextStyle(fontSize: 24),
            inputFormatters: [
              // Opcional: un signo menos al inicio y dígitos.
              TextInputFormatter.withFunction(
                (oldValue, newValue) =>
                    RegExp(r'^-?\d*$').hasMatch(newValue.text)
                    ? newValue
                    : oldValue,
              ),
            ],
            decoration: InputDecoration(
              labelText: 'Cantidad de ${widget.evento.unidadPlanPlural}',
              errorStyle: const TextStyle(fontSize: 14),
              errorText: _error,
            ),
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: (_) => _guardar(),
          ),
          const SizedBox(height: 10),
          Text(
            'Total actual: $_limiteActual $unidadActual',
            style: estiloSecundario,
          ),
          Text(
            'Nuevo total: $nuevoTotal $unidadNuevo',
            style: estiloSecundario.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: totalInvalido ? colorScheme.error : colorScheme.primary,
            ),
          ),
          const SizedBox(height: 10),
          Text('Ya escaneados: ${widget.consumidas}', style: estiloSecundario),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar', style: TextStyle(fontSize: 16)),
        ),
        FilledButton(
          key: const ValueKey('plan_guardar'),
          onPressed: puedeGuardar ? _guardar : null,
          child: const Text('Guardar', style: TextStyle(fontSize: 16)),
        ),
      ],
    );
  }
}
