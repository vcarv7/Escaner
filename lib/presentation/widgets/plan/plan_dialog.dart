import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../domain/entities/evento.dart';
import '../../providers/plan_provider.dart';
import '../overlay/overlay_message.dart';

/// Diálogo para agregar o quitar unidades al plan de un evento.
///
/// Un solo paso —sin cartel de confirmación—: el operador escribe cuántas
/// unidades del evento sumar y elige el signo con los botones − / +. Con el
/// signo en menos la cantidad pasa a ser negativa ("50" → "-50") y el total se
/// recalcula en vivo sobre el plan actual. Los textos usan la unidad del evento
/// ("desayunos", "almuerzos", "comidas") en singular o plural según la
/// cantidad.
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
  /// Ancho/alto del área táctil de los botones de signo (mínimo 48 dp).
  static const double _ladoSigno = 52;

  final TextEditingController _controller = TextEditingController();
  String? _error;

  /// Total del plan antes de ajustar; sin plan arranca en 0.
  int get _limiteActual => widget.limiteActual ?? 0;

  /// Texto del campo tal como lo ve el operador: dígitos con signo opcional.
  String get _texto => _controller.text;

  /// El signo elegido es el menos: la cantidad resta del plan.
  bool get _quita => _texto.startsWith('-');

  /// Dígitos tipeados, sin el signo; vacío si todavía no escribió nada.
  String get _digitos => _quita ? _texto.substring(1) : _texto;

  /// Cantidad con su signo, o 0 si el campo está vacío o inválido.
  int get _cantidad {
    final digitos = int.tryParse(_digitos) ?? 0;
    return _quita ? -digitos : digitos;
  }

  /// Sin dígitos (o puros ceros) no hay cantidad que aplicar.
  bool get _hayCantidad => (int.tryParse(_digitos) ?? 0) != 0;

  /// El plan ya está en el mínimo (0 o lo escaneado): no se puede quitar.
  bool get _puedeQuitar => _limiteActual > widget.consumidas;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Fija el signo de la cantidad conservando los dígitos ya tipeados: con el
  /// menos, "50" pasa a "-50" y al volver al más queda otra vez en "50".
  void _elegirSigno({required bool quita}) {
    final texto = quita ? '-$_digitos' : _digitos;
    setState(() {
      _error = null;
      _controller.value = TextEditingValue(
        text: texto,
        selection: TextSelection.collapsed(offset: texto.length),
      );
    });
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
    final puedeGuardar = _hayCantidad && !totalInvalido;
    final unidadActual = widget.evento.unidadPlanPara(_limiteActual);
    final unidadNuevo = widget.evento.unidadPlanPara(nuevoTotal);
    final estiloSecundario = TextStyle(
      fontSize: 20,
      color: colorScheme.onSurface.withValues(alpha: 0.8),
    );

    return AlertDialog(
      scrollable: true,
      titlePadding: const EdgeInsets.only(top: 16, left: 24, right: 12),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              'Plan de ${widget.evento.displayName}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            tooltip: 'Cerrar',
            icon: const Icon(Icons.close, size: 22),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _botonSigno(
                key: const ValueKey('plan_signo_menos'),
                icono: Icons.remove,
                etiqueta: 'Quitar comidas',
                quita: true,
                habilitado: _puedeQuitar,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _campoCantidad(
                  colorScheme: colorScheme,
                  totalInvalido: totalInvalido,
                ),
              ),
              const SizedBox(width: 12),
              _botonSigno(
                key: const ValueKey('plan_signo_mas'),
                icono: Icons.add,
                etiqueta: 'Agregar comidas',
                quita: false,
                habilitado: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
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
          if (totalInvalido || _error != null) ...[
            const SizedBox(height: 10),
            Text(
              totalInvalido
                  ? (nuevoTotal < 0
                        ? 'El plan no puede quedar en negativo'
                        : 'El plan no puede quedar por debajo de las '
                              '${widget.consumidas} ya escaneadas')
                  : _error!,
              key: const ValueKey('plan_aviso'),
              style: TextStyle(fontSize: 14, color: colorScheme.error),
            ),
          ],
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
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

  /// Campo con la cantidad. El signo lo pone el botón elegido, pero el teclado
  /// también admite escribirlo a mano si el operador lo prefiere.
  Widget _campoCantidad({
    required ColorScheme colorScheme,
    required bool totalInvalido,
  }) {
    final borde = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(
        color: totalInvalido ? colorScheme.error : colorScheme.primary,
        width: 2,
      ),
    );

    return TextField(
      key: const ValueKey('plan_cantidad'),
      controller: _controller,
      autofocus: true,
      keyboardType: const TextInputType.numberWithOptions(signed: true),
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
      inputFormatters: [
        // Opcional: un signo menos al inicio y dígitos.
        TextInputFormatter.withFunction(
          (oldValue, newValue) =>
              RegExp(r'^-?\d*$').hasMatch(newValue.text) ? newValue : oldValue,
        ),
      ],
      decoration: InputDecoration(
        hintText: '0',
        hintStyle: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: borde,
        enabledBorder: borde,
        focusedBorder: borde,
      ),
      onChanged: (_) => setState(() => _error = null),
      onSubmitted: (_) => _guardar(),
    );
  }

  /// Botón de signo: el elegido queda resaltado. El menos se apaga cuando el
  /// plan ya está en el mínimo y no hay nada que restar.
  Widget _botonSigno({
    required Key key,
    required IconData icono,
    required String etiqueta,
    required bool quita,
    required bool habilitado,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final activo = habilitado && _quita == quita;
    final color = !habilitado
        ? colorScheme.onSurface.withValues(alpha: 0.38)
        : (activo ? colorScheme.onPrimary : colorScheme.onSurfaceVariant);
    final fondo = activo
        ? colorScheme.primary
        : colorScheme.surfaceContainerHighest;

    return Semantics(
      button: true,
      enabled: habilitado,
      selected: activo,
      label: etiqueta,
      child: SizedBox(
        width: _ladoSigno,
        height: _ladoSigno,
        child: Material(
          color: fondo,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: activo ? colorScheme.primary : colorScheme.outlineVariant,
            ),
          ),
          child: InkWell(
            key: key,
            borderRadius: BorderRadius.circular(16),
            onTap: habilitado ? () => _elegirSigno(quita: quita) : null,
            child: Icon(icono, size: 26, color: color),
          ),
        ),
      ),
    );
  }
}
