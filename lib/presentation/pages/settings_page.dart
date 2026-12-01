import 'package:material_ui/material_ui.dart';

import '../../core/theme/settings_theme.dart';
import '../widgets/settings/about_card.dart';
import '../widgets/settings/feedback_card.dart';
import '../widgets/settings/import_card.dart';
import '../widgets/settings/importar_solapines.dart';
import '../widgets/settings/settings_section_header.dart';
import '../widgets/settings/sync_card.dart';

/// Configuración: sincronización, feedback de escaneo y acerca de.
///
/// Cada tarjeta lee su propio provider del contexto; la página solo compone.
class SettingsPage extends StatelessWidget {
  /// Key de la sección SINCRONIZACIÓN para que el home pueda desplazarse
  /// hasta ella después de un login correcto.
  final GlobalKey? syncKey;

  const SettingsPage({super.key, this.syncKey});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: SettingsTheme.background,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            children: [
              Column(
                key: syncKey,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: const [
                  SettingsSectionHeader('Sincronización'),
                  SyncCard(),
                ],
              ),
              const SizedBox(height: SettingsTheme.sectionGap),
              const SettingsSectionHeader('Al escanear'),
              const FeedbackCard(),
              const SizedBox(height: SettingsTheme.sectionGap),
              const SettingsSectionHeader('Accesos'),
              ImportCard(onImportar: () => importarSolapines(context)),
              const SizedBox(height: SettingsTheme.sectionGap),
              const SettingsSectionHeader('Acerca de'),
              const AboutCard(),
            ],
          ),
        ),
      ),
    );
  }
}
