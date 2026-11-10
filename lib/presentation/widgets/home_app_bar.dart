import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_typography.dart';
import '../../core/theme/scanner_theme.dart';
import '../providers/evento_provider.dart';
import '../providers/puerta_provider.dart';
import 'dialogs/evento_selector_dialog.dart';
import 'dialogs/puerta_selector_dialog.dart';

/// Barra superior única de la app: la misma marca, alto y espaciado en las tres
/// pestañas (Cajero, Reporte y Configuración).
///
/// La marca (logo + SIGA) es fija. En el Cajero, la derecha muestra los chips
/// de evento y puerta; Reporte aporta sus filtros por [extraActions] y
/// Configuración aporta el avatar de cuenta. Así la barra se siente igual al
/// cambiar de pestaña aunque cada página tenga sus propias acciones.
class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Muestra los chips de evento y puerta (solo en el Cajero).
  final bool showContext;

  /// Acciones propias de la página actual (p. ej. los filtros de Reporte).
  final List<Widget> extraActions;

  const HomeAppBar({
    super.key,
    this.showContext = false,
    this.extraActions = const [],
  });

  static const double _height = 64;

  /// Tamaño único de los íconos de acción del AppBar (chips del Cajero y
  /// filtros de Reporte) para que las pestañas se vean iguales.
  static const double actionIconSize = 28;

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  Widget build(BuildContext context) {
    final evento = context.watch<EventoProvider>().eventoActual;
    final puerta = context.watch<PuertaProvider>();

    // Con chips, la marca conserva su ancho y los chips usan el resto (con
    // desplazamiento propio si la letra del sistema está al máximo). Sin chips,
    // el título es la marca y se puede encoger para dejar sitio a las acciones.
    final titulo = showContext
        ? Row(
            children: [
              const _Marca(),
              const SizedBox(width: 12),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ChipContexto(
                        key: const ValueKey('chip_evento'),
                        icono: Icons.restaurant,
                        texto: evento?.displayName ?? 'Evento',
                        etiqueta: evento == null
                            ? 'Seleccionar evento'
                            : 'Cambiar evento: ${evento.displayName}',
                        onTap: () => EventoSelectorDialog.show(context),
                      ),
                      const SizedBox(width: 8),
                      _ChipContexto(
                        key: const ValueKey('chip_puerta'),
                        icono: Icons.door_front_door,
                        texto: puerta.puertaSeleccionada ?? '—',
                        etiqueta: puerta.puertaSeleccionada == null
                            ? 'Seleccionar puerta'
                            : 'Cambiar puerta: ${puerta.puertaSeleccionada}',
                        onTap: () async {
                          final seleccion = await PuertaSelectorDialog.show(
                            context,
                            initialPuerta: puerta.puertaSeleccionada,
                          );
                          if (seleccion != null) {
                            puerta.seleccionarPuerta(seleccion);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              // Aire a la derecha: el último chip no debe tocar el borde.
              const SizedBox(width: 8),
            ],
          )
        : const _Marca();

    return AppBar(
      centerTitle: false,
      titleSpacing: 16,
      toolbarHeight: _height,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: ScannerTheme.background,
      surfaceTintColor: Colors.transparent,
      title: titulo,
      actions: [...extraActions, const SizedBox(width: 4)],
    );
  }
}

/// Marca fija de la app: logo + "SIGA".
class _Marca extends StatelessWidget {
  const _Marca();

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // El PNG tiene fondo blanco opaco: el círculo blanco lo funde.
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              'assets/images/logo.png',
              key: const ValueKey('app_brand_logo'),
              fit: BoxFit.cover,
              semanticLabel: 'SIGA',
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'SIGA',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: ScannerTheme.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// Chip de contexto: fondo transparente, ícono de 28 dp y altura mínima de
/// 44 dp. Al no tener relleno se lee como una acción más del AppBar y el ícono
/// iguala visualmente a los del nav (los glifos de cubiertos/puerta son más
/// angostos que los estándar).
class _ChipContexto extends StatelessWidget {
  final IconData icono;
  final String texto;
  final String etiqueta;
  final VoidCallback onTap;

  const _ChipContexto({
    super.key,
    required this.icono,
    required this.texto,
    required this.etiqueta,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: etiqueta,
      child: Material(
        // Sin fondo ni borde: se leen como acciones planas del AppBar, igual
        // que los filtros de Reporte.
        color: Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icono,
                    size: HomeAppBar.actionIconSize,
                    color: ScannerTheme.brand700,
                  ),
                  const SizedBox(width: 6),
                  // El nombre del evento se recorta antes de empujar la barra.
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: Text(
                      texto,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: AppTypography.title,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
