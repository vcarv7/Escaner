import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/evento.dart';
import '../../providers/settings_provider.dart';
import 'grupo_opciones.dart';

/// Sección de eventos del filtro, en vivo: cada toggle llama [onChanged] con
/// el filtro actualizado (lista vacía = todos).
class FiltroEventosSection extends StatelessWidget {
  final FiltroData filtro;
  final ValueChanged<FiltroData> onChanged;

  const FiltroEventosSection({
    super.key,
    required this.filtro,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GrupoOpciones(
          numero: '1',
          titulo: 'Sencillo',
          opciones: Evento.values
              .where((e) => !e.esDoble)
              .map(_buildOpcion)
              .toList(),
        ),
        const SizedBox(height: 12),
        GrupoOpciones(
          numero: '2',
          titulo: 'Doble',
          opciones: Evento.values
              .where((e) => e.esDoble)
              .map(_buildOpcion)
              .toList(),
        ),
        const SizedBox(height: 4),
        const Text(
          'Sin selección = todos',
          style: TextStyle(fontSize: 12, color: AppTheme.textDescription),
        ),
      ],
    );
  }

  Widget _buildOpcion(Evento evento) {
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
}
