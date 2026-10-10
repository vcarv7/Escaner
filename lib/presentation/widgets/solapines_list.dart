import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/services/filter_service.dart';
import '../../domain/entities/scan_record.dart';
import '../providers/scan_provider.dart';
import '../providers/settings_provider.dart';
import 'scan_item/scan_item_constants.dart';
import 'scan_item/scan_record_card.dart';
import 'common/empty_state.dart';

class SolapinesList extends StatelessWidget {
  final ScanProvider provider;

  const SolapinesList({
    super.key,
    required this.provider,
  });

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final filtro = settings.filtro;

    return Consumer<ScanProvider>(
      builder: (context, provider, _) {
        final allRecords = provider.records;
        final recordsFiltrados = FilterService.aplicarFiltros(allRecords, filtro);

        // La vista principal solo muestra los últimos escaneos —ordenados por
        // la hora del intento que MATCHEA el filtro (fecha incluida)—, más
        // reciente primero; el resto sigue vivo (exportación, papelera).
        final visibles = FilterService.ordenarPorIntentoCoincidente(
          recordsFiltrados,
          filtro,
        ).take(ScanItemConstants.maxEscaneosVisibles).toList();

        final solapineCount = recordsFiltrados
            .where((r) => r.type == ScanType.solapine)
            .length;
        final tarjetaCount = recordsFiltrados
            .where((r) => r.type == ScanType.tarjeta)
            .length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context, solapineCount, tarjetaCount),
            _buildFiltroChips(context, filtro),
            Expanded(child: _buildList(context, visibles, filtro)),
          ],
        );
      },
    );
  }

  /// Contador del conjunto filtrado (evento + puerta + fecha). Se oculta
  /// cuando no hay nada: el único mensaje de vacío es el del EmptyState.
  Widget _buildHeader(
    BuildContext context,
    int solapineCount,
    int tarjetaCount,
  ) {
    if (solapineCount == 0 && tarjetaCount == 0) {
      return const SizedBox.shrink();
    }

    final screenHeight = MediaQuery.of(context).size.height;
    final verticalPadding = screenHeight < 600 ? 4.0 : 8.0;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: verticalPadding),
      child: Text(
        ScanItemConstants.getCountText(solapineCount, tarjetaCount),
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
  }

  Widget _buildFiltroChips(BuildContext context, FiltroData filtro) {
    // El chip de fecha es visible siempre que el filtro restrinja algo
    // distinto al default (única = hoy). Antes, una fecha única vieja filtraba
    // en silencio y la lista parecía "vacía" sin ninguna pista.
    final hoy = DateTime.now();
    final esUnicoHoy = filtro.tipoRangoEffective == TipoRangoFecha.unico &&
        filtro.fecha.year == hoy.year &&
        filtro.fecha.month == hoy.month &&
        filtro.fecha.day == hoy.day;
    final rangoVacio = filtro.tipoRangoEffective == TipoRangoFecha.personalizado &&
        filtro.fechaInicio == null &&
        filtro.fechaFin == null;
    final mostrarChipFecha = !esUnicoHoy && !rangoVacio;

    if (filtro.eventos.isEmpty && filtro.puertas.isEmpty && !mostrarChipFecha) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Wrap(
        spacing: 8,
        children: [
          if (mostrarChipFecha)
            Chip(
              label: Text(
                filtro.fechaDisplayText,
                style: const TextStyle(fontSize: 12),
              ),
              onDeleted: () {
                context.read<SettingsProvider>().setFiltro(
                  filtro.copyWith(
                    tipoRango: TipoRangoFecha.unico,
                    fecha: DateTime.now(),
                    fechaInicio: null,
                    fechaFin: null,
                  ),
                );
              },
            ),
          for (final evento in filtro.eventos)
            Chip(
              label: Text(
                evento.displayName,
                style: const TextStyle(fontSize: 12),
              ),
              onDeleted: () {
                context.read<SettingsProvider>().setFiltro(
                  filtro.copyWith(
                    eventos: filtro.eventos
                        .where((e) => e != evento)
                        .toList(),
                  ),
                );
              },
            ),
          for (final puerta in filtro.puertas)
            Chip(
              label: Text(
                'Puerta $puerta',
                style: const TextStyle(fontSize: 12),
              ),
              onDeleted: () {
                context.read<SettingsProvider>().setFiltro(
                  filtro.copyWith(
                    puertas: filtro.puertas
                        .where((p) => p != puerta)
                        .toList(),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    List<ScanRecord> records,
    FiltroData filtro,
  ) {
    if (records.isEmpty) {
      return const EmptyState(
        title: 'Sin resultados',
        subtitle: 'No hay escaneos para los filtros seleccionados',
      );
    }

    final horizontalPadding = MediaQuery.of(context).size.width > 400 ? 16.0 : 8.0;

    return ListView.builder(
      itemCount: records.length,
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      itemBuilder: (context, index) {
        final record = records[index];
        return ScanRecordCard(
          record: record,
          eventosFiltrados: filtro.eventos,
          // El intento que matchea el filtro completo manda la vista de la
          // tarjeta: fila, badge, fecha y denegados de ese día.
          referencia: FilterService.ultimoIntentoCoincidente(record, filtro),
        );
      },
    );
  }
}
