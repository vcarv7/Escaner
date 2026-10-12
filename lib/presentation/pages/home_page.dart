import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/scan_gate.dart';
import '../../core/utils/validation_utils.dart';
import '../../data/services/auto_delete_service.dart';
import '../providers/scan_provider.dart';
import '../providers/evento_provider.dart';
import '../providers/persona_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/puerta_provider.dart';
import '../widgets/scanner/scanner_widget.dart';
import '../widgets/solapines_list.dart';
import '../widgets/home_app_bar.dart';
import '../widgets/home_nav_bar.dart';
import '../widgets/dialogs/add_manual_dialog.dart';
import '../widgets/dialogs/filtro_seccion_dialog.dart';
import '../widgets/dialogs/puerta_selector_dialog.dart';
import '../widgets/overlay/overlay_message.dart';
import '../widgets/common/math_curve_loader.dart';
import '../widgets/filtros/filtro_eventos_section.dart';
import '../widgets/filtros/filtro_fecha_section.dart';
import '../widgets/filtros/filtro_puertas_section.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // El evento disponible por horario se resuelve al abrir la pantalla:
      // con el escaneo bloqueado hasta tener evento y puerta, este es el
      // único punto donde puede auto-seleccionarse en horario de comida.
      context.read<EventoProvider>().autoSeleccionarEvento();
      context.read<ScanProvider>().init();
      _escucharLimpieza();
    });
  }

  @override
  void dispose() {
    _cleanupSubscription?.cancel();
    super.dispose();
  }

  void _escucharLimpieza() {
    _cleanupSubscription = context.read<ScanProvider>().autoDeleteNotifications.listen((notif) {
      if (!mounted) return;
      final partes = <String>[];
      final eliminados = notif.itemsEliminados;
      if (eliminados > 0) {
        partes.add(eliminados == 1
            ? '1 solapín eliminado'
            : '$eliminados solapines eliminados');
      }
      final podados = notif.eventosPodados;
      if (podados > 0) {
        partes.add(
            podados == 1 ? '1 escaneo viejo' : '$podados escaneos viejos');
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

  /// El escaneo necesita el catálogo local. Con la lista vacía, `processScan`
  /// descartaría todo como inactivo, así que se corta antes de intentarlo.
  bool _catalogoDisponible() => context.read<PersonaProvider>().puedeEscanear;

  void _onItemScanned(String code) => _registrarScan(code);

  /// Compartido por el escáner y la entrada manual: catálogo → evento → puerta →
  /// validación → registro → feedback. Antes esto estaba duplicado en dos
  /// métodos casi idénticos que solo divergían en el origen del código.
  Future<void> _registrarScan(String code) async {
    // Un barcode puede traer espacios o saltos de línea: normalizar UNA vez
    // acá para que validación, registro y feedback usen el mismo valor.
    final codigo = code.trim().toUpperCase();
    if (!_catalogoDisponible()) return;

    final eventoProvider = context.read<EventoProvider>();

    if (!eventoProvider.tieneEventoSeleccionado) {
      eventoProvider.autoSeleccionarEvento();
    }

    if (!eventoProvider.tieneEventoSeleccionado) {
      if (!mounted) return;
      OverlayMessage.error(context, AppConstants.sinEventoMensaje);
      return;
    }

    final puertaProvider = context.read<PuertaProvider>();
    String? puerta;

    if (puertaProvider.tienePuertaSeleccionada) {
      puerta = puertaProvider.puertaSeleccionada;
    } else {
      puerta = await PuertaSelectorDialog.show(context);
      if (puerta == null) return;
      if (!mounted) return;
      puertaProvider.seleccionarPuerta(puerta);
    }

    final personaProvider = context.read<PersonaProvider>();
    final provider = context.read<ScanProvider>();

    if (!ValidationUtils.isValidCode(codigo)) {
      if (!mounted) return;
      OverlayMessage.error(context, AppConstants.solapinInvalidoMensaje);
      return;
    }

    final outcome = provider.processScan(
      codigo,
      eventoProvider.eventoActual!,
      puerta,
      personaProvider,
    );

    _showScanFeedback(codigo, outcome, provider);
  }

  void _showScanFeedback(String code, ScanOutcome outcome, ScanProvider provider) {
    if (!mounted) return;

    if (outcome == ScanOutcome.inactivo) {
      // Solapín fuera del catálogo: no se registró nada; aviso fuerte.
      context.read<SettingsProvider>().playErrorFeedback();
      OverlayMessage.warning(context, 'Usuario Inactivo');
      return;
    }
    if (outcome == ScanOutcome.invalido) return;

    // Registrado o duplicado: el registro del código existe, se resuelve por
    // código. Usar `records.last` mostraba el nombre de OTRA persona cuando el
    // solapín ya existía (los registros no se reordenan).
    final item = provider.records.firstWhere(
      (r) => r.code.toUpperCase() == code.toUpperCase(),
    );

    if (outcome == ScanOutcome.registrado) {
      context.read<SettingsProvider>().triggerScanFeedback();
      final categoria = item.categoriaResidente == 1 ? 'Interno' : 'Externo';
      final nombre = (item.personaNombre ?? '').trim();
      // Con nombre vacío en el catálogo, mostrar el código.
      final etiqueta = nombre.isEmpty ? item.code : nombre;
      OverlayMessage.success(context, '$etiqueta - $categoria');
    } else {
      // Solo los intentos DENEGADOS: el primer pase válido no suma, así el
      // primer denegado anuncia "1ª vez" y no "2ª".
      final veces = item.denegadosEnDiaDe(item.eventos.last);
      context.read<SettingsProvider>().playErrorFeedback();
      OverlayMessage.error(context, 'Acceso Denegado ($vecesª vez)');
    }
  }

  void _showAddManualDialog() => AddManualDialog.show(context, _registrarScan);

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

            // Cámara e ingreso manual comparten el bloqueo: sin catálogo,
            // evento o puerta, `_registrarScan` descartaría el código.
            final mensajeBloqueo = mensajeBloqueoEscaneo(
              catalogoListo: personaProvider.puedeEscanear,
              eventoListo: eventoProvider.tieneEventoSeleccionado,
              puertaLista: puertaProvider.tienePuertaSeleccionada,
            );

            return Scaffold(
              appBar: HomeAppBar(
                showActions: _selectedIndex == 0,
                showContext: _selectedIndex == 0,
                extraActions:
                    _selectedIndex == 1 ? _accionesReporte(context) : const [],
              ),
              body: Stack(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.05, 0),
                            end: Offset.zero,
                          ).animate(CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeOut,
                          )),
                          child: child,
                        ),
                      );
                    },
                    child: switch (_selectedIndex) {
                      0 => Column(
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
                          ),
                      1 => const ReportePage(key: ValueKey(1)),
                      _ => const SettingsPage(key: ValueKey(2)),
                    },
                  ),
                ],
              ),
              floatingActionButton: switch (_selectedIndex) {
                0 => Semantics(
                    // Sin catálogo, evento o puerta el ingreso manual no
                    // puede registrarse: el diálogo se cierra antes de
                    // validar, así que el botón deshabilitado con el motivo
                    // es la única forma de que el operador entienda.
                    label: mensajeBloqueo ?? 'Agregar Solapín manualmente',
                    child: FloatingActionButton(
                      key: const ValueKey('fab_add'),
                      heroTag: 'fab_add',
                      onPressed: mensajeBloqueo == null
                          ? _showAddManualDialog
                          : null,
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      child: const Icon(Icons.add),
                    ),
                  ),
                1 => Column(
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
                          icon: const Icon(Icons.file_upload_outlined),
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
                          icon: const Icon(Icons.file_download_outlined),
                          label: const Text('Exportar'),
                        ),
                      ),
                    ],
                  ),
                _ => null,
              },
              bottomNavigationBar: HomeNavBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (index) => setState(() => _selectedIndex = index),
              ),
            );
          },
        );
      },
    );
  }
}