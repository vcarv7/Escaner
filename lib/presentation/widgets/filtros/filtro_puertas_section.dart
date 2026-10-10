import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/puerta.dart';
import '../../providers/settings_provider.dart';
import 'grupo_opciones.dart';

/// Sección de puertas del filtro, en vivo: cada toggle llama [onChanged] con
/// el filtro actualizado (lista vacía = todas).
class FiltroPuertasSection extends StatelessWidget {
  final FiltroData filtro;
  final ValueChanged<FiltroData> onChanged;

  const FiltroPuertasSection({
    super.key,
    required this.filtro,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final complejos = PuertaService.complejos;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < complejos.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          GrupoOpciones(
            numero: '${i + 1}',
            titulo: complejos[i],
            opciones: PuertaService.getPuertasPorComplejo(complejos[i])
                .map((p) => _buildOpcion(p.numero))
                .toList(),
          ),
        ],
        const SizedBox(height: 4),
        const Text(
          'Sin selección = todas',
          style: TextStyle(fontSize: 12, color: AppTheme.textDescription),
        ),
      ],
    );
  }

  Widget _buildOpcion(String puerta) {
    final seleccionado = filtro.puertas.contains(puerta);
    return OpcionFila(
      label: puerta,
      seleccionado: seleccionado,
      onToggle: () {
        final nuevas = List<String>.from(filtro.puertas);
        if (seleccionado) {
          nuevas.remove(puerta);
        } else {
          nuevas.add(puerta);
        }
        onChanged(filtro.copyWith(puertas: nuevas));
      },
    );
  }
}
