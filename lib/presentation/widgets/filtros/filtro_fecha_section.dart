import 'package:flutter/material.dart';
import '../../providers/settings_provider.dart';

/// Sección de fecha del filtro, en vivo: cada cambio llama [onChanged] con el
/// filtro actualizado. Vive en la página Reporte.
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
        _buildFechaSelector(context),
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
              onChanged(filtro.copyWith(tipoRango: TipoRangoFecha.personalizado));
            }
          },
        ),
      ],
    );
  }

  Widget _buildFechaSelector(BuildContext context) {
    switch (filtro.tipoRangoEffective) {
      case TipoRangoFecha.unico:
        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Fecha'),
          subtitle: Text(
            '${filtro.fecha.day}/${filtro.fecha.month}/${filtro.fecha.year}',
          ),
          trailing: const Icon(Icons.calendar_today),
          onTap: () => _seleccionarFechaUnica(context),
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
        return Row(
          children: [
            Expanded(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Inicio', style: TextStyle(fontSize: 12)),
                subtitle: Text(
                  filtro.fechaInicio != null
                      ? '${filtro.fechaInicio!.day}/${filtro.fechaInicio!.month}/${filtro.fechaInicio!.year}'
                      : 'Seleccionar',
                ),
                trailing: const Icon(Icons.calendar_today, size: 20),
                onTap: () => _seleccionarExtremo(context, esInicio: true),
              ),
            ),
            const Text(' - '),
            Expanded(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Fin', style: TextStyle(fontSize: 12)),
                subtitle: Text(
                  filtro.fechaFin != null
                      ? '${filtro.fechaFin!.day}/${filtro.fechaFin!.month}/${filtro.fechaFin!.year}'
                      : 'Seleccionar',
                ),
                trailing: const Icon(Icons.calendar_today, size: 20),
                onTap: () => _seleccionarExtremo(context, esInicio: false),
              ),
            ),
          ],
        );
    }
  }

  Future<void> _seleccionarFechaUnica(BuildContext context) async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: filtro.fecha,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (fecha != null) {
      onChanged(filtro.copyWith(fecha: fecha));
    }
  }

  Future<void> _seleccionarExtremo(
    BuildContext context, {
    required bool esInicio,
  }) async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: esInicio
          ? (filtro.fechaInicio ?? DateTime.now())
          : (filtro.fechaFin ?? DateTime.now()),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (fecha == null) return;

    var inicio = filtro.fechaInicio;
    var fin = filtro.fechaFin;
    if (esInicio) {
      inicio = fecha;
    } else {
      fin = fecha;
    }
    // Normaliza: si el rango quedó invertido, se intercambia.
    if (inicio != null && fin != null && inicio.isAfter(fin)) {
      final tmp = inicio;
      inicio = fin;
      fin = tmp;
    }
    onChanged(filtro.copyWith(fechaInicio: inicio, fechaFin: fin));
  }
}
