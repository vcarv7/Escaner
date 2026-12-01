import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/scan_record.dart';
import '../../providers/settings_provider.dart';
import 'grupo_opciones.dart';

/// Sección del filtro de accesos por credencial presentada.
///
/// Grupo 1: credencial (solapín / tarjeta). Grupo 2: tipo de tarjeta, que
/// aparece solo cuando Tarjeta está seleccionada y hay tipos cargados. Los
/// tipos salen de los registros cargados (no del catálogo): así no se ofrecen
/// opciones con cero resultados.
class FiltroCredencialSection extends StatelessWidget {
  final FiltroData filtro;
  final ValueChanged<FiltroData> onChanged;

  /// Tipos de tarjeta distintos presentes en los registros cargados.
  final List<String> tiposTarjeta;

  /// Número del primer grupo: la hoja de filtros combina varias secciones.
  final int numeroBase;

  /// Si es false, no repite "Sin selección = todos" al pie (otra sección de la
  /// misma hoja ya lo muestra).
  final bool mostrarAyuda;

  const FiltroCredencialSection({
    super.key,
    required this.filtro,
    required this.onChanged,
    this.tiposTarjeta = const [],
    this.numeroBase = 1,
    this.mostrarAyuda = true,
  });

  @override
  Widget build(BuildContext context) {
    final muestraTipos =
        filtro.credenciales.contains(ScanType.tarjeta) &&
        tiposTarjeta.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GrupoOpciones(
          numero: '$numeroBase',
          titulo: 'Credencial',
          opciones: [
            _buildCredencial(ScanType.solapine, 'Solapín'),
            _buildCredencial(ScanType.tarjeta, 'Tarjeta'),
          ],
        ),
        if (muestraTipos) ...[
          const SizedBox(height: 12),
          GrupoOpciones(
            numero: '${numeroBase + 1}',
            titulo: 'Tipo de tarjeta',
            opciones: [for (final tipo in tiposTarjeta) _buildTipo(tipo)],
          ),
        ],
        if (mostrarAyuda) ...[
          const SizedBox(height: 4),
          const Text(
            'Sin selección = todos',
            style: TextStyle(fontSize: 12, color: AppTheme.textDescription),
          ),
        ],
      ],
    );
  }

  Widget _buildCredencial(ScanType credencial, String label) {
    final seleccionado = filtro.credenciales.contains(credencial);
    return OpcionFila(
      label: label,
      seleccionado: seleccionado,
      onToggle: () {
        final nuevos = List<ScanType>.from(filtro.credenciales);
        if (seleccionado) {
          nuevos.remove(credencial);
        } else {
          nuevos.add(credencial);
        }
        // Sin tarjeta no hay tipo que valga: se limpia para no dejar un filtro
        // oculto que seguiría recortando la lista.
        final conservarTipos = nuevos.contains(ScanType.tarjeta);
        onChanged(
          filtro.copyWith(
            credenciales: nuevos,
            tiposTarjeta: conservarTipos
                ? filtro.tiposTarjeta
                : const <String>[],
          ),
        );
      },
    );
  }

  Widget _buildTipo(String tipo) {
    final seleccionado = filtro.tiposTarjeta.contains(tipo);
    return OpcionFila(
      label: tipo,
      seleccionado: seleccionado,
      onToggle: () {
        final nuevos = List<String>.from(filtro.tiposTarjeta);
        if (seleccionado) {
          nuevos.remove(tipo);
        } else {
          nuevos.add(tipo);
        }
        onChanged(filtro.copyWith(tiposTarjeta: nuevos));
      },
    );
  }
}
