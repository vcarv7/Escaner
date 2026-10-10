import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../providers/evento_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/puerta_provider.dart';
import 'dialogs/filtro_dialog.dart';
import 'dialogs/evento_selector_dialog.dart';
import 'dialogs/puerta_selector_dialog.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onMenuPressed;
  final bool showActions;

  /// Cuando es false (p. ej. en Ajustes) la barra muestra siempre "SIGA"
  /// centrado: el contexto de evento/puerta solo aplica al escaneo.
  final bool showContext;

  const HomeAppBar({
    super.key,
    required this.onMenuPressed,
    this.showActions = true,
    this.showContext = true,
  });

  @override
  Size get preferredSize => const Size.fromHeight(AppTheme.appBarHeight);

  static Future<FiltroData?> _showFiltroDialog(BuildContext context, FiltroData filtro) async {
    return showDialog<FiltroData>(
      context: context,
      builder: (context) => FiltroDialog(filtroInicial: filtro),
    );
  }

  @override
  Widget build(BuildContext context) {
    final eventoProvider = context.watch<EventoProvider>();
    final settings = context.watch<SettingsProvider>();
    final puertaProvider = context.watch<PuertaProvider>();
    final eventoActual = eventoProvider.eventoActual;
    final filtro = settings.filtro;
    final puertaActual = puertaProvider.puertaSeleccionada;

    // El contexto operativo (evento/puerta) solo vive en el tab de escaneo.
    // En Ajustes —o sin contexto— la barra es la de marca: SIGA centrado.
    final mostrarContexto =
        showContext && (eventoActual != null || puertaActual != null);

    return AppBar(
      leading: Semantics(
        label: 'Abrir menú lateral',
        child: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: onMenuPressed,
        ),
      ),
      title: mostrarContexto
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eventoActual != null)
                  Text(
                    eventoActual.displayName,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                if (puertaActual != null)
                  Text(
                    'Puerta: $puertaActual',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
              ],
            )
          : const Text('SIGA'),
      centerTitle: !mostrarContexto,
      actions: [
        if (showActions) ...[
          Semantics(
            label: 'Cambiar evento',
            child: IconButton(
              icon: const Icon(Icons.restaurant),
              iconSize: 26,
              tooltip: 'Cambiar evento',
              onPressed: () => EventoSelectorDialog.show(context),
            ),
          ),
          Semantics(
            label: 'Cambiar puerta',
            child: IconButton(
              icon: const Icon(Icons.door_front_door),
              iconSize: 26,
              tooltip: 'Cambiar puerta',
              onPressed: () async {
                final puerta = await PuertaSelectorDialog.show(
                  context,
                  initialPuerta: puertaActual,
                );
                if (puerta != null) {
                  puertaProvider.seleccionarPuerta(puerta);
                }
              },
            ),
          ),
          Semantics(
            label: 'Filtrar escaneos',
            child: IconButton(
              icon: const Icon(Icons.filter_list),
              iconSize: 26,
              tooltip: 'Filtrar',
              onPressed: () => _showFiltroDialog(context, filtro),
            ),
          ),
        ],
      ],
    );
  }
}