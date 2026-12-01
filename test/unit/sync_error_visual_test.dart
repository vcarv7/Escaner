import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/core/theme/app_theme.dart';
import 'package:escaner_1/presentation/widgets/settings/sync_error_visual.dart';

void main() {
  final colorScheme = ColorScheme.fromSeed(seedColor: const Color(0xFFCC092F));

  group('syncErrorVisual', () {
    test('timeout → aviso ámbar con reloj', () {
      final visual = syncErrorVisual('Tiempo de espera agotado', colorScheme);

      expect(visual.color, AppTheme.warning);
      expect(visual.icon, Icons.access_time);
    });

    test('sin conexión → error con wifi apagado', () {
      final visual = syncErrorVisual('Sin conexión a la red', colorScheme);

      expect(visual.color, colorScheme.error);
      expect(visual.icon, Icons.wifi_off);
    });

    test('servidor → error genérico', () {
      final visual = syncErrorVisual('Error del servidor (500)', colorScheme);

      expect(visual.color, colorScheme.error);
      expect(visual.icon, Icons.error_outline);
    });

    test('no autorizado → aviso ámbar con candado', () {
      final visual = syncErrorVisual('No autorizado', colorScheme);

      expect(visual.color, AppTheme.warning);
      expect(visual.icon, Icons.lock_outline);
    });

    test('sesión expirada → aviso ámbar con candado', () {
      final visual = syncErrorVisual('Sesión expirada', colorScheme);

      expect(visual.color, AppTheme.warning);
      expect(visual.icon, Icons.lock_outline);
    });

    test('acceso denegado → error con bloqueo', () {
      final visual = syncErrorVisual('Acceso denegado', colorScheme);

      expect(visual.color, colorScheme.error);
      expect(visual.icon, Icons.block);
    });

    test('mensaje desconocido → error genérico', () {
      final visual = syncErrorVisual('Algo salió mal', colorScheme);

      expect(visual.color, colorScheme.error);
      expect(visual.icon, Icons.error_outline);
    });

    test('la clasificación ignora mayúsculas', () {
      final visual = syncErrorVisual('SERVIDOR CAÍDO', colorScheme);

      expect(visual.icon, Icons.error_outline);
    });
  });
}
