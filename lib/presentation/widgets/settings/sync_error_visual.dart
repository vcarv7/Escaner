import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_theme.dart';

/// Presentación de un error de sincronización: color e ícono según su causa.
@immutable
class SyncErrorVisual {
  final Color color;
  final IconData icon;

  const SyncErrorVisual({required this.color, required this.icon});

  @override
  bool operator ==(Object other) =>
      other is SyncErrorVisual && other.color == color && other.icon == icon;

  @override
  int get hashCode => Object.hash(color, icon);
}

/// Clasifica el mensaje de error del servidor en su visual: timeout y sesión
/// expirada son avisos (ámbar); conexión, servidor y acceso denegado son
/// errores (rojo). Vive aparte de la tarjeta para poder probarlo sin abrir el
/// widget.
SyncErrorVisual syncErrorVisual(String error, ColorScheme colorScheme) {
  final mensaje = error.toLowerCase();

  if (mensaje.contains('tiempo') || mensaje.contains('timeout')) {
    return SyncErrorVisual(color: AppTheme.warning, icon: Icons.access_time);
  }
  if (mensaje.contains('conexión') ||
      mensaje.contains('sin conexión') ||
      mensaje.contains('red')) {
    return SyncErrorVisual(color: colorScheme.error, icon: Icons.wifi_off);
  }
  if (mensaje.contains('servidor') || mensaje.contains('500')) {
    return SyncErrorVisual(
        color: colorScheme.error, icon: Icons.error_outline);
  }
  if (mensaje.contains('no autorizado') ||
      mensaje.contains('sesión expirada')) {
    return SyncErrorVisual(color: AppTheme.warning, icon: Icons.lock_outline);
  }
  if (mensaje.contains('acceso denegado')) {
    return SyncErrorVisual(color: colorScheme.error, icon: Icons.block);
  }
  return SyncErrorVisual(color: colorScheme.error, icon: Icons.error_outline);
}
