import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../domain/entities/evento.dart';
import '../../providers/plan_provider.dart';
import '../overlay/overlay_message.dart';

/// Diálogo para crear o editar el plan de comidas de un evento.
///
/// Un solo paso —sin cartel de confirmación—: si el operador se equivoca,
/// vuelve a tocar la franja y lo edita. Valida que la cantidad sea positiva y
/// no menor que lo ya escaneado ese evento/día.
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

  /// Abre el diálogo y, si el operador guarda, persiste el plan.
  static Future<void> show(
    BuildContext context, {
    required Evento evento,
    required int consumidas,
  }) async {
    final planProvider = context.read<PlanProvider>();
    final limite = await showDialog<int>(
      context: context,
      builder: (_) => PlanDialog(
        evento: evento,
        limiteActual: planProvider.limiteDe(evento, DateTime.now()),
        consumidas: consumidas,
      ),
    );
    if (limite == null || !context.mounted) return;

    await planProvider.definirPlan(evento, DateTime.now(), limite);
    if (!context.mounted) return;
    OverlayMessage.success(
      context,
      'Plan de ${evento.displayName}: $limite comidas',
    );
  }

  @override
  State<PlanDialog> createState() => _PlanDialogState();
}

class _PlanDialogState extends State<PlanDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller =
        TextEditingController(text: widget.limiteActual?.toString() ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _guardar() {
    final valor = int.tryParse(_controller.text.trim());
    if (valor == null || valor <= 0) {
      setState(() => _error = 'Escribe cuántas comidas tiene el plan');
      return;
    }
    if (valor < widget.consumidas) {
      setState(() =>
          _error = 'No puede ser menor que las ${widget.consumidas} ya escaneadas');
      return;
    }
    Navigator.of(context).pop(valor);
  }

  @override
  Widget build(BuildContext context) {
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
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Comidas del plan',
              errorText: _error,
            ),
            onSubmitted: (_) => _guardar(),
          ),
          const SizedBox(height: 8),
          Text(
            'Ya escaneadas: ${widget.consumidas}',
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const ValueKey('plan_guardar'),
          onPressed: _guardar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
