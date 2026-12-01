import 'package:material_ui/material_ui.dart';

import '../../../core/theme/settings_theme.dart';

/// Título de sección de Configuración: mayúsculas, 12.5 px y gris tenue.
class SettingsSectionHeader extends StatelessWidget {
  final String title;

  const SettingsSectionHeader(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 8,
        bottom: SettingsTheme.sectionLabelGap,
      ),
      child: Text(title.toUpperCase(), style: SettingsTheme.sectionLabel),
    );
  }
}
