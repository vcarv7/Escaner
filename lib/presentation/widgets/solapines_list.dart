import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/scanner_theme.dart';
import '../../data/services/filter_service.dart';
import '../../domain/entities/acceso_item.dart';
import '../../domain/entities/evento.dart';
import '../../domain/entities/scan_record.dart';
import '../providers/scan_provider.dart';
import '../providers/settings_provider.dart';
import 'common/empty_state.dart';
import 'plan/plan_strip.dart';
import 'reporte/reporte_header.dart';
import 'scan_item/scan_record_card.dart';

/// Lista de escaneos.
///
/// - Escáner: `filtro: null` + `limite: 3` → feed de últimos escaneos, sin
///   filtros ni chips.
/// - Reporte: filtro real + `limite: null` → todos los accesos del filtro,
///   ordenados por el intento que matchea. Un acceso es (persona, día, evento):
///   la misma persona con pases en dos días deja dos tarjetas.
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
        final List<AccesoItem> items;

        if (filtroActual == null) {
          // Feed del escáner: SOLO los escaneos de HOY del evento seleccionado
          // —al cambiar el día o el evento arranca vacío—, últimos por
          // actividad. Sin evento, los de hoy de cualquier evento (el escáner
          // está bloqueado igual). Lo demás queda en Reporte.
          final hoy = DateTime.now();
          final evento = eventoActual;
          final conjunto = provider.records
              .where(
                (r) =>
                    r.tieneActividadEnDia(hoy) &&
                    (evento == null || r.tieneEventoEnDia(evento, hoy)),
              )
              .toList()
            ..sort((a, b) => b.ultimoEscaneo.compareTo(a.ultimoEscaneo));
          items = [
            for (final record in conjunto)
              AccesoItem(
                record: record,
                clave: record.ultimoEscaneo,
                intento:
                    evento == null ? null : record.ultimoIntentoPara([evento]),
              ),
          ];
        } else {
          // Reporte: una tarjeta por acceso (persona, día y evento), no una
          // por persona: el rango puede traer varios días de la misma persona.
          items = FilterService.intentosCoincidentes(
            provider.records,
            filtroActual,
          );
        }

        final visibles = limite == null
            ? items
            : items.take(limite!).toList();

        final solapineCount = items
            .where((item) => item.record.type == ScanType.solapine)
            .length;
        final tarjetaCount = items
            .where((item) => item.record.type == ScanType.tarjeta)
            .length;
        // Torpedos por acceso: los que cogieron comida con ingreso manual y
        // que están dentro del filtro. El feed no muestra esta métrica.
        final torpedoCount = filtroActual == null
            ? 0
            : items.where((item) => item.tienePaseManualValido).length;

        final header = filtroActual == null
            ? _buildPlanStrip(provider)
            : ReporteHeader(
                solapineCount: solapineCount,
                tarjetaCount: tarjetaCount,
                torpedoCount: torpedoCount,
                mostrarTorpedos:
                    filtroActual.canales.contains(CanalIngreso.manual),
                filtros: _buildFiltroChips(context, filtroActual),
              );

        // Scroll único: cabecera y tarjetas. La cabecera se va con el scroll,
        // así no come alto fijo ni corta la primera card.
        return _buildScrollable(context, visibles, filtroActual, header);
      },
    );
  }

  /// Lista con cabecera y tarjetas dentro del mismo `CustomScrollView`. La
  /// cabecera se desplaza con la lista: no queda fija ni corta la primera
  /// card. El padding inferior deja libre el FAB de Exportar.
  Widget _buildScrollable(
    BuildContext context,
    List<AccesoItem> items,
    FiltroData? filtro,
    Widget header,
  ) {
    return CustomScrollView(
      controller: scrollController,
      slivers: [
        SliverToBoxAdapter(child: header),
        if (items.isEmpty)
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
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
            sliver: SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, index) =>
                  _buildCard(context, items[index], filtro),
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

  List<Widget> _buildFiltroChips(BuildContext context, FiltroData filtro) {
    // El chip de fecha es visible siempre que el filtro restrinja algo
    // distinto al default (única = hoy). Antes, una fecha única vieja filtraba
    // en silencio y la lista parecía "vacía" sin ninguna pista.
    final hoy = DateTime.now();
    final esUnicoHoy =
        filtro.tipoRangoEffective == TipoRangoFecha.unico &&
        filtro.fecha.year == hoy.year &&
        filtro.fecha.month == hoy.month &&
        filtro.fecha.day == hoy.day;
    final rangoVacio =
        filtro.tipoRangoEffective == TipoRangoFecha.personalizado &&
        filtro.fechaInicio == null &&
        filtro.fechaFin == null;
    final mostrarChipFecha = !esUnicoHoy && !rangoVacio;

    if (filtro.eventos.isEmpty &&
        filtro.puertas.isEmpty &&
        filtro.tiposDenegados.isEmpty &&
        filtro.canales.isEmpty &&
        filtro.credenciales.isEmpty &&
        filtro.tiposTarjeta.isEmpty &&
        !mostrarChipFecha) {
      return const [];
    }

    return [
      if (mostrarChipFecha)
        _FiltroChip(
          label: filtro.fechaDisplayText,
          semanticsLabel: 'Quitar filtro de fecha: ${filtro.fechaDisplayText}',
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
        _FiltroChip(
          label: evento.displayName,
          semanticsLabel: 'Quitar filtro de evento: ${evento.displayName}',
          onDeleted: () {
            context.read<SettingsProvider>().setFiltro(
              filtro.copyWith(
                eventos: filtro.eventos.where((e) => e != evento).toList(),
              ),
            );
          },
        ),
      for (final puerta in filtro.puertas)
        _FiltroChip(
          label: 'Puerta $puerta',
          semanticsLabel: 'Quitar filtro de puerta: $puerta',
          onDeleted: () {
            context.read<SettingsProvider>().setFiltro(
              filtro.copyWith(
                puertas: filtro.puertas.where((p) => p != puerta).toList(),
              ),
            );
          },
        ),
      for (final tipo in filtro.tiposDenegados)
        _FiltroChip(
          label: tipo == TipoDenegado.multiple ? 'Múltiple' : 'Cruzado',
          semanticsLabel:
              'Quitar filtro de acceso: ${tipo == TipoDenegado.multiple ? 'Múltiple' : 'Cruzado'}',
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
      for (final canal in filtro.canales)
        _FiltroChip(
          label: canal.displayName,
          semanticsLabel:
              'Quitar filtro de origen: ${canal.displayName}',
          onDeleted: () {
            context.read<SettingsProvider>().setFiltro(
              filtro.copyWith(
                canales:
                    filtro.canales.where((c) => c != canal).toList(),
              ),
            );
          },
        ),
      for (final credencial in filtro.credenciales)
        _FiltroChip(
          label: credencial == ScanType.tarjeta ? 'Tarjeta' : 'Solapín',
          semanticsLabel:
              'Quitar filtro de credencial: '
              '${credencial == ScanType.tarjeta ? 'Tarjeta' : 'Solapín'}',
          onDeleted: () {
            final credenciales = filtro.credenciales
                .where((c) => c != credencial)
                .toList();
            context.read<SettingsProvider>().setFiltro(
              filtro.copyWith(
                credenciales: credenciales,
                // Sin tarjeta no hay tipo que filtrar: se limpia junto con el
                // chip de la credencial.
                tiposTarjeta: credenciales.contains(ScanType.tarjeta)
                    ? filtro.tiposTarjeta
                    : const <String>[],
              ),
            );
          },
        ),
      for (final tipo in filtro.tiposTarjeta)
        _FiltroChip(
          label: tipo,
          semanticsLabel: 'Quitar filtro de tipo de tarjeta: $tipo',
          onDeleted: () {
            context.read<SettingsProvider>().setFiltro(
              filtro.copyWith(
                tiposTarjeta:
                    filtro.tiposTarjeta.where((t) => t != tipo).toList(),
              ),
            );
          },
        ),
    ];
  }

  /// Tarjeta de un acceso con la referencia resuelta por el filtro (o por el
  /// evento del feed). Compartida por la lista de Reporte y el panel del home.
  Widget _buildCard(
    BuildContext context,
    AccesoItem item,
    FiltroData? filtro,
  ) {
    final evento = eventoActual;
    final referencia = item.intento;
    return ScanRecordCard(
      record: item.record,
      // Reporte: la tarjeta es UN acceso, así que el bloque de eventos solo
      // muestra el evento de su referencia (los denegados de ese evento y día).
      // Feed: el evento seleccionado en el AppBar.
      eventosFiltrados: filtro == null
          ? (evento == null ? const [] : [evento])
          : (referencia == null ? const [] : [referencia.evento]),
      referencia: referencia,
    );
  }
}

/// Chip de filtro activo: pill compacta de 32 dp con una X para quitarlo.
class _FiltroChip extends StatelessWidget {
  final String label;
  final String semanticsLabel;
  final VoidCallback onDeleted;

  const _FiltroChip({
    required this.label,
    required this.semanticsLabel,
    required this.onDeleted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 32),
      padding: const EdgeInsets.only(left: 10, right: 2),
      decoration: BoxDecoration(
        color: ScannerTheme.brand50,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ScannerTheme.brand100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: ScannerTheme.brand700,
            ),
          ),
          const SizedBox(width: 2),
          Semantics(
            button: true,
            label: semanticsLabel,
            child: InkResponse(
              onTap: onDeleted,
              radius: 16,
              child: const Padding(
                padding: EdgeInsets.all(7),
                child: Icon(
                  Icons.close,
                  size: 13,
                  color: ScannerTheme.brand700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
