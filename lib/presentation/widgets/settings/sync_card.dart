import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/settings_theme.dart';
import '../../pages/login_page.dart';
import '../../providers/auth_provider.dart';
import '../../providers/persona_provider.dart';
import '../../providers/tarjeta_provider.dart';
import '../scan_item/scan_item_constants.dart';
import '../sync_progress_inline.dart';
import 'settings_card.dart';
import 'settings_progress_bar.dart';
import 'sync_action.dart';
import 'sync_error_visual.dart';
import 'sync_status_chip.dart';

/// Tarjeta SINCRONIZACIÓN: estado de la lista, acción y último sync.
///
/// La sincronización es la ÚNICA operación que exige sesión: es la única que
/// habla con el servidor. El escaneo es local y sigue funcionando sin token.
class SyncCard extends StatelessWidget {
  const SyncCard({super.key});

  @override
  Widget build(BuildContext context) {
    final personaProvider = context.watch<PersonaProvider>();
    // La sincronización de tarjetas es una fase de la MISMA acción: mientras
    // cualquiera de las dos corre, la card muestra el progreso y no el panel.
    final tarjetasProvider = context.watch<TarjetaProvider?>();
    final sincronizando =
        personaProvider.isSyncing || (tarjetasProvider?.isSyncing ?? false);
    final haySesion = context.watch<AuthProvider>().isAuthenticated;
    final error = personaProvider.error;
    final errorVisual = error == null
        ? null
        : syncErrorVisual(error, Theme.of(context).colorScheme);
    final status = _statusFor(personaProvider);

    return SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Lista de personas',
                  style: SettingsTheme.cardTitle,
                ),
              ),
              // Mientras sincroniza, el progreso inline ya avisa del estado:
              // el chip sobraría y repetiría el aviso.
              if (!sincronizando)
                SyncStatusChip(
                  label: status.label,
                  background: status.background,
                  foreground: status.foreground,
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (sincronizando)
            const SyncProgressInline()
          else
            _SyncStatusPanel(
              haySesion: haySesion,
              percent: personaProvider.hasPersonas ? '100%' : '0%',
              value: personaProvider.hasPersonas ? 1.0 : 0.0,
              onTap: () => _onSyncTap(context, haySesion, personaProvider),
            ),
          const SizedBox(height: 12),
          if (personaProvider.lastSync != null) ...[
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(
                    text: 'Última sincronización: ',
                    style: SettingsTheme.meta,
                  ),
                  TextSpan(
                    text: _formatDateTime(personaProvider.lastSync!),
                    style: SettingsTheme.metaStrong,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
          ],
          // El catálogo en disco es de una versión anterior a la que usa la
          // app: le falta el CI de la persona, así que la edad de la card no
          // sale. No se invalida (sigue sirviendo para escanear), solo se
          // avisa de que hay que sincronizar.
          if (personaProvider.catalogoDesactualizado) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.sync_problem_rounded,
                  size: 18,
                  color: SettingsTheme.warning,
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'El catálogo no tiene los datos actuales. '
                    'Sincroniza para ver la edad.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                      color: SettingsTheme.warning,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (personaProvider.hasPersonas)
            _LineaConteo(
              cantidad: personaProvider.totalCount,
              etiqueta: personaProvider.lastSync != null
                  ? ' personas cargadas correctamente'
                  : ' personas en caché local',
              color: SettingsTheme.successDot,
            )
          else
            const Text('Sin personas cargadas', style: SettingsTheme.meta),
          // Las tarjetas son un catálogo aparte: con la misma acción de
          // sincronización, su estado se lee en su propia línea.
          if (tarjetasProvider != null) ...[
            const SizedBox(height: 2),
            if (tarjetasProvider.hasTarjetas)
              _LineaConteo(
                cantidad: tarjetasProvider.totalCount,
                etiqueta: tarjetasProvider.lastSync != null
                    ? ' tarjetas cargadas correctamente'
                    : ' tarjetas en caché local',
                color: ScanItemColors.tarjeta,
              )
            else
              const Text('Sin tarjetas cargadas', style: SettingsTheme.meta),
            if (tarjetasProvider.error != null)
              Text(
                'Tarjetas: ${tarjetasProvider.error}',
                style: SettingsTheme.meta.copyWith(
                  color: SettingsTheme.danger,
                ),
              ),
          ],
          if (errorVisual != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(errorVisual.icon, size: 16, color: errorVisual.color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    error!,
                    style: SettingsTheme.meta.copyWith(
                      color: errorVisual.color,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _onSyncTap(
    BuildContext context,
    bool haySesion,
    PersonaProvider personaProvider,
  ) {
    if (!haySesion) {
      unawaited(
        Navigator.of(
          context,
        ).push<bool>(MaterialPageRoute(builder: (_) => const LoginPage())),
      );
      return;
    }
    final tarjetas = context.read<TarjetaProvider>();
    unawaited(sincronizarPersonas(context, personaProvider, tarjetas));
  }

  ({String label, Color background, Color foreground}) _statusFor(
    PersonaProvider provider,
  ) {
    if (provider.error != null) {
      return (
        label: 'Error',
        background: SettingsTheme.dangerSoft,
        foreground: SettingsTheme.danger,
      );
    }
    if (!provider.hasPersonas) {
      return (
        label: 'Sin datos',
        background: SettingsTheme.neutralSoft,
        foreground: SettingsTheme.muted,
      );
    }
    if (provider.lastSync == null) {
      return (
        label: 'Sin sincronizar',
        background: SettingsTheme.warningSoft,
        foreground: SettingsTheme.warning,
      );
    }
    return (
      label: 'Al día',
      background: SettingsTheme.successSoft,
      foreground: SettingsTheme.success,
    );
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

/// Línea de conteo del catálogo: punto de color, número y texto.
class _LineaConteo extends StatelessWidget {
  final int cantidad;
  final String etiqueta;
  final Color color;

  const _LineaConteo({
    required this.cantidad,
    required this.etiqueta,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 6),
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$cantidad',
                  style: SettingsTheme.metaCount,
                ),
                TextSpan(text: etiqueta, style: SettingsTheme.meta),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SyncStatusPanel extends StatelessWidget {
  final bool haySesion;
  final String percent;
  final double value;
  final VoidCallback onTap;

  const _SyncStatusPanel({
    required this.haySesion,
    required this.percent,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final label = haySesion
        ? 'Estado de base de datos'
        : 'Inicia sesión para sincronizar';
    final accion = haySesion ? 'Sincronizar ahora' : 'Iniciar sesión';

    return Semantics(
      button: true,
      label: accion,
      child: Tooltip(
        message: accion,
        child: Material(
          color: SettingsTheme.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SettingsTheme.radiusPanel),
            side: const BorderSide(color: SettingsTheme.panelBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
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
                        child: Text(label, style: SettingsTheme.panelLabel),
                      ),
                      Text(percent, style: SettingsTheme.panelValue),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SettingsProgressBar(
                    value: value,
                    barKey: const ValueKey('settings_sync_progress_bar'),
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
