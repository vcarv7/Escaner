import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../providers/evento_provider.dart';
import '../providers/puerta_provider.dart';
import 'dialogs/evento_selector_dialog.dart';
import 'dialogs/puerta_selector_dialog.dart';
import 'session_button.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool showActions;

  /// Cuando es false (p. ej. en Ajustes) la barra muestra siempre "SIGA"
  /// (sin el contexto de evento/puerta, que solo aplica al escaneo).
  final bool showContext;

  /// Cuando es true, el leading es el botón de sesión (login / inicial del
  /// operador). Solo el escáner lo lleva: en Reporte y Ajustes la barra es
  /// marca pura con "SIGA" pegado a la izquierda.
  final bool showSessionButton;

  /// Título alternativo cuando no hay contexto (Reporte muestra "Reporte").
  final String? title;

  /// Acciones propias de la página actual (p. ej. los filtros de Reporte).
  final List<Widget> extraActions;

  const HomeAppBar({
    super.key,
    this.showActions = true,
    this.showContext = true,
    this.showSessionButton = true,
    this.title,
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

    // El contexto operativo (evento/puerta) solo vive en el tab de escaneo.
    // En Ajustes —o sin contexto— la barra es la de marca: SIGA centrado.
    final mostrarContexto =
        showContext && (eventoActual != null || puertaActual != null);

    return AppBar(
      leading: showSessionButton ? const SessionButton() : null,
      title: mostrarContexto
          ? Row(
              children: [
                if (eventoActual != null)
                  // El evento se queda con todo el espacio hasta los
                  // selectores; si aun así no cabe (pantallas chicas + letra
                  // grande), se escala lo mínimo en vez de cortar letras.
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        eventoActual.displayName,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                if (eventoActual != null && puertaActual != null)
                  const SizedBox(width: 12),
                if (puertaActual != null)
                  // La puerta es corta: ancho propio, siempre completa.
                  Text(
                    puertaActual,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
              ],
            )
          : Text(title ?? 'SIGA'),
      centerTitle: showSessionButton && !mostrarContexto,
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
        ],
        ...extraActions,
      ],
    );
  }
}
