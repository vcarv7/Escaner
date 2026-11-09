import 'package:flutter/widgets.dart';

import '../../providers/persona_provider.dart';
import '../overlay/overlay_message.dart';

/// Ejecuta la sincronización y muestra su resultado.
///
/// Lo usan el panel manual de Configuración y el arranque automático después de un
/// login correcto, para que ambos caminos tengan el mismo progreso, cancelar
/// y mensajes.
Future<void> sincronizarPersonas(
  BuildContext context,
  PersonaProvider personaProvider,
) async {
  if (personaProvider.isSyncing) return;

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
