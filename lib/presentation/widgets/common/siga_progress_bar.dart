import 'package:material_ui/material_ui.dart';

/// Barra de progreso común de la app: 8 dp, extremos redondeados y fondo
/// tintado del mismo color.
///
/// La usan el plan del home, la sincronización y la descarga de
/// actualizaciones para que todas se lean igual. El color lo decide cada
/// llamador (el plan cambia a ámbar/rojo según lo que reste).
class SigaProgressBar extends StatelessWidget {
  final double? value;
  final Color color;
  final double height;

  /// Key de la barra interna: los tests de sync/actualización la buscan por
  /// `LinearProgressIndicator`, no por este wrapper.
  final Key? barKey;

  const SigaProgressBar({
    super.key,
    required this.value,
    required this.color,
    this.height = 8,
    this.barKey,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: LinearProgressIndicator(
        key: barKey,
        value: value,
        minHeight: height,
        backgroundColor: color.withValues(alpha: 0.15),
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
}
