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
import 'plan/plan_strip.dart';

/// Lista de escaneos.
///
/// - Escáner: `filtro: null` + `limite: 3` → feed de últimos escaneos, sin
///   filtros ni chips.
/// - Reporte: filtro real + `limite: null` → todos los resultados del filtro,
///   ordenados por el intento que matchea.
class SolapinesList extends StatelessWidget {
  final ScanProvider provider;

  /// Filtro a aplicar. `null` = feed sin filtrar del escáner.
  final FiltroData? filtro;

  /// Máximo de tarjetas a mostrar. `null` = sin tope (Reporte).
  final int? limite;

  /// Evento seleccionado en el AppBar. Solo lo usa el feed del escáner para
  /// el contador: solapines de HOY de ese evento ("si cambio a Doble
  /// desayuno, el contador arranca en 0").
  final Evento? eventoActual;

  /// Puerta seleccionada; el feed la muestra junto al evento en el header.
  final String? puertaActual;

  /// Cuando se pasa, la lista se dibuja como un único scroll (header + chips +
  /// tarjetas) atado a este controller. El Cajero ya no tiene panel deslizante,
  /// así que hoy ninguna pantalla lo pasa.
  final ScrollController? scrollController;

  const SolapinesList({
    super.key,
    required this.provider,
    this.filtro,
    this.limite = 3,
    this.eventoActual,
    this.puertaActual,
    this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final filtroActual = filtro;

    return ListenableBuilder(
      listenable: provider,
      builder: (context, _) {
        final List<ScanRecord> conjunto;
        final List<ScanRecord> ordenados;
        final List<ScanRecord> paraContar;

        if (filtroActual == null) {
          // Feed del escáner: SOLO los escaneos de HOY del evento seleccionado
          // —al cambiar el día o el evento arranca vacío—, últimos por
          // actividad. Sin evento, los de hoy de cualquier evento (el escáner
          // está bloqueado igual). Lo demás queda en Reporte.
          final hoy = DateTime.now();
          final evento = eventoActual;
          conjunto = provider.records
              .where((r) =>
                  r.tieneActividadEnDia(hoy) &&
                  (evento == null || r.tieneEventoEnDia(evento, hoy)))
              .toList();
          ordenados = List<ScanRecord>.from(conjunto)
            ..sort((a, b) => b.ultimoEscaneo.compareTo(a.ultimoEscaneo));
          // El contador del feed salió: la franja del plan usa
          // `pasesValidosLocales` y Reporte cuenta el conjunto filtrado.
          paraContar = const <ScanRecord>[];
        } else {
          conjunto =
              FilterService.aplicarFiltros(provider.records, filtroActual);
          ordenados = FilterService.ordenarPorIntentoCoincidente(
            conjunto,
            filtroActual,
          );
          paraContar = conjunto;
        }

        final visibles = limite == null
            ? ordenados
            : ordenados.take(limite!).toList();

        final solapineCount =
            paraContar.where((r) => r.type == ScanType.solapine).length;
        final tarjetaCount =
            paraContar.where((r) => r.type == ScanType.tarjeta).length;

        final header = filtroActual == null
            ? _buildPlanStrip(provider)
            : _buildHeader(context, solapineCount, tarjetaCount);
        final chips = filtroActual == null
            ? const SizedBox.shrink()
            : _buildFiltroChips(context, filtroActual);

        // Modo scroll único: header, chips y tarjetas comparten controller.
        if (scrollController != null) {
          return _buildScrollable(context, visibles, filtroActual, header, chips);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // El feed del escáner gestiona el plan de comidas; Reporte
            // conserva el contador del conjunto filtrado.
            header,
            chips,
            Expanded(child: _buildList(context, visibles, filtroActual)),
          ],
        );
      },
    );
  }

  /// Lista embebida en el panel: header, chips y tarjetas dentro del mismo
  /// `CustomScrollView` atado al controller del panel.
  Widget _buildScrollable(
    BuildContext context,
    List<ScanRecord> records,
    FiltroData? filtro,
    Widget header,
    Widget chips,
  ) {
    return CustomScrollView(
      controller: scrollController,
      slivers: [
        SliverToBoxAdapter(child: header),
        SliverToBoxAdapter(child: chips),
        if (records.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              compact: true,
              title: 'Sin resultados',
              subtitle: filtro == null
                  ? 'Los escaneos aparecerán acá'
                  : 'No hay escaneos para los filtros seleccionados',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            sliver: SliverList.builder(
              itemCount: records.length,
              itemBuilder: (context, index) =>
                  _buildCard(context, records[index], filtro),
            ),
          ),
      ],
    );
  }

  /// Franja del plan: sin evento no muestra nada; el consumo sale de los
  /// pases válidos locales del evento/día. El Cajero usa su barra de métricas,
  /// así que este header solo aparece si se lista el feed sin filtro.
  Widget _buildPlanStrip(ScanProvider provider) {
    final evento = eventoActual;
    if (evento == null) return const SizedBox.shrink();
    return PlanStrip(
      evento: evento,
      consumidas: provider.pasesValidosLocales(evento, DateTime.now()),
      puerta: puertaActual,
    );
  }

  /// Contador del conjunto listado (solo Reporte): refleja el filtro
  /// completo. Se oculta cuando no hay nada: el único mensaje de vacío es el
  /// EmptyState.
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

    if (filtro.eventos.isEmpty &&
        filtro.puertas.isEmpty &&
        filtro.tiposDenegados.isEmpty &&
        !mostrarChipFecha) {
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
          for (final tipo in filtro.tiposDenegados)
            Chip(
              label: Text(
                tipo == TipoDenegado.multiple ? 'Múltiple' : 'Cruzado',
                style: const TextStyle(fontSize: 12),
              ),
              onDeleted: () {
                context.read<SettingsProvider>().setFiltro(
                  filtro.copyWith(
                    tiposDenegados: filtro.tiposDenegados
                        .where((t) => t != tipo)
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
    FiltroData? filtro,
  ) {
    if (records.isEmpty) {
      return EmptyState(
        title: 'Sin resultados',
        subtitle: filtro == null
            ? 'Los escaneos aparecerán acá'
            : 'No hay escaneos para los filtros seleccionados',
      );
    }

    final horizontalPadding = MediaQuery.of(context).size.width > 400 ? 16.0 : 8.0;

    return ListView.builder(
      itemCount: records.length,
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      itemBuilder: (context, index) =>
          _buildCard(context, records[index], filtro),
    );
  }

  /// Tarjeta de un registro con la referencia resuelta por el filtro (o por el
  /// evento del feed). Compartida por la lista de Reporte y el panel del home.
  Widget _buildCard(
    BuildContext context,
    ScanRecord record,
    FiltroData? filtro,
  ) {
    final evento = eventoActual;
    return ScanRecordCard(
      record: record,
      eventosFiltrados:
          filtro?.eventos ?? (evento == null ? const [] : [evento]),
      referencia: filtro == null
          ? (evento == null ? null : record.ultimoIntentoPara([evento]))
          : FilterService.ultimoIntentoCoincidente(record, filtro),
    );
  }
}
