import 'package:material_ui/material_ui.dart';

import '../../../core/constants/motivo_manual.dart';

class AddManualDialog extends StatefulWidget {
  /// Recibe el código escrito y el motivo ya resuelto: la etiqueta fija o el
  /// texto libre cuando se eligió "Otro".
  final void Function(String codigo, String motivo) onAdd;

  const AddManualDialog({super.key, required this.onAdd});

  static Future<void> show(
    BuildContext context,
    void Function(String codigo, String motivo) onAdd,
  ) {
    return showDialog(
      context: context,
      builder: (context) => AddManualDialog(onAdd: onAdd),
    );
  }

  @override
  State<AddManualDialog> createState() => _AddManualDialogState();
}

class _AddManualDialogState extends State<AddManualDialog> {
  final TextEditingController _codigoController = TextEditingController();
  final TextEditingController _otroController = TextEditingController();
  final FocusNode _codigoFocus = FocusNode();

  String? _motivo;

  bool get _esOtro => _motivo == MotivoManual.otro;

  /// Lo que se guarda en la hoja: la etiqueta fija o el texto de "Otro".
  String get _motivoFinal =>
      _esOtro ? _otroController.text.trim() : (_motivo ?? '');

  /// El motivo es obligatorio: la columna MOTIVO de la hoja oficial no puede
  /// quedar vacía en un ingreso manual. Con "Otro" también hace falta el
  /// texto, porque "Otro" no es un motivo.
  bool get _puedeAgregar {
    if (_codigoController.text.trim().isEmpty) return false;
    if (_motivo == null) return false;
    if (_esOtro && _otroController.text.trim().isEmpty) return false;
    return true;
  }

  @override
  void dispose() {
    _codigoController.dispose();
    _otroController.dispose();
    _codigoFocus.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_puedeAgregar) return;
    final codigo = _codigoController.text.trim();
    final motivo = _motivoFinal;
    Navigator.of(context).pop();
    widget.onAdd(codigo, motivo);
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets;

    return AlertDialog(
      title: const Text('Agregar Solapín', style: TextStyle(fontSize: 20)),
      content: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.only(bottom: viewInsets.bottom > 0 ? 8 : 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                label: 'Ingresa el número de solapín',
                child: TextField(
                  key: const ValueKey('manual_codigo'),
                  controller: _codigoController,
                  focusNode: _codigoFocus,
                  style: const TextStyle(fontSize: 20),
                  decoration: const InputDecoration(
                    hintText: 'Ingresa el número de solapín',
                    hintStyle: TextStyle(fontSize: 16),
                    border: OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.characters,
                  keyboardType: TextInputType.visiblePassword,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(height: 12),
              Semantics(
                label: 'Motivo del ingreso manual',
                child: DropdownButtonFormField<String>(
                  key: const ValueKey('manual_motivo'),
                  initialValue: _motivo,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Motivo',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: MotivoManual.opciones
                      .map(
                        (motivo) => DropdownMenuItem(
                          value: motivo,
                          child: Text(
                            motivo,
                            style: const TextStyle(fontSize: 14),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _motivo = value),
                ),
              ),
              if (_esOtro) ...[
                const SizedBox(height: 12),
                Semantics(
                  label: 'Escribe el motivo del ingreso manual',
                  child: TextField(
                    key: const ValueKey('manual_otro'),
                    controller: _otroController,
                    style: const TextStyle(fontSize: 16),
                    decoration: const InputDecoration(
                      hintText: 'Escribe el motivo',
                      hintStyle: TextStyle(fontSize: 14),
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _submit(),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        Semantics(
          label: 'Cancelar ingreso manual',
          child: TextButton(
            key: const ValueKey('manual_cancelar'),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar', style: TextStyle(fontSize: 16)),
          ),
        ),
        Semantics(
          label: 'Agregar Solapín manualmente',
          child: TextButton(
            key: const ValueKey('manual_agregar'),
            onPressed: _puedeAgregar ? _submit : null,
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.primary,
            ),
            child: const Text('Agregar', style: TextStyle(fontSize: 16)),
          ),
        ),
      ],
    );
  }
}
