import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/utils/scan_gate.dart';
import '../../data/services/auto_delete_service.dart';
import '../providers/scan_provider.dart';
import '../providers/scan_feedback_provider.dart';
import '../providers/evento_provider.dart';
import '../providers/persona_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/puerta_provider.dart';
import '../providers/plan_provider.dart';
import '../widgets/scanner/scanner_widget.dart';
import '../widgets/scanner/scanner_overlay.dart';
import '../widgets/scanner/scan_result_panel.dart';
import '../widgets/scanner/scan_flow.dart';
import '../widgets/home_app_bar.dart';
import '../widgets/home_nav_bar.dart';
import '../widgets/dialogs/add_manual_dialog.dart';
import '../widgets/dialogs/evento_selector_dialog.dart';
import '../widgets/dialogs/puerta_selector_dialog.dart';
import '../widgets/dialogs/filtro_seccion_dialog.dart';
import '../widgets/plan/plan_dialog.dart';
import '../widgets/common/akar_icon.dart';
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
  /// Parada máxima del panel del escáner (expandido). El reposo se calcula en
  /// píxeles para que siempre entre una tarjeta.
  static const double _scannerSheetMax = 0.85;

  /// Alto de reposo del panel: handle + header del plan + una tarjeta. En
  /// pantallas muy bajas se limita al 55% para no comerse la cámara.
  static double _panelReposo(double altoDisponible) =>
      math.min(310, altoDisponible * 0.55);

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
          iconSize: 26,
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
          iconSize: 26,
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
          iconSize: 26,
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
          iconSize: 26,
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

            return Scaffold(
              extendBodyBehindAppBar: _selectedIndex == 0,
              appBar: HomeAppBar(
                showActions: _selectedIndex == 0,
                transparent: _selectedIndex == 0,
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

  /// Tab de escaneo: cámara de fondo y el feed en un panel deslizante.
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
    final pantalla = LayoutBuilder(
      builder: (context, constraints) {
        // El panel arranca cubriendo este alto: handle + header + una tarjeta.
        // El visor se centra solo en la parte que queda de cámara.
        final panelAlto = _panelReposo(constraints.maxHeight);
        final panelFraccion = panelAlto / constraints.maxHeight;

        return Stack(
          key: const ValueKey(0),
          children: [
            Positioned.fill(
              child: ScannerWidget(
                onSolapineScanned: _onItemScanned,
                enabled: activo && mensajeBloqueo == null,
                disabledMessage: mensajeBloqueo,
                fullBleed: true,
                onManualEntry: _showAddManualDialog,
                blockedActionLabel: accionBloqueo?.label,
                onBlockedAction: accionBloqueo?.onTap,
                blockedIconOnly: bloqueoIconoOnly,
                railBottom: panelAlto,
              ),
            ),
            Positioned.fill(
              bottom: panelAlto,
              child: ScannerOverlay(visible: activo && mensajeBloqueo == null),
            ),
            DraggableScrollableSheet(
              initialChildSize: panelFraccion,
              // No baja del reposo: al arrastrar hacia abajo no queda un hueco
              // entre el visor y el panel. Solo se expande (media o completa).
              minChildSize: panelFraccion,
              maxChildSize: _scannerSheetMax,
              snap: true,
              snapSizes: [panelFraccion, _scannerSheetMax],
              builder: (context, scrollController) => _scannerSheet(
                context,
                provider,
                eventoProvider,
                puertaActual,
                scrollController,
              ),
            ),
          ],
        );
      },
    );

    // En tablet/escritorio la cámara a pantalla completa se estira sin
    // sentido: se centra con el mismo ancho que usa Reporte.
    if (!isLargeScreen) return pantalla;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: pantalla,
      ),
    );
  }

  /// Panel del feed: handle + lista. El alto lo maneja el
  /// `DraggableScrollableSheet`; la lista lleva el mismo controller para que
  /// arrastrarla mueva el panel.
  Widget _scannerSheet(
    BuildContext context,
    ScanProvider provider,
    EventoProvider eventoProvider,
    String? puertaActual,
    ScrollController scrollController,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final evento = eventoProvider.eventoActual;
    final ultimo = context.watch<ScanFeedbackProvider>().ultimo;
    final consumidas = evento == null
        ? 0
        : provider.pasesValidosLocales(evento, DateTime.now());
    // La foto se resuelve por id; en registros viejos o importados el id puede
    // faltar y el código sigue estando, así que se busca en el catálogo.
    final persona = ultimo?.record == null
        ? null
        : context.read<PersonaProvider>().findPersona(ultimo!.record!.code);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: colorScheme.onSurface.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              controller: scrollController,
              child: ScanResultPanel(
                evento: evento,
                puerta: puertaActual,
                consumidas: consumidas,
                ultimo: ultimo,
                personaId: persona?.idPersona,
              ),
            ),
          ),
        ],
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
