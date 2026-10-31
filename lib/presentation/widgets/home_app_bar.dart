import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../providers/evento_provider.dart';
import '../providers/puerta_provider.dart';
import 'dialogs/evento_selector_dialog.dart';
import 'dialogs/puerta_selector_dialog.dart';

/// Barra superior de la app.
///
/// La marca (logo + SIGA) es fija y se muestra en todas las páginas. En el
/// escáner, los selectores de evento y puerta se pegan al extremo derecho,
/// igual que las acciones propias de cada página. El login no vive acá: se
/// entra desde Ajustes → Cuenta.
class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Muestra los selectores de evento y puerta (solo en el escáner).
  final bool showActions;

  /// Acciones propias de la página actual (p. ej. los filtros de Reporte).
  final List<Widget> extraActions;

  /// Barra flotante sobre la cámara (tab Escáner): fondo transparente, marca
  /// en blanco y chips "glass" para que se lean sobre cualquier escena.
  final bool transparent;

  const HomeAppBar({
    super.key,
    this.showActions = true,
    this.extraActions = const [],
    this.transparent = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(AppTheme.appBarHeight);

  @override
  Widget build(BuildContext context) {
    final eventoProvider = context.watch<EventoProvider>();
    final puertaProvider = context.watch<PuertaProvider>();
    final eventoActual = eventoProvider.eventoActual;
    final puertaActual = puertaProvider.puertaSeleccionada;

    return AppBar(
      centerTitle: false,
      titleSpacing: 8,
      backgroundColor: transparent ? Colors.transparent : null,
      systemOverlayStyle: transparent ? SystemUiOverlayStyle.light : null,
      title: _Marca(
        foreground: transparent ? Colors.white : null,
        glass: transparent,
      ),
      actions: [
        if (showActions)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SelectorIcono(
                  icono: Icons.restaurant,
                  semantica: eventoActual == null
                      ? 'Seleccionar evento'
                      : 'Cambiar evento: ${eventoActual.displayName}',
                  onTap: () => EventoSelectorDialog.show(context),
                ),
                const SizedBox(width: 8),
                _SelectorIcono(
                  icono: Icons.door_front_door,
                  semantica: puertaActual == null
                      ? 'Seleccionar puerta'
                      : 'Cambiar puerta: $puertaActual',
                  onTap: () async {
                    final puerta = await PuertaSelectorDialog.show(
                      context,
                      initialPuerta: puertaActual,
                    );
                    if (puerta != null) {
                      puertaProvider.seleccionarPuerta(puerta);
                    }
                  },
                ),
              ],
            ),
          ),
        ...extraActions,
      ],
    );
  }
}

/// Marca fija de la app: logo + "SIGA".
class _Marca extends StatelessWidget {
  /// Color del texto. `null` = color de superficie del tema (barra blanca).
  final Color? foreground;

  /// Sobre la cámara: fondo oscuro semitransparente para asegurar contraste.
  final bool glass;

  const _Marca({this.foreground, this.glass = false});

  @override
  Widget build(BuildContext context) {
    final marca = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // El PNG tiene fondo blanco opaco: el círculo blanco lo funde y el
          // recorte ovalado elimina las esquinas cuadradas sobre la cámara.
          Container(
            width: 30,
            height: 30,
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
          Text(
            'SIGA',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: foreground ?? Theme.of(context).colorScheme.onSurface,
              // Sobre la cámara la marca no lleva fondo: la sombra le da el
              // contraste que antes aportaba la píldora.
              shadows: glass
                  ? const [
                      Shadow(color: Colors.black54, blurRadius: 6),
                    ]
                  : null,
            ),
          ),
        ],
      ),
    );

    return marca;
  }
}

/// Botón circular "glass" de evento/puerta. En el home la barra muestra solo
/// el icono: la selección concreta vive en el panel del escáner.
class _SelectorIcono extends StatelessWidget {
  final IconData icono;
  final String semantica;
  final VoidCallback onTap;

  const _SelectorIcono({
    required this.icono,
    required this.semantica,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semantica,
      button: true,
      child: Tooltip(
        message: semantica,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(icono, size: 22, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}
