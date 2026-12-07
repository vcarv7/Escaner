import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/scanner_theme.dart';
import '../../core/utils/scan_gate.dart';
import '../../core/utils/texto_utils.dart';
import '../../data/services/auto_delete_service.dart';
import '../../domain/entities/evento.dart';
import '../../domain/entities/scan_record.dart';
import '../providers/scan_provider.dart';
import '../providers/evento_provider.dart';
import '../providers/persona_provider.dart';
import '../providers/tarjeta_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/puerta_provider.dart';
import '../providers/plan_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/update_monitor.dart';
import '../widgets/scanner/scanner_widget.dart';
import '../widgets/scanner/scan_flow.dart';
import '../widgets/scanner/scanner_blockers.dart';
import '../widgets/scanner/scanner_metrics_bar.dart';
import '../widgets/scan_item/scan_feed_card.dart';
import '../widgets/settings/sync_action.dart';
import '../widgets/home_app_bar.dart';
import '../widgets/home_nav_bar.dart';
import '../widgets/session/session_menu_button.dart';
import '../widgets/dialogs/add_manual_dialog.dart';
import '../widgets/dialogs/evento_selector_dialog.dart';
import '../widgets/dialogs/puerta_selector_dialog.dart';
import '../widgets/dialogs/filtro_seccion_dialog.dart';
import '../widgets/plan/plan_dialog.dart';
import '../widgets/common/empty_state.dart';
import '../widgets/common/siga_dots_loader.dart';
import '../widgets/common/siga_fab.dart';
import '../widgets/filtros/filtro_eventos_section.dart';
import '../widgets/filtros/filtro_fecha_section.dart';
import '../widgets/filtros/filtro_puertas_section.dart';
import '../widgets/filtros/filtro_credencial_section.dart';
import '../widgets/filtros/filtro_denegados_section.dart';
import '../widgets/reporte/exportar_solapines.dart';
import '../widgets/reporte/reporte_export_fab.dart';
import 'login_page.dart';
import 'reporte_page.dart';
import 'settings_page.dart';

/// Construye el widget de escaneo. El harness de integración lo sustituye por
/// botones que entregan códigos sin depender de la cámara real.
typedef ScannerBuilder = Widget Function(
  BuildContext context, {
  required void Function(String) onSolapineScanned,
  required bool enabled,
  Widget? blockedContent,
});

class HomePage extends StatefulWidget {
  final ScannerBuilder? scannerBuilder;

  const HomePage({super.key, this.scannerBuilder});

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
  final GlobalKey _syncKey = GlobalKey(debugLabel: 'sync_section');
  final GlobalKey _updateKey = GlobalKey(debugLabel: 'update_section');
  AuthProvider? _auth;
  bool _eraAutenticado = false;
  UpdateMonitor? _updateMonitor;
  int _ultimaSolicitudActualizacion = 0;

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
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_auth == null) {
      _auth = context.read<AuthProvider>();
      _eraAutenticado = _auth!.isAuthenticated;
      _auth!.addListener(_onAuthChanged);
    }
    if (_updateMonitor == null) {
      final monitor = context.read<UpdateMonitor>();
      _updateMonitor = monitor;
      _ultimaSolicitudActualizacion = monitor.solicitudesVer;
      monitor.addListener(_onUpdateMonitorChanged);
    }
  }

  /// El banner global pide abrir Configuración → Actualización. Se ignora
  /// cualquier otra notificación del monitor (resultados de chequeo, etc.).
  void _onUpdateMonitorChanged() {
    final monitor = _updateMonitor;
    if (monitor == null ||
        monitor.solicitudesVer == _ultimaSolicitudActualizacion) {
      return;
    }
    _ultimaSolicitudActualizacion = monitor.solicitudesVer;
    _irAActualizacion();
  }

  /// Cualquier login correcto (chip, Cuenta o restauración) deja al operador
  /// en Configuración → Sincronización y dispara la sincronización automática.
  void _onAuthChanged() {
    final autenticado = _auth!.isAuthenticated;
    if (autenticado && !_eraAutenticado) {
      _eraAutenticado = true;
      _irASincronizar(autoSync: true);
    } else {
      _eraAutenticado = autenticado;
    }
  }

  void _irASincronizar({bool autoSync = false}) {
    if (!mounted) return;
    setState(() => _selectedIndex = 2);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _syncKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 250),
          alignment: 0,
        );
      }
      if (autoSync) {
        final persona = context.read<PersonaProvider>();
        final tarjetas = context.read<TarjetaProvider>();
        if (!persona.isSyncing && !tarjetas.isSyncing) {
          unawaited(sincronizarPersonas(context, persona, tarjetas));
        }
      }
    });
  }

  /// Abre Configuración y baja hasta la tarjeta de actualización. Lo dispara
  /// el botón "Ver" del banner global.
  void _irAActualizacion() {
    if (!mounted) return;
    setState(() => _selectedIndex = 2);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _updateKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 250),
          alignment: 0,
        );
      }
    });
  }

  @override
  void dispose() {
    _auth?.removeListener(_onAuthChanged);
    _updateMonitor?.removeListener(_onUpdateMonitorChanged);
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
  void _onItemScanned(String code) => registrarScan(context, code);

  void _showAddManualDialog() => AddManualDialog.show(
    context,
    (code, motivo) =>
        registrarScan(context, code, manual: true, motivo: motivo),
  );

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
        label: 'Filtrar por credencial, tipo y origen del acceso',
        child: IconButton(
          icon: const Icon(Icons.contact_page),
          iconSize: HomeAppBar.actionIconSize,
          tooltip: 'Filtros de acceso',
          onPressed: () => FiltroSeccionDialog.show(
            context,
            titulo: 'Filtros de acceso',
            child: Consumer<SettingsProvider>(
              builder: (context, s, _) {
                final tipos = _tiposDeTarjetaEn(context);
                final conTipos =
                    s.filtro.credenciales.contains(ScanType.tarjeta) &&
                    tipos.isNotEmpty;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FiltroCredencialSection(
                      filtro: s.filtro,
                      tiposTarjeta: tipos,
                      mostrarAyuda: false,
                      onChanged: (nuevo) => s.setFiltro(nuevo),
                    ),
                    const SizedBox(height: 16),
                    FiltroDenegadosSection(
                      filtro: s.filtro,
                      numeroBase: conTipos ? 3 : 2,
                      onChanged: (nuevo) => s.setFiltro(nuevo),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ];
  }

  /// Tipos de tarjeta distintos entre los registros cargados, con el nombre
  /// original del nomenclador. Se deduplican normalizados (mayúsculas y
  /// tildes) y se ordenan para que el filtro no cambie de orden entre
  /// aperturas.
  List<String> _tiposDeTarjetaEn(BuildContext context) {
    final tipos = <String, String>{};
    for (final record in context.watch<ScanProvider>().records) {
      final tipo = record.tarjetaTipo?.trim();
      if (tipo == null || tipo.isEmpty) continue;
      tipos.putIfAbsent(normalizarTexto(tipo), () => tipo);
    }
    final lista = tipos.values.toList()
      ..sort((a, b) => normalizarTexto(a).compareTo(normalizarTexto(b)));
    return lista;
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
            // evento, plan o puerta, `registrarScan` descartaría el código.
            final bloqueo = bloqueoEscaneo(
              catalogoListo: personaProvider.puedeEscanear,
              eventoListo: eventoProvider.tieneEventoSeleccionado,
              puertaLista: puertaProvider.tienePuertaSeleccionada,
              planMensaje: planMensaje,
            );
            final mensajeBloqueo = bloqueo?.mensaje;

            // Un chip por cada motivo real que impide escanear. No se usa la
            // prioridad de `bloqueoEscaneo`: el operador ve todo lo que falta.
            final blockers = <ScannerBlocker>[
              if (!personaProvider.puedeEscanear)
                ScannerBlocker(
                  icono: Icons.people_outline,
                  etiqueta: 'Sin personas',
                  semantica: 'Iniciar sesión y sincronizar',
                  onTap: () async {
                    final auth = context.read<AuthProvider>();
                    if (auth.isAuthenticated) {
                      _irASincronizar();
                      return;
                    }
                    await Navigator.of(context).push<bool>(
                      MaterialPageRoute(builder: (_) => const LoginPage()),
                    );
                    if (!context.mounted) return;
                    if (context.read<AuthProvider>().isAuthenticated) {
                      _irASincronizar();
                    }
                  },
                ),
              if (!eventoProvider.tieneEventoSeleccionado)
                ScannerBlocker(
                  icono: Icons.restaurant,
                  etiqueta: 'Sin evento',
                  semantica: 'Seleccionar evento',
                  onTap: () => EventoSelectorDialog.show(context),
                ),
              if (eventoActual != null && planMensaje != null)
                ScannerBlocker(
                  iconoAsset: 'plan',
                  etiqueta: planProvider.limiteDe(eventoActual, hoy) == null
                      ? 'Sin plan'
                      : 'Plan agotado',
                  semantica: 'Ajustar plan',
                  onTap: () => PlanDialog.show(
                    context,
                    evento: eventoActual,
                    consumidas: provider.pasesValidosLocales(eventoActual, hoy),
                  ),
                ),
              if (!puertaProvider.tienePuertaSeleccionada)
                ScannerBlocker(
                  icono: Icons.door_front_door,
                  etiqueta: 'Sin puerta',
                  semantica: 'Seleccionar puerta',
                  onTap: () async {
                    final puerta = await PuertaSelectorDialog.show(
                      context,
                      initialPuerta: puertaProvider.puertaSeleccionada,
                    );
                    if (puerta != null) {
                      puertaProvider.seleccionarPuerta(puerta);
                    }
                  },
                ),
            ];

            final enEscanner = _selectedIndex == 0;

            return Scaffold(
              backgroundColor: enEscanner ? ScannerTheme.background : null,
              // Una sola barra para las tres pestañas: la marca y el alto son
              // idénticos; cada página aporta sus acciones o sus chips.
              appBar: HomeAppBar(
                showContext: enEscanner,
                extraActions: switch (_selectedIndex) {
                  1 => _accionesReporte(context),
                  2 => const <Widget>[SessionMenuButton()],
                  _ => const <Widget>[],
                },
              ),
              body: IndexedStack(
                index: _selectedIndex,
                children: [
                  _scannerTab(
                    provider,
                    eventoProvider,
                    isLargeScreen,
                    mensajeBloqueo,
                    blockers,
                    puertaActual: puertaProvider.puertaSeleccionada,
                    activo: _selectedIndex == 0,
                  ),
                  const ReportePage(),
                  SettingsPage(
                    syncKey: _syncKey,
                    updateKey: _updateKey,
                    updateMonitor: _updateMonitor,
                  ),
                ],
              ),
              // Reporte solo conserva Exportar, en un FAB compacto.
              floatingActionButton: switch (_selectedIndex) {
                0 => _manualFab(mensajeBloqueo),
                1 => ReporteExportFab(
                  onPressed: () => elegirYExportar(context),
                ),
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
  /// Reporte o Configuración, y la reanudamos al volver.
  Widget _scannerTab(
    ScanProvider provider,
    EventoProvider eventoProvider,
    bool isLargeScreen,
    String? mensajeBloqueo,
    List<ScannerBlocker> blockers, {
    required String? puertaActual,
    required bool activo,
  }) {
    final evento = eventoProvider.eventoActual;
    final hoy = DateTime.now();

    // Feed del día: escaneos de HOY del evento seleccionado, últimos primero.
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
          child: widget.scannerBuilder?.call(
                context,
                onSolapineScanned: _onItemScanned,
                enabled: activo && mensajeBloqueo == null,
                blockedContent: ScannerBlockers(blockers: blockers),
              ) ??
              ScannerWidget(
                onSolapineScanned: _onItemScanned,
                enabled: activo && mensajeBloqueo == null,
                blockedContent: ScannerBlockers(blockers: blockers),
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

    return SigaFab(
      key: const ValueKey('fab_manual'),
      heroTag: 'fab_manual',
      semanticsLabel: mensajeBloqueo ?? 'Agregar Solapín manualmente',
      onPressed: habilitado ? _showAddManualDialog : null,
      icon: const Icon(Icons.person_add_alt_1_rounded, size: 28),
    );
  }
}
