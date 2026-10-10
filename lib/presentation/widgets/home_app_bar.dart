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

  const HomeAppBar({
    super.key,
    required this.onMenuPressed,
    this.showActions = true,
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

    return AppBar(
      leading: Semantics(
        label: 'Abrir menú lateral',
        child: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: onMenuPressed,
        ),
      ),
      title: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // El contexto operativo ocupa el ancho completo: sin evento ni
          // puerta no se puede escanear, y SIGA ya vive en el launcher, el
          // login y el drawer. Queda de fallback para no dejar la barra vacía.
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
            )
          else if (puertaActual == null)
            const Text('SIGA'),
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
      ),
      centerTitle: false,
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