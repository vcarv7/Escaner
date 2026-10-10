import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/evento.dart';
import '../../../domain/entities/puerta.dart';
import '../../providers/settings_provider.dart';
import 'grupo_opciones.dart';

/// Sección de eventos y puertas del filtro, en vivo: cada toggle llama
/// [onChanged] con el filtro actualizado (listas vacías = todos).
class FiltroEventoPuertaSection extends StatelessWidget {
  final FiltroData filtro;
  final ValueChanged<FiltroData> onChanged;

  const FiltroEventoPuertaSection({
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
        const Text(
          'Eventos',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        const SizedBox(height: 8),
        GrupoOpciones(
          numero: '1',
          titulo: 'Sencillo',
          opciones: Evento.values
              .where((e) => !e.esDoble)
              .map(_buildOpcionEvento)
              .toList(),
        ),
        const SizedBox(height: 12),
        GrupoOpciones(
          numero: '2',
          titulo: 'Doble',
          opciones: Evento.values
              .where((e) => e.esDoble)
              .map(_buildOpcionEvento)
              .toList(),
        ),
        const SizedBox(height: 16),
        const Text(
          'Puertas',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < complejos.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          GrupoOpciones(
            numero: '${i + 1}',
            titulo: complejos[i],
            opciones: PuertaService.getPuertasPorComplejo(complejos[i])
                .map((p) => _buildOpcionPuerta(p.numero))
                .toList(),
          ),
        ],
        const SizedBox(height: 4),
        const Text(
          'Sin selección = todos',
          style: TextStyle(fontSize: 12, color: AppTheme.textDescription),
        ),
      ],
    );
  }

  Widget _buildOpcionEvento(Evento evento) {
    final seleccionado = filtro.eventos.contains(evento);
    return OpcionFila(
      label: evento.displayName,
      seleccionado: seleccionado,
      onToggle: () {
        final nuevos = List<Evento>.from(filtro.eventos);
        if (seleccionado) {
          nuevos.remove(evento);
        } else {
          nuevos.add(evento);
        }
        onChanged(filtro.copyWith(eventos: nuevos));
      },
    );
  }

  Widget _buildOpcionPuerta(String puerta) {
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
