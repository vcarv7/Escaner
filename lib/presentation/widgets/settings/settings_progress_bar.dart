import 'package:material_ui/material_ui.dart';

import '../../../core/theme/settings_theme.dart';

/// Barra de 6 px del rediseño de Configuración: pista neutra y relleno con el
/// degradado del mock, de brand a rose.
///
/// Mantiene un `LinearProgressIndicator` con [barKey] para que los tests de
/// sync y actualización sigan leyendo el valor real.
class SettingsProgressBar extends StatelessWidget {
  final double? value;

  /// Key de la barra interna: los tests la buscan por
  /// `LinearProgressIndicator`, no por este wrapper.
  final Key? barKey;

  const SettingsProgressBar({super.key, required this.value, this.barKey});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        height: 6,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: SettingsTheme.track),
            ShaderMask(
              shaderCallback: (rect) => const LinearGradient(
                colors: [SettingsTheme.brand, SettingsTheme.brandAccent],
              ).createShader(rect),
              blendMode: BlendMode.srcIn,
              child: LinearProgressIndicator(
                key: barKey,
                value: value,
                minHeight: 6,
                backgroundColor: Colors.transparent,
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
