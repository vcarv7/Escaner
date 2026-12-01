import 'package:material_ui/material_ui.dart';

import '../../../core/theme/settings_theme.dart';

/// Marco visual de las cards de Configuración: blanco, radio 16 y sombra
/// suave, como el mock de Stitch.
class SettingsCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const SettingsCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(SettingsTheme.cardPadding),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: SettingsTheme.card,
        borderRadius: BorderRadius.circular(SettingsTheme.radiusCard),
        border: Border.all(color: SettingsTheme.cardBorder),
        boxShadow: SettingsTheme.cardShadow,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Separador interno de las cards de Configuración.
class SettingsDivider extends StatelessWidget {
  const SettingsDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, thickness: 1, color: SettingsTheme.divider);
  }
}
