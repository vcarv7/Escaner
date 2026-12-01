import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/settings_theme.dart';
import '../providers/persona_provider.dart';
import 'settings/settings_progress_bar.dart';

/// Progreso de sincronización inline, dentro de la card de Configuración.
///
/// Es UNA sola sincronización: la barra avanza primero con las personas y
/// luego con sus fotos, sin un segundo botón ni una segunda operación.
/// Sin modales: el operador puede seguir navegando mientras descarga.
/// El estado vive en [PersonaProvider], así que al volver a Configuración el
/// progreso sigue vivo.
class SyncProgressInline extends StatelessWidget {
  const SyncProgressInline({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PersonaProvider>(
      builder: (context, provider, _) {
        final enFotos = provider.syncFaseFotos;
        final conectando =
            provider.syncTotalPaginas == 0 && !provider.syncFaseFotos;
        final progreso = provider.syncProgressGlobal;
        final percent = progreso == null ? '—' : '${(progreso * 100).round()}%';

        // La palabra "Sincronizando" vive SOLO en la etiqueta de encima de la
        // barra: el detalle describe la fase sin repetirla.
        final detalle = conectando
            ? 'Conectando con el servidor...'
            : enFotos
            ? 'Guardando fotos '
                  '${provider.syncFotosProcesadas} de '
                  '${provider.syncFotosTotal}'
            : 'Página '
                  '${provider.syncPaginaActual} de '
                  '${provider.syncTotalPaginas} · '
                  '${provider.syncRecibidos} personas';

        final detalleSemantica = conectando
            ? 'Conectando con el servidor'
            : enFotos
            ? 'Guardando fotos '
                  '${provider.syncFotosProcesadas} de '
                  '${provider.syncFotosTotal}'
            : 'Página '
                  '${provider.syncPaginaActual} de '
                  '${provider.syncTotalPaginas}, '
                  '${provider.syncRecibidos} personas';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: SettingsTheme.panel,
                borderRadius: BorderRadius.circular(SettingsTheme.radiusPanel),
                border: Border.all(color: SettingsTheme.panelBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.sync_rounded,
                        size: 14,
                        color: SettingsTheme.brand,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            provider.isCancelling
                                ? 'Cancelando...'
                                : 'Sincronizando',
                            style: SettingsTheme.panelLabel,
                          ),
                        ),
                      ),
                      Text(percent, style: SettingsTheme.panelValue),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Semantics(
                    label: 'Progreso de sincronización',
                    value: provider.isCancelling ? 'Cancelando' : detalle,
                    child: SettingsProgressBar(
                      value: progreso,
                      barKey: const ValueKey('sync_progress_bar'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (!provider.isCancelling)
                    Semantics(
                      liveRegion: true,
                      label: detalleSemantica,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flexible(
                            child: Text(detalle, style: SettingsTheme.meta),
                          ),
                          // El tiempo cambia cada segundo: fuera del live
                          // region para no saturar al lector de pantalla.
                          ExcludeSemantics(
                            child: Text(
                              ' · ${formatSyncElapsed(provider.syncElapsed)}',
                              style: SettingsTheme.meta,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const ValueKey('sync_cancel_button'),
                onPressed: provider.isCancelling
                    ? null
                    : () => provider.cancelSync(),
                icon: const Icon(Icons.close_rounded),
                label: const Text('Cancelar'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Formato `mm:ss` del tiempo transcurrido.
String formatSyncElapsed(Duration d) {
  final m = d.inMinutes.toString().padLeft(2, '0');
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}
