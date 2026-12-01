import 'package:material_ui/material_ui.dart';

import '../../../core/theme/scanner_theme.dart';

/// FAB único de la app: 56x56, marca SIGA y esquinas de card.
///
/// Escáner y Reporte comparten el mismo botón para que la esquina inferior
/// derecha se vea igual en las dos pestañas. Solo ícono: la etiqueta vive en
/// [semanticsLabel] para lectores de pantalla.
class SigaFab extends StatelessWidget {
  /// Texto para accesibilidad: qué hace el botón y por qué está bloqueado.
  final String semanticsLabel;

  /// `null` deshabilita el botón y lo atenúa.
  final VoidCallback? onPressed;

  /// Ícono del botón. Debe traer su propio `size` (28 en los FABs actuales).
  final Widget icon;

  /// Identifica el FAB para la animación de hero entre rutas.
  final Object heroTag;

  const SigaFab({
    super.key,
    required this.semanticsLabel,
    required this.onPressed,
    required this.icon,
    required this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final habilitado = onPressed != null;

    return Semantics(
      label: semanticsLabel,
      button: true,
      enabled: habilitado,
      child: FloatingActionButton(
        heroTag: heroTag,
        onPressed: onPressed,
        backgroundColor: habilitado
            ? ScannerTheme.brand700
            : ScannerTheme.brand700.withValues(alpha: 0.38),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ScannerTheme.radiusCard),
        ),
        child: icon,
      ),
    );
  }
}
