import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/scan_record.dart';
import '../../providers/settings_provider.dart';
import 'grupo_opciones.dart';

/// Sección del filtro por tipo de acceso denegado, en vivo: cada toggle llama
/// [onChanged] con el filtro actualizado (lista vacía = todos).
class FiltroDenegadosSection extends StatelessWidget {
  final FiltroData filtro;
  final ValueChanged<FiltroData> onChanged;

  const FiltroDenegadosSection({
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
          titulo: 'Tipo de acceso',
          opciones: [
            _buildOpcion(TipoDenegado.multiple, 'Acceso múltiple'),
            _buildOpcion(TipoDenegado.cruzado, 'Acceso cruzado'),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Sin selección = todos',
          style: TextStyle(fontSize: 12, color: AppTheme.textDescription),
        ),
      ],
    );
  }

  Widget _buildOpcion(TipoDenegado tipo, String label) {
    final seleccionado = filtro.tiposDenegados.contains(tipo);
    return OpcionFila(
      label: label,
      seleccionado: seleccionado,
      onToggle: () {
        final nuevos = List<TipoDenegado>.from(filtro.tiposDenegados);
        if (seleccionado) {
          nuevos.remove(tipo);
        } else {
          nuevos.add(tipo);
        }
        onChanged(filtro.copyWith(tiposDenegados: nuevos));
      },
    );
  }
}
