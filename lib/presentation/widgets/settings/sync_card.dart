import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/persona_provider.dart';
import '../overlay/overlay_message.dart';
import '../sync_progress_inline.dart';
import 'settings_card.dart';
import 'sync_error_visual.dart';

/// Tarjeta SINCRONIZACIÓN: lista de personas, botón/progreso y último sync.
///
/// La sincronización es la ÚNICA operación que exige sesión: es la única que
/// habla con el servidor. El escaneo es local y sigue funcionando sin token.
class SyncCard extends StatelessWidget {
  const SyncCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final personaProvider = context.watch<PersonaProvider>();
    final haySesion = context.watch<AuthProvider>().isAuthenticated;
    final errorVisual = personaProvider.error == null
        ? null
        : syncErrorVisual(personaProvider.error!, colorScheme);

    return SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lista de personas',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: personaProvider.isSyncing
                ? const SyncProgressInline()
                : OutlinedButton.icon(
                    key: const ValueKey('settings_sync_button'),
                    onPressed: !haySesion
                        ? null
                        : () => _startSync(context, personaProvider),
                    icon: const Icon(Icons.sync_rounded),
                    label: Text(
                      haySesion
                          ? 'Sincronizar ahora'
                          : 'Inicia sesión para sincronizar',
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          if (personaProvider.lastSync != null) ...[
            const SettingsDivider(),
            const SizedBox(height: 8),
            Text(
              'Última sincronización: ${_formatDateTime(personaProvider.lastSync!)}',
              style: TextStyle(
                fontSize: 13,
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            Text(
              '${personaProvider.totalCount} personas cargadas',
              style: TextStyle(
                fontSize: 13,
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ] else if (personaProvider.hasPersonas) ...[
            const SettingsDivider(),
            const SizedBox(height: 8),
            Text(
              '${personaProvider.totalCount} personas en caché local',
              style: TextStyle(
                fontSize: 13,
                color: colorScheme.onSurface.withValues(alpha: 0.6),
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
                    personaProvider.error!,
                    style: TextStyle(fontSize: 13, color: errorVisual.color),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  /// Inicia la sincronización. El progreso es inline (la card muestra la
  /// barra en lugar del botón), así que aquí solo se espera el resultado y
  /// se muestra el mensaje que corresponda: éxito, cancelación (neutro) o
  /// error (rojo + fila inline en la card).
  Future<void> _startSync(
    BuildContext context,
    PersonaProvider personaProvider,
  ) async {
    final success = await personaProvider.syncPersonas();
    if (!context.mounted) return;

    if (success) {
      final fotos = personaProvider.syncFotosTotal;
      final pendientes = personaProvider.syncFotosFallidas;
      final detalleFotos = fotos == 0
          ? ''
          : ' y ${personaProvider.syncFotosGuardadas} fotos guardadas'
                '${pendientes > 0 ? ' ($pendientes pendientes para la próxima)' : ''}';
      OverlayMessage.success(
        context,
        'Sincronización completa: ${personaProvider.totalCount} personas'
        '$detalleFotos',
      );
    } else if (personaProvider.syncWasCancelled) {
      OverlayMessage.info(
        context,
        'Sincronización cancelada. Se conserva lo que ya estaba guardado.',
      );
    } else {
      OverlayMessage.error(
        context,
        personaProvider.error ?? 'Error al sincronizar',
      );
    }
  }
}
