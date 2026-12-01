import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/puerta.dart';
import '../../providers/settings_provider.dart';
import 'grupo_opciones.dart';

/// Sección de puertas del filtro, en vivo.
///
/// Primero se elige el complejo (igual que el selector del Cajero) y recién
/// después se listan sus puertas. La selección es múltiple y se conserva al
/// cambiar de complejo: el filtro puede mezclar puertas de varios complejos.
class FiltroPuertasSection extends StatefulWidget {
  final FiltroData filtro;
  final ValueChanged<FiltroData> onChanged;

  const FiltroPuertasSection({
    super.key,
    required this.filtro,
    required this.onChanged,
  });

  @override
  State<FiltroPuertasSection> createState() => _FiltroPuertasSectionState();
}

class _FiltroPuertasSectionState extends State<FiltroPuertasSection> {
  String? _complejoSeleccionado;

  @override
  void initState() {
    super.initState();
    _complejoSeleccionado = _complejoInicial();
  }

  /// Si ya hay puertas filtradas, abre en el complejo de la primera. Sin
  /// filtro arranca sin complejo, como el selector del Cajero.
  String? _complejoInicial() {
    for (final numero in widget.filtro.puertas) {
      for (final puerta in PuertaService.puertas) {
        if (puerta.numero == numero) return puerta.complejo;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final complejos = PuertaService.complejos;
    final puertas = _complejoSeleccionado == null
        ? const <Puerta>[]
        : PuertaService.getPuertasPorComplejo(_complejoSeleccionado!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          key: const ValueKey('filtro_puertas_complejo'),
          initialValue: _complejoSeleccionado,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Complejo',
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          items: complejos.map((complejo) {
            return DropdownMenuItem(
              value: complejo,
              child: Text(complejo, style: const TextStyle(fontSize: 14)),
            );
          }).toList(),
          onChanged: (value) {
            setState(() => _complejoSeleccionado = value);
          },
        ),
        const SizedBox(height: 12),
        if (_complejoSeleccionado == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Elegí un complejo para ver sus puertas',
              style: TextStyle(fontSize: 14, color: AppTheme.textDescription),
            ),
          )
        else
          for (var i = 0; i < puertas.length; i++) ...[
            OpcionFila(
              label: puertas[i].numero,
              seleccionado: widget.filtro.puertas.contains(puertas[i].numero),
              onToggle: () => _toggle(puertas[i].numero),
            ),
            if (i < puertas.length - 1) const Divider(height: 1),
          ],
        const SizedBox(height: 8),
        const Text(
          'Sin selección = todas',
          style: TextStyle(fontSize: 12, color: AppTheme.textDescription),
        ),
      ],
    );
  }

  void _toggle(String puerta) {
    final nuevas = List<String>.from(widget.filtro.puertas);
    if (nuevas.contains(puerta)) {
      nuevas.remove(puerta);
    } else {
      nuevas.add(puerta);
    }
    widget.onChanged(widget.filtro.copyWith(puertas: nuevas));
  }
}
