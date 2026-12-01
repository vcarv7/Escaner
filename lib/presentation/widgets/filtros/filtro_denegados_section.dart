import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/scan_record.dart';
import '../../providers/settings_provider.dart';
import 'grupo_opciones.dart';

/// Sección del filtro de accesos, en vivo: cada toggle llama [onChanged] con
/// el filtro actualizado (lista vacía = todos).
///
/// Grupo 1: tipo de acceso denegado (múltiple / cruzado). Grupo 2: origen del
/// acceso (escaneado por cámara o torpedo del FAB).
///
/// [numeroBase] permite combinar esta sección con otras en la misma hoja de
/// filtros sin repetir los badges numerados.
class FiltroDenegadosSection extends StatelessWidget {
  final FiltroData filtro;
  final ValueChanged<FiltroData> onChanged;

  /// Número del primer grupo de la sección.
  final int numeroBase;

  const FiltroDenegadosSection({
    super.key,
    required this.filtro,
    required this.onChanged,
    this.numeroBase = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GrupoOpciones(
          numero: '$numeroBase',
          titulo: 'Tipo de acceso',
          opciones: [
            _buildOpcion(TipoDenegado.multiple, 'Acceso múltiple'),
            _buildOpcion(TipoDenegado.cruzado, 'Acceso cruzado'),
          ],
        ),
        const SizedBox(height: 12),
        GrupoOpciones(
          numero: '${numeroBase + 1}',
          titulo: 'Origen del acceso',
          opciones: [
            _buildOpcionCanal(CanalIngreso.escaneado, 'Escaneado'),
            _buildOpcionCanal(CanalIngreso.manual, 'Torpedo'),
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

  Widget _buildOpcionCanal(CanalIngreso canal, String label) {
    final seleccionado = filtro.canales.contains(canal);
    return OpcionFila(
      label: label,
      seleccionado: seleccionado,
      onToggle: () {
        final nuevos = List<CanalIngreso>.from(filtro.canales);
        if (seleccionado) {
          nuevos.remove(canal);
        } else {
          nuevos.add(canal);
        }
        onChanged(filtro.copyWith(canales: nuevos));
      },
    );
  }
}
