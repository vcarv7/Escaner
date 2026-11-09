import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/scanner_theme.dart';
import '../../core/utils/scan_gate.dart';
import '../../data/services/auto_delete_service.dart';
import '../../domain/entities/evento.dart';
import '../../domain/entities/scan_record.dart';
import '../providers/scan_provider.dart';
import '../providers/scan_feedback_provider.dart';
import '../providers/evento_provider.dart';
import '../providers/persona_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/puerta_provider.dart';
import '../providers/plan_provider.dart';
import '../widgets/scanner/scanner_widget.dart';
import '../widgets/scanner/scan_flow.dart';
import '../widgets/scanner/scanner_metrics_bar.dart';
import '../widgets/scan_item/scan_feed_card.dart';
import '../widgets/home_app_bar.dart';
import '../widgets/home_nav_bar.dart';
import '../widgets/dialogs/add_manual_dialog.dart';
import '../widgets/dialogs/evento_selector_dialog.dart';
import '../widgets/dialogs/puerta_selector_dialog.dart';
import '../widgets/dialogs/filtro_seccion_dialog.dart';
import '../widgets/plan/plan_dialog.dart';
import '../widgets/common/akar_icon.dart';
import '../widgets/common/empty_state.dart';
import '../widgets/common/siga_dots_loader.dart';
import '../widgets/filtros/filtro_eventos_section.dart';
import '../widgets/filtros/filtro_fecha_section.dart';
import '../widgets/filtros/filtro_puertas_section.dart';
import '../widgets/filtros/filtro_denegados_section.dart';
import '../widgets/reporte/exportar_solapines.dart';
import '../widgets/reporte/importar_solapines.dart';
import 'reporte_page.dart';
import 'settings_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  /// Mínimo que se muestra el loader de arranque: con el caché local la carga
  /// dura menos de un frame y el spinner parpadearía sin llegar a verse.
  static const Duration _minLoader = Duration(milliseconds: 600);

  int _selectedIndex = 0;
  bool _minLoaderCumplido = false;
  Timer? _minLoaderTimer;
  StreamSubscription<AutoDeleteNotification>? _cleanupSubscription;

  @override
  void initState() {
    super.initState();
    _minLoaderTimer = Timer(_minLoader, () {
      if (mounted) setState(() => _minLoaderCumplido = true);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      // Al abrir la pantalla se restaura la selección del operador: el evento
      // se mantiene si sigue vigente para la franja/día, y la puerta se
      // conserva si existe en el catálogo. Recién después arranca el escaneo.
      await context.read<EventoProvider>().init();
      if (!mounted) return;
      await context.read<PuertaProvider>().init();
      if (!mounted) return;
      await context.read<ScanProvider>().init();
      if (!mounted) return;

      _escucharLimpieza();
    });
  }

  @override
  void dispose() {
    _minLoaderTimer?.cancel();
    _cleanupSubscription?.cancel();
    super.dispose();
  }

  void _escucharLimpieza() {
    _cleanupSubscription = context
        .read<ScanProvider>()
        .autoDeleteNotifications
        .listen((notif) {
          if (!mounted) return;
          final partes = <String>[];
          final eliminados = notif.itemsEliminados;
          if (eliminados > 0) {
            partes.add(
              eliminados == 1
                  ? '1 solapín eliminado'
                  : '$eliminados solapines eliminados',
            );
          }
          final podados = notif.eventosPodados;
          if (podados > 0) {
            partes.add(
              podados == 1 ? '1 escaneo viejo' : '$podados escaneos viejos',
            );
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Semantics(
                label: 'Limpieza automática: ${partes.join(', ')}',
                child: Text('🧹 ${partes.join(', ')}'),
              ),
              behavior: SnackBarBehavior.floating,
              showCloseIcon: true,
              duration: const Duration(seconds: 8),
            ),
          );
        });
  }

  /// El escaneo (cámara o manual) vive en `scan_flow.dart`; acá solo se
  /// conecta con los widgets de la página.
  void _onItemScanned(String code) => registrarScan(
    context,
    code,
    feedback: context.read<ScanFeedbackProvider>(),
  );

  void _showAddManualDialog() => AddManualDialog.show(
    context,
    (code) => registrarScan(
      context,
      code,
      manual: true,
      feedback: context.read<ScanFeedbackProvider>(),
    ),
  );

  /// Acción que resuelve el bloqueo, según lo que falte. Sin evento o puerta
  /// abre el mismo selector del AppBar; sin plan, el diálogo del plan.
  ({String label, VoidCallback onTap})? _accionBloqueo(
    BloqueoEscaneo bloqueo,
    EventoProvider eventoProvider,
    PuertaProvider puertaProvider,
    PlanProvider planProvider,
    ScanProvider scanProvider,
  ) {
    switch (bloqueo.motivo) {
      case MotivoBloqueo.catalogo:
        return (
          label: 'Ir a Ajustes',
          onTap: () => setState(() => _selectedIndex = 2),
        );
      case MotivoBloqueo.evento:
        return (
          label: 'Seleccionar evento',
          onTap: () => EventoSelectorDialog.show(context),
        );
      case MotivoBloqueo.puerta:
        return (
          label: 'Seleccionar puerta',
          onTap: () async {
            final puerta = await PuertaSelectorDialog.show(
              context,
              initialPuerta: puertaProvider.puertaSeleccionada,
            );
            if (puerta != null) {
              puertaProvider.seleccionarPuerta(puerta);
            }
          },
        );
      case MotivoBloqueo.plan:
        final evento = eventoProvider.eventoActual;
        if (evento == null) return null;
        final hoy = DateTime.now();
        final sinPlan = planProvider.limiteDe(evento, hoy) == null;
        return (
          label: sinPlan ? 'Crear plan' : 'Ajustar plan',
          onTap: () => PlanDialog.show(
            context,
            evento: evento,
            consumidas: scanProvider.pasesValidosLocales(evento, hoy),
          ),
        );
    }
  }

  /// Iconos del AppBar de Reporte: fecha, evento y puerta abren sus diálogos
  /// de filtro (aplican en vivo). Quitar filtros se hace desde los chips de
  /// la lista.
  List<Widget> _accionesReporte(BuildContext context) {
    return [
      Semantics(
        label: 'Filtrar por fecha',
        child: IconButton(
          icon: const Icon(Icons.calendar_today),
          iconSize: HomeAppBar.actionIconSize,
          tooltip: 'Filtrar por fecha',
          onPressed: () => FiltroSeccionDialog.show(
            context,
            titulo: 'Fecha',
            child: Consumer<SettingsProvider>(
              builder: (context, s, _) => FiltroFechaSection(
                filtro: s.filtro,
                onChanged: (nuevo) => s.setFiltro(nuevo),
              ),
            ),
          ),
        ),
      ),
      Semantics(
        label: 'Filtrar por evento',
        child: IconButton(
          icon: const Icon(Icons.restaurant),
          iconSize: HomeAppBar.actionIconSize,
          tooltip: 'Filtrar por evento',
          onPressed: () => FiltroSeccionDialog.show(
            context,
            titulo: 'Eventos',
            child: Consumer<SettingsProvider>(
              builder: (context, s, _) => FiltroEventosSection(
                filtro: s.filtro,
                onChanged: (nuevo) => s.setFiltro(nuevo),
              ),
            ),
          ),
        ),
      ),
      Semantics(
        label: 'Filtrar por puerta',
        child: IconButton(
          icon: const Icon(Icons.door_front_door),
          iconSize: HomeAppBar.actionIconSize,
          tooltip: 'Filtrar por puerta',
          onPressed: () => FiltroSeccionDialog.show(
            context,
            titulo: 'Puertas',
            child: Consumer<SettingsProvider>(
              builder: (context, s, _) => FiltroPuertasSection(
                filtro: s.filtro,
                onChanged: (nuevo) => s.setFiltro(nuevo),
              ),
            ),
          ),
        ),
      ),
      Semantics(
        label: 'Filtrar por acceso denegado',
        child: IconButton(
          icon: const Icon(Icons.contact_page),
          iconSize: HomeAppBar.actionIconSize,
          tooltip: 'Acceso denegado',
          onPressed: () => FiltroSeccionDialog.show(
            context,
            titulo: 'Acceso denegado',
            child: Consumer<SettingsProvider>(
              builder: (context, s, _) => FiltroDenegadosSection(
                filtro: s.filtro,
                onChanged: (nuevo) => s.setFiltro(nuevo),
              ),
            ),
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isLargeScreen = constraints.maxWidth > 600;

        return Consumer<ScanProvider>(
          builder: (context, provider, _) {
            final personaProvider = context.watch<PersonaProvider>();

            // El catálogo se lee del disco al arrancar: hasta que termina no
            // se sabe si hay personas, así que no se muestra el aviso de "sin
            // personas" (parpadeaba y desaparecía). Mismo loader del inicio.
            if (provider.isLoading ||
                personaProvider.isLoading ||
                !_minLoaderCumplido) {
              return Scaffold(
                body: Center(
                  child: SigaDotsLoader(
                    size: 90,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              );
            }

            final eventoProvider = context.watch<EventoProvider>();
            final puertaProvider = context.watch<PuertaProvider>();
            final planProvider = context.watch<PlanProvider>();

            // El plan de comidas también bloquea: sin plan, o con el plan
            // agotado, el evento no admite escaneos hasta ajustarlo.
            final hoy = DateTime.now();
            final eventoActual = eventoProvider.eventoActual;
            final planMensaje = mensajeBloqueoPlan(
              eventoActual,
              eventoActual == null
                  ? null
                  : planProvider.restantes(
                      eventoActual,
                      hoy,
                      provider.pasesValidosLocales(eventoActual, hoy),
                    ),
            );

            // Cámara e ingreso manual comparten el bloqueo: sin catálogo,
            // evento, plan o puerta, `_registrarScan` descartaría el código.
            final bloqueo = bloqueoEscaneo(
              catalogoListo: personaProvider.puedeEscanear,
              eventoListo: eventoProvider.tieneEventoSeleccionado,
              puertaLista: puertaProvider.tienePuertaSeleccionada,
              planMensaje: planMensaje,
            );
            final mensajeBloqueo = bloqueo?.mensaje;
            final accionBloqueo = bloqueo == null
                ? null
                : _accionBloqueo(
                    bloqueo,
                    eventoProvider,
                    puertaProvider,
                    planProvider,
                    provider,
                  );

            final enEscanner = _selectedIndex == 0;

            return Scaffold(
              backgroundColor: enEscanner ? ScannerTheme.background : null,
              // Una sola barra para las tres pestañas: la marca y el alto son
              // idénticos; cada página aporta sus acciones o sus chips.
              appBar: HomeAppBar(
                showContext: enEscanner,
                extraActions: _selectedIndex == 1
                    ? _accionesReporte(context)
                    : const [],
              ),
              body: IndexedStack(
                index: _selectedIndex,
                children: [
                  _scannerTab(
                    provider,
                    eventoProvider,
                    isLargeScreen,
                    mensajeBloqueo,
                    accionBloqueo,
                    bloqueo?.motivo == MotivoBloqueo.plan,
                    puertaActual: puertaProvider.puertaSeleccionada,
                    activo: _selectedIndex == 0,
                  ),
                  const ReportePage(),
                  const SettingsPage(),
                ],
              ),
              floatingActionButton: switch (_selectedIndex) {
                0 => _manualFab(mensajeBloqueo),
                1 => _reporteFabs(context),
                _ => null,
              },
              bottomNavigationBar: HomeNavBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (index) =>
                    setState(() => _selectedIndex = index),
              ),
            );
          },
        );
      },
    );
  }

  /// Tab de escaneo del rediseño: banda de cámara, métricas del turno y el
  /// feed de escaneos de HOY.
  ///
  /// [activo] indica si el tab está visible. El IndexedStack mantiene el
  /// ScannerWidget montado: apagamos la cámara cuando el operador está en
  /// Reporte o Ajustes, y la reanudamos al volver.
  Widget _scannerTab(
    ScanProvider provider,
    EventoProvider eventoProvider,
    bool isLargeScreen,
    String? mensajeBloqueo,
    ({String label, VoidCallback onTap})? accionBloqueo,
    bool bloqueoIconoOnly, {
    required String? puertaActual,
    required bool activo,
  }) {
    final evento = eventoProvider.eventoActual;
    final hoy = DateTime.now();

    // Feed del día: los mismos registros que antes veía el panel deslizante.
    final feed =
        provider.records
            .where(
              (r) =>
                  r.tieneActividadEnDia(hoy) &&
                  (evento == null || r.tieneEventoEnDia(evento, hoy)),
            )
            .toList()
          ..sort((a, b) => b.ultimoEscaneo.compareTo(a.ultimoEscaneo));

    final consumidas = evento == null
        ? 0
        : provider.pasesValidosLocales(evento, hoy);
    final limite = evento == null
        ? null
        : context.watch<PlanProvider>().limiteDe(evento, hoy);

    final contenido = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: ScannerWidget(
            band: true,
            onSolapineScanned: _onItemScanned,
            enabled: activo && mensajeBloqueo == null,
            disabledMessage: mensajeBloqueo,
            blockedActionLabel: accionBloqueo?.label,
            onBlockedAction: accionBloqueo?.onTap,
            blockedIconOnly: bloqueoIconoOnly,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ScannerMetricsBar(
            personas: feed.length,
            consumidas: consumidas,
            limite: limite,
            onEditarPlan: evento == null
                ? null
                : () => PlanDialog.show(
                    context,
                    evento: evento,
                    consumidas: consumidas,
                  ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(child: _feedEscaneos(feed, evento, puertaActual)),
      ],
    );

    // En tablet/escritorio la lista se estira sin sentido: mismo ancho que
    // Reporte.
    if (!isLargeScreen) return contenido;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: contenido,
      ),
    );
  }

  /// Tarjeta única del Cajero: el último escaneo ocupa todo el alto que queda
  /// bajo la barra de métricas, hasta el nav. El FAB flota encima de la
  /// esquina inferior derecha, sobre el espacio libre de la tarjeta.
  Widget _feedEscaneos(List<ScanRecord> feed, Evento? evento, String? puerta) {
    if (feed.isEmpty) {
      return const EmptyState(
        title: 'Sin escaneos de hoy',
        subtitle: 'Los escaneos aparecerán acá',
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: ScanFeedCard(record: feed.first, evento: evento, puerta: puerta),
    );
  }

  /// FAB del Cajero: ingreso manual de un solapín. Bloqueado se apaga porque
  /// la banda ya ofrece la acción que resuelve el bloqueo.
  Widget _manualFab(String? mensajeBloqueo) {
    final habilitado = mensajeBloqueo == null;

    return Semantics(
      label: mensajeBloqueo ?? 'Agregar Solapín manualmente',
      button: true,
      enabled: habilitado,
      child: FloatingActionButton(
        key: const ValueKey('fab_manual'),
        heroTag: 'fab_manual',
        onPressed: habilitado ? _showAddManualDialog : null,
        backgroundColor: habilitado
            ? ScannerTheme.brand700
            : ScannerTheme.brand700.withValues(alpha: 0.38),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ScannerTheme.radiusCard),
        ),
        child: const Icon(Icons.person_add_alt_1_rounded, size: 28),
      ),
    );
  }

  Widget _reporteFabs(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Semantics(
          label: 'Importar lista de accesos desde Excel',
          child: FloatingActionButton.extended(
            key: const ValueKey('fab_importar'),
            heroTag: 'fab_importar',
            onPressed: () => importarSolapines(context),
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            icon: const AkarIcon(nombre: 'download', tamano: 24),
            label: const Text('Importar'),
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          label: 'Exportar escaneos a Excel',
          child: FloatingActionButton.extended(
            key: const ValueKey('fab_exportar'),
            heroTag: 'fab_exportar',
            onPressed: () => exportarSolapines(context),
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            icon: const AkarIcon(nombre: 'share-box', tamano: 24),
            label: const Text('Exportar'),
          ),
        ),
      ],
    );
  }
}
