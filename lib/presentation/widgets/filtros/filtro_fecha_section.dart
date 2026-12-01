import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_theme.dart';
import '../../providers/settings_provider.dart';
import 'fecha_calendario.dart';

/// Sección de fecha del filtro, en vivo: cada cambio llama [onChanged] con el
/// filtro actualizado. Vive en la página Reporte.
///
/// La fecha se elige en un calendario embebido, sin abrir pickers a pantalla
/// completa. En Rango, el primer toque marca el inicio y el segundo el fin.
class FiltroFechaSection extends StatelessWidget {
  final FiltroData filtro;
  final ValueChanged<FiltroData> onChanged;

  const FiltroFechaSection({
    super.key,
    required this.filtro,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTipoRangoSelector(),
        const SizedBox(height: 12),
        _buildFechaSelector(),
      ],
    );
  }

  Widget _buildTipoRangoSelector() {
    return Wrap(
      spacing: 8,
      children: [
        ChoiceChip(
          label: const Text('Única'),
          selected: filtro.tipoRango == TipoRangoFecha.unico,
          onSelected: (selected) {
            if (selected) {
              onChanged(filtro.copyWith(tipoRango: TipoRangoFecha.unico));
            }
          },
        ),
        ChoiceChip(
          label: const Text('Predefinido'),
          selected: filtro.tipoRango == TipoRangoFecha.predefinido,
          onSelected: (selected) {
            if (selected) {
              onChanged(filtro.copyWith(tipoRango: TipoRangoFecha.predefinido));
            }
          },
        ),
        ChoiceChip(
          label: const Text('Rango'),
          selected: filtro.tipoRango == TipoRangoFecha.personalizado,
          onSelected: (selected) {
            if (selected) {
              onChanged(
                filtro.copyWith(tipoRango: TipoRangoFecha.personalizado),
              );
            }
          },
        ),
      ],
    );
  }

  Widget _buildFechaSelector() {
    switch (filtro.tipoRangoEffective) {
      case TipoRangoFecha.unico:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCalendario(rango: false),
            const SizedBox(height: 8),
            Text(
              'Fecha seleccionada: ${_fecha(filtro.fecha)}',
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.lightOnSurface,
              ),
            ),
          ],
        );
      case TipoRangoFecha.predefinido:
        return DropdownButton<RangoPredefinido>(
          value: filtro.predefinidoEffective,
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: RangoPredefinido.hoy, child: Text('Hoy')),
            DropdownMenuItem(value: RangoPredefinido.ayer, child: Text('Ayer')),
            DropdownMenuItem(
              value: RangoPredefinido.ultimos7,
              child: Text('Últimos 7 días'),
            ),
            DropdownMenuItem(
              value: RangoPredefinido.ultimos30,
              child: Text('Últimos 30 días'),
            ),
            DropdownMenuItem(
              value: RangoPredefinido.estaSemana,
              child: Text('Esta semana'),
            ),
            DropdownMenuItem(
              value: RangoPredefinido.esteMes,
              child: Text('Este mes'),
            ),
          ],
          onChanged: (value) {
            if (value != null) {
              onChanged(filtro.copyWith(predefinido: value));
            }
          },
        );
      case TipoRangoFecha.personalizado:
        final completo = filtro.fechaInicio != null && filtro.fechaFin != null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCalendario(rango: true),
            const SizedBox(height: 8),
            Text(
              _instruccionRango(),
              style: TextStyle(
                fontSize: 14,
                fontWeight: completo ? FontWeight.w600 : FontWeight.normal,
                color: completo ? AppTheme.primary : AppTheme.textDescription,
              ),
            ),
          ],
        );
    }
  }

  Widget _buildCalendario({required bool rango}) {
    final mesInicial = rango
        ? (filtro.fechaInicio ?? filtro.fechaFin ?? filtro.fecha)
        : filtro.fecha;
    return FechaCalendario(
      key: ValueKey(rango ? 'calendario_rango' : 'calendario_unico'),
      rango: rango,
      seleccion: rango ? null : filtro.fecha,
      inicio: rango ? filtro.fechaInicio : null,
      fin: rango ? filtro.fechaFin : null,
      mesInicial: mesInicial,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      onDia: _onDia,
    );
  }

  void _onDia(DateTime dia) {
    if (filtro.tipoRangoEffective == TipoRangoFecha.unico) {
      onChanged(filtro.copyWith(fecha: dia));
      return;
    }

    final inicio = filtro.fechaInicio;
    final fin = filtro.fechaFin;

    // Sin inicio o con un rango ya completo: este toque arranca un rango
    // nuevo. Con inicio y sin fin: este toque cierra el rango.
    if (inicio == null || fin != null) {
      onChanged(filtro.copyWith(fechaInicio: dia, fechaFin: null));
      return;
    }

    var nuevoInicio = inicio;
    var nuevoFin = dia;
    if (nuevoFin.isBefore(nuevoInicio)) {
      final tmp = nuevoInicio;
      nuevoInicio = nuevoFin;
      nuevoFin = tmp;
    }
    onChanged(filtro.copyWith(fechaInicio: nuevoInicio, fechaFin: nuevoFin));
  }

  String _instruccionRango() {
    final inicio = filtro.fechaInicio;
    final fin = filtro.fechaFin;
    if (inicio == null) {
      return 'Tocá el día de inicio y después el día de fin.';
    }
    if (fin == null) {
      return 'Ahora tocá el día de fin.';
    }
    return 'Del ${_fecha(inicio)} al ${_fecha(fin)}';
  }

  String _fecha(DateTime fecha) => '${fecha.day}/${fecha.month}/${fecha.year}';
}
