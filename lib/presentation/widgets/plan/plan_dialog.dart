import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../domain/entities/evento.dart';
import '../../providers/plan_provider.dart';
import '../overlay/overlay_message.dart';

/// Diálogo para agregar comidas al plan de un evento.
///
/// Un solo paso —sin cartel de confirmación—: el operador escribe cuántas
/// comidas sumar y el total se actualiza al guardar. Si se equivoca, vuelve a
/// tocar la franja y agrega de nuevo. Valida que la cantidad sea positiva y
/// que el total resultante no quede por debajo de lo ya escaneado ese día.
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

  /// Abre el diálogo y, si el operador guarda, suma las comidas al plan.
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

    final nuevoTotal = await planProvider.agregarComidas(
      evento,
      DateTime.now(),
      cantidad,
    );
    if (!context.mounted) return;
    OverlayMessage.success(
      context,
      'Plan de ${evento.displayName}: $nuevoTotal comidas',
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
    if (cantidad <= 0) {
      setState(() => _error = 'Escribe cuántas comidas agregar');
      return;
    }
    if (_limiteActual + cantidad < widget.consumidas) {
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
    final cantidad = _cantidad;
    final nuevoTotal = _limiteActual + cantidad;
    final estiloSecundario = TextStyle(
      fontSize: 15,
      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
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
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 22),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Comidas a agregar',
              labelStyle: const TextStyle(fontSize: 16),
              errorStyle: const TextStyle(fontSize: 14),
              errorText: _error,
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _guardar(),
          ),
          const SizedBox(height: 10),
          Text('Total actual: $_limiteActual', style: estiloSecundario),
          Text(
            'Nuevo total: $nuevoTotal',
            style: estiloSecundario.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 10),
          Text('Ya escaneadas: ${widget.consumidas}', style: estiloSecundario),
        ],
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(textStyle: const TextStyle(fontSize: 16)),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const ValueKey('plan_guardar'),
          style: FilledButton.styleFrom(
            textStyle: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: _guardar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
