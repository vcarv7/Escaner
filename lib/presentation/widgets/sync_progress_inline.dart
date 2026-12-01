import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/settings_theme.dart';
import '../providers/persona_provider.dart';
import '../providers/tarjeta_provider.dart';
import 'settings/settings_progress_bar.dart';

/// Progreso de sincronización inline, dentro de la card de Configuración.
///
/// Es UNA sola acción para el operador aunque se descarguen dos catálogos: la
/// barra avanza primero con las personas (y sus fotos) y después con las
/// tarjetas, sin un segundo botón ni una segunda operación. Sin modales: el
/// operador puede seguir navegando mientras descarga.
///
/// El estado vive en los providers, así que al volver a Configuración el
/// progreso sigue vivo.
class SyncProgressInline extends StatelessWidget {
  const SyncProgressInline({super.key});

  @override
  Widget build(BuildContext context) {
    // El catálogo de tarjetas es opcional en el árbol: los tests de esta card
    // montan solo el provider de personas y no deben romperse.
    final tarjetas = context.watch<TarjetaProvider?>();
    if (tarjetas != null && tarjetas.isSyncing) {
      return _ProgresoTarjetas(provider: tarjetas);
    }

    return Consumer<PersonaProvider>(
      builder: (context, provider, _) {
        final enFotos = provider.syncFaseFotos;
        final conectando =
            provider.syncTotalPaginas == 0 && !provider.syncFaseFotos;
        final progreso = provider.syncProgressGlobal;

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

        return _PanelProgreso(
          cancelando: provider.isCancelling,
          progreso: progreso,
          detalle: detalle,
          detalleSemantica: detalleSemantica,
          tiempo: formatSyncElapsed(provider.syncElapsed),
          barKey: const ValueKey('sync_progress_bar'),
          onCancel: provider.isCancelling ? null : () => provider.cancelSync(),
        );
      },
    );
  }
}

/// Fase de tarjetas de la misma sincronización.
class _ProgresoTarjetas extends StatelessWidget {
  final TarjetaProvider provider;

  const _ProgresoTarjetas({required this.provider});

  @override
  Widget build(BuildContext context) {
    final conectando = provider.syncTotalPaginas == 0;
    final detalle = conectando
        ? 'Conectando con el servidor...'
        : 'Tarjetas: página '
              '${provider.syncPaginaActual} de '
              '${provider.syncTotalPaginas} · '
              '${provider.syncRecibidos} tarjetas';
    final detalleSemantica = conectando
        ? 'Conectando con el servidor'
        : 'Tarjetas: página '
              '${provider.syncPaginaActual} de '
              '${provider.syncTotalPaginas}, '
              '${provider.syncRecibidos} tarjetas';

    return _PanelProgreso(
      cancelando: provider.isCancelling,
      progreso: provider.syncProgress,
      detalle: detalle,
      detalleSemantica: detalleSemantica,
      tiempo: null,
      barKey: const ValueKey('tarjetas_sync_progress_bar'),
      onCancel: provider.isCancelling ? null : () => provider.cancelSync(),
    );
  }
}

/// Panel común de las dos fases: etiqueta, porcentaje, barra, detalle y el
/// botón de cancelar. Una sola definición para que las dos fases se lean igual.
class _PanelProgreso extends StatelessWidget {
  final bool cancelando;
  final double? progreso;
  final String detalle;
  final String detalleSemantica;

  /// Tiempo transcurrido en `mm:ss`. Null en las fases que no lo muestran.
  final String? tiempo;
  final Key barKey;
  final VoidCallback? onCancel;

  const _PanelProgreso({
    required this.cancelando,
    required this.progreso,
    required this.detalle,
    required this.detalleSemantica,
    required this.tiempo,
    required this.barKey,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final percent = progreso == null ? '—' : '${(progreso! * 100).round()}%';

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
                        cancelando ? 'Cancelando...' : 'Sincronizando',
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
                value: cancelando ? 'Cancelando' : detalle,
                child: SettingsProgressBar(value: progreso, barKey: barKey),
              ),
              const SizedBox(height: 8),
              if (!cancelando)
                Semantics(
                  liveRegion: true,
                  label: detalleSemantica,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: Text(detalle, style: SettingsTheme.meta),
                      ),
                      // El tiempo cambia cada segundo: fuera del live region
                      // para no saturar al lector de pantalla.
                      if (tiempo != null)
                        ExcludeSemantics(
                          child: Text(
                            ' · $tiempo',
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
            onPressed: onCancel,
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
  }
}

/// Formato `mm:ss` del tiempo transcurrido.
String formatSyncElapsed(Duration d) {
  final m = d.inMinutes.toString().padLeft(2, '0');
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}
