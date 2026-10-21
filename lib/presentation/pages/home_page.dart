import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/utils/scan_gate.dart';
import '../../data/services/auto_delete_service.dart';
import '../providers/scan_provider.dart';
import '../providers/evento_provider.dart';
import '../providers/persona_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/puerta_provider.dart';
import '../providers/plan_provider.dart';
import '../widgets/scanner/scanner_widget.dart';
import '../widgets/scanner/scan_flow.dart';
import '../widgets/solapines_list.dart';
import '../widgets/home_app_bar.dart';
import '../widgets/home_nav_bar.dart';
import '../widgets/dialogs/add_manual_dialog.dart';
import '../widgets/dialogs/filtro_seccion_dialog.dart';
import '../widgets/common/akar_icon.dart';
import '../widgets/common/math_curve_loader.dart';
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
  int _selectedIndex = 0;
  StreamSubscription<AutoDeleteNotification>? _cleanupSubscription;

  @override
  void initState() {
    super.initState();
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
              duration: const Duration(seconds: 4),
            ),
          );
        });
  }

  /// El escaneo (cámara o manual) vive en `scan_flow.dart`; acá solo se
  /// conecta con los widgets de la página.
  void _onItemScanned(String code) => registrarScan(context, code);

  void _showAddManualDialog() => AddManualDialog.show(
    context,
    (code) => registrarScan(context, code, manual: true),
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
        final screenWidth = constraints.maxWidth;
        final isLargeScreen = screenWidth > 600;

        return Consumer<ScanProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading) {
              return Scaffold(
                body: Center(
                  child: MathCurveLoader.epicycloid(
                    size: 100,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              );
            }

            final personaProvider = context.watch<PersonaProvider>();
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
            final mensajeBloqueo = mensajeBloqueoEscaneo(
              catalogoListo: personaProvider.puedeEscanear,
              eventoListo: eventoProvider.tieneEventoSeleccionado,
              puertaLista: puertaProvider.tienePuertaSeleccionada,
              planMensaje: planMensaje,
            );

            return Scaffold(
              appBar: HomeAppBar(
                showActions: _selectedIndex == 0,
                showContext: _selectedIndex == 0,
                showSessionButton: _selectedIndex == 0,
                extraActions: _selectedIndex == 1
                    ? _accionesReporte(context)
                    : const [],
              ),
              body: Stack(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: _fadeSlide,
                    child: switch (_selectedIndex) {
                      0 => _scannerTab(
                        provider,
                        eventoProvider,
                        isLargeScreen,
                        screenWidth,
                        mensajeBloqueo,
                      ),
                      1 => const ReportePage(key: ValueKey(1)),
                      _ => const SettingsPage(key: ValueKey(2)),
                    },
                  ),
                ],
              ),
              floatingActionButton: switch (_selectedIndex) {
                0 => _scannerFab(context, mensajeBloqueo),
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

  /// Transición del cambio de tab: fundido + deslizamiento leve.
  Widget _fadeSlide(Widget child, Animation<double> animation) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.05, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
        child: child,
      ),
    );
  }

  /// Tab de escaneo: cámara arriba y la lista de solapines debajo.
  Widget _scannerTab(
    ScanProvider provider,
    EventoProvider eventoProvider,
    bool isLargeScreen,
    double screenWidth,
    String? mensajeBloqueo,
  ) {
    return Column(
      key: const ValueKey(0),
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isLargeScreen ? 32 : screenWidth * 0.03,
            vertical: 8,
          ),
          child: ScannerWidget(
            onSolapineScanned: _onItemScanned,
            enabled: mensajeBloqueo == null,
            disabledMessage: mensajeBloqueo,
          ),
        ),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isLargeScreen ? 800 : double.infinity,
              ),
              child: SolapinesList(
                provider: provider,
                eventoActual: eventoProvider.eventoActual,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _scannerFab(BuildContext context, String? mensajeBloqueo) {
    return Semantics(
      // Sin catálogo, evento o puerta el ingreso manual no
      // puede registrarse: el diálogo se cierra antes de
      // validar, así que el botón deshabilitado con el motivo
      // es la única forma de que el operador entienda.
      label: mensajeBloqueo ?? 'Agregar Solapín manualmente',
      child: FloatingActionButton(
        key: const ValueKey('fab_add'),
        heroTag: 'fab_add',
        onPressed: mensajeBloqueo == null ? _showAddManualDialog : null,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        child: const Icon(Icons.add),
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
