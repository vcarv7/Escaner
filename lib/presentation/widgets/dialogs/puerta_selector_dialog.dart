import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/puerta.dart';

class PuertaSelectorDialog extends StatefulWidget {
  final String? initialPuerta;

  const PuertaSelectorDialog({super.key, this.initialPuerta});

  static Future<String?> show(BuildContext context, {String? initialPuerta}) async {
    return showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (context) => PuertaSelectorDialog(initialPuerta: initialPuerta),
    );
  }

  @override
  State<PuertaSelectorDialog> createState() => _PuertaSelectorDialogState();
}

class _PuertaSelectorDialogState extends State<PuertaSelectorDialog> {
  String? _puertaSeleccionada;
  String? _comedorSeleccionado;

  @override
  void initState() {
    super.initState();
    _puertaSeleccionada = widget.initialPuerta;
    if (_puertaSeleccionada != null) {
      _comedorSeleccionado = PuertaService.puertas
          .firstWhere((p) => p.numero == _puertaSeleccionada)
          .comedor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final comedores = PuertaService.comedores;
    final puertas = _comedorSeleccionado == null
        ? const <Puerta>[]
        : PuertaService.getPuertasPorComedor(_comedorSeleccionado!);

    return AlertDialog(
      titlePadding: const EdgeInsets.only(top: 12, left: 20, right: 16),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Puerta', style: TextStyle(fontSize: 18)),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _comedorSeleccionado,
              decoration: const InputDecoration(
                labelText: 'Comedor',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              items: comedores.map((comedor) {
                return DropdownMenuItem(
                  value: comedor,
                  child: Text(comedor, style: const TextStyle(fontSize: 14)),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _comedorSeleccionado = value;
                  _puertaSeleccionada = null;
                });
              },
            ),
            const SizedBox(height: 12),
            if (puertas.isNotEmpty)
              SizedBox(
                height: 180,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: puertas.length,
                  itemBuilder: (context, index) => _buildOpcion(
                    puertas[index],
                    esUltima: index == puertas.length - 1,
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar', style: TextStyle(fontSize: 15)),
        ),
        FilledButton(
          onPressed: _puertaSeleccionada != null
              ? () => Navigator.of(context).pop(_puertaSeleccionada)
              : null,
          child: const Text('Aceptar', style: TextStyle(fontSize: 15)),
        ),
      ],
    );
  }

  /// Misma fila que el selector de eventos: radio de 26 con crimson al
  /// seleccionar y gris cuando no, texto 16 y separador entre opciones.
  Widget _buildOpcion(Puerta puerta, {required bool esUltima}) {
    final seleccionada = _puertaSeleccionada == puerta.numero;
    return Column(
      children: [
        InkWell(
          onTap: () => setState(() => _puertaSeleccionada = puerta.numero),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
            child: Row(
              children: [
                Icon(
                  seleccionada
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  size: 26,
                  color: seleccionada
                      ? AppTheme.primary
                      : AppTheme.textDescription,
                ),
                const SizedBox(width: 12),
                Text(puerta.numero, style: const TextStyle(fontSize: 16)),
              ],
            ),
          ),
        ),
        if (!esUltima) const Divider(height: 1),
      ],
    );
  }
}
