import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/services/filter_service.dart';
import '../../domain/entities/evento.dart';
import '../../domain/entities/scan_record.dart';
import '../providers/scan_provider.dart';
import '../providers/settings_provider.dart';
import 'scan_item/scan_item_constants.dart';
import 'scan_item/scan_record_card.dart';
import 'common/empty_state.dart';

class SolapinesList extends StatefulWidget {
  final ScanProvider provider;

  const SolapinesList({
    super.key,
    required this.provider,
  });

  @override
  State<SolapinesList> createState() => _SolapinesListState();
}

class _SolapinesListState extends State<SolapinesList> {
  final ScrollController _scrollController = ScrollController();
  bool _showScrollTopButton = false;

  /// Último conteo de la lista ya filtrada; lo usa el listener de scroll para
  /// decidir el botón "volver arriba" (antes miraba la lista sin filtrar).
  int _ultimoConteoFiltrado = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final hasEnoughItems = _ultimoConteoFiltrado > 5;
    final shouldShowButton = hasEnoughItems && _scrollController.offset > 500;

    if (_showScrollTopButton != shouldShowButton) {
      setState(() => _showScrollTopButton = shouldShowButton);
    }
  }

  void _scrollToTop() {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final filtro = settings.filtro;
    final orden = settings.ordenScaneados;

    return Consumer<ScanProvider>(
      builder: (context, provider, _) {
        final allRecords = provider.records;
        final recordsFiltrados = FilterService.aplicarFiltros(allRecords, filtro);

        final sortedRecords = _ordenarRecords(recordsFiltrados, orden);
        _ultimoConteoFiltrado = sortedRecords.length;

        // La vista principal solo muestra los últimos escaneos; el resto de
        // los registros sigue vivo (exportación, papelera, filtros).
        final visibles = ScanItemConstants.ultimosN(
          recordsFiltrados,
          ScanItemConstants.maxEscaneosVisibles,
          descendente: orden == OrdenScaneados.descendente,
        );

        final solapineCount = sortedRecords
            .where((r) => r.type == ScanType.solapine)
            .length;
        final tarjetaCount = sortedRecords
            .where((r) => r.type == ScanType.tarjeta)
            .length;

        return Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context, solapineCount, tarjetaCount, orden),
                _buildFiltroChips(context, filtro),
                Expanded(child: _buildList(context, visibles, filtro.eventos)),
              ],
            ),
            if (_showScrollTopButton)
              Positioned(
                bottom: 16,
                right: 16,
                child: Semantics(
                  label: 'Volver al inicio de la lista',
                  child: FloatingActionButton.small(
                    heroTag: 'scrollTop',
                    onPressed: _scrollToTop,
                    child: const Icon(Icons.arrow_upward, color: Colors.white),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  List<ScanRecord> _ordenarRecords(List<ScanRecord> records, OrdenScaneados orden) {
    final sorted = List<ScanRecord>.from(records);
    // Por último escaneo, no por scannedAt (fecha del primer registro): al
    // re-escanear con otro evento el registro debe subir al tope.
    sorted.sort((a, b) => orden == OrdenScaneados.ascendente
        ? a.ultimoEscaneo.compareTo(b.ultimoEscaneo)
        : b.ultimoEscaneo.compareTo(a.ultimoEscaneo));
    return sorted;
  }

  Widget _buildHeader(BuildContext context, int solapineCount, int tarjetaCount, OrdenScaneados orden) {
    final screenHeight = MediaQuery.of(context).size.height;
    final verticalPadding = screenHeight < 600 ? 4.0 : 8.0;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: verticalPadding),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            ScanItemConstants.getCountText(solapineCount, tarjetaCount),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Semantics(
            label: 'Cambiar orden de escaneos',
            child: IconButton(
              icon: Icon(
                orden == OrdenScaneados.descendente
                    ? Icons.arrow_downward
                    : Icons.arrow_upward,
                size: 20,
              ),
              tooltip: orden == OrdenScaneados.descendente
                  ? 'Más recientes abajo'
                  : 'Más recientes arriba',
              onPressed: () {
                final nuevos = orden == OrdenScaneados.descendente
                    ? OrdenScaneados.ascendente
                    : OrdenScaneados.descendente;
                context.read<SettingsProvider>().setOrdenScaneados(nuevos);
              },
            ),
          ),
        ],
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
    List<Evento> eventosFiltrados,
  ) {
    if (records.isEmpty) {
      return const EmptyState(
        title: 'Sin resultados',
        subtitle: 'No hay escaneos para los filtros seleccionados',
      );
    }

    final horizontalPadding = MediaQuery.of(context).size.width > 400 ? 16.0 : 8.0;

    return ListView.builder(
      controller: _scrollController,
      itemCount: records.length,
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      itemBuilder: (context, index) => ScanRecordCard(
        record: records[index],
        eventosFiltrados: eventosFiltrados,
      ),
    );
  }
}