import 'package:flutter/material.dart';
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

  const HomeAppBar({
    super.key,
    this.showActions = true,
    this.extraActions = const [],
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
      title: const _Marca(),
      actions: [
        if (showActions)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 190),
                  child: _SelectorChip(
                    icono: Icons.restaurant,
                    texto: eventoActual?.displayName ?? 'Evento',
                    semantica: eventoActual == null
                        ? 'Seleccionar evento'
                        : 'Cambiar evento: ${eventoActual.displayName}',
                    onTap: () => EventoSelectorDialog.show(context),
                  ),
                ),
                const SizedBox(width: 4),
                _SelectorChip(
                  icono: Icons.door_front_door,
                  texto: puertaActual ?? 'Puerta',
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
  const _Marca();

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/logo.png',
            key: const ValueKey('app_brand_logo'),
            height: 28,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 8),
          Text(
            'SIGA',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

/// Chip tappable de evento/puerta: ícono + nombre, sin fondo ni sombra.
class _SelectorChip extends StatelessWidget {
  final IconData icono;
  final String texto;
  final String semantica;
  final VoidCallback onTap;

  const _SelectorChip({
    required this.icono,
    required this.texto,
    required this.semantica,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Semantics(
      label: semantica,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icono, size: 26, color: colorScheme.primary),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  texto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
