import 'package:flutter/widgets.dart';

import '../../providers/persona_provider.dart';
import '../../providers/tarjeta_provider.dart';
import '../overlay/overlay_message.dart';

/// Ejecuta la sincronización completa y muestra su resultado.
///
/// Es UNA sola acción para el operador, aunque descargue dos catálogos en
/// fases: primero personas (con sus fotos) y después tarjetas. Lo usan el panel
/// manual de Configuración y el arranque automático después de un login
/// correcto, para que ambos caminos tengan el mismo progreso, cancelar y
/// mensajes.
///
/// Si las tarjetas fallan, la sincronización NO se da por fallida: las personas
/// ya descargadas sirven para escanear y las tarjetas anteriores siguen en
/// disco. El aviso lo dice, para que el operador sepa que ese catálogo quedó
/// viejo.
Future<void> sincronizarPersonas(
  BuildContext context,
  PersonaProvider personaProvider,
  TarjetaProvider tarjetaProvider,
) async {
  if (personaProvider.isSyncing || tarjetaProvider.isSyncing) return;

  final personasOk = await personaProvider.syncPersonas();
  if (!context.mounted) return;

  if (!personasOk) {
    if (personaProvider.syncWasCancelled) {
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
    return;
  }

  final tarjetasOk = await tarjetaProvider.syncTarjetas();
  if (!context.mounted) return;

  final fotos = personaProvider.syncFotosTotal;
  final pendientes = personaProvider.syncFotosFallidas;
  final partes = <String>[
    '${personaProvider.totalCount} personas',
    if (tarjetasOk) '${tarjetaProvider.totalCount} tarjetas',
    if (fotos > 0) '${personaProvider.syncFotosGuardadas} fotos guardadas',
  ];
  final detalle = partes.join(', ');
  final pendientesTexto = pendientes > 0
      ? ' ($pendientes fotos pendientes para la próxima)'
      : '';

  if (tarjetasOk) {
    OverlayMessage.success(
      context,
      'Sincronización completa: $detalle$pendientesTexto',
    );
    return;
  }

  if (tarjetaProvider.syncWasCancelled) {
    OverlayMessage.info(
      context,
      'Sincronización de tarjetas cancelada. Se conservan las tarjetas '
      'que ya estaban guardadas.',
    );
    return;
  }

  // Personas y fotos al día: el catálogo de tarjetas es lo único que quedó
  // viejo. No se pinta como error total para no asustar sin motivo.
  OverlayMessage.warning(
    context,
    'Personas y fotos al día, pero las tarjetas no se actualizaron: '
    '${tarjetaProvider.error ?? 'error desconocido'}',
  );
}
