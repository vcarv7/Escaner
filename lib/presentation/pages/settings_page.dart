import 'package:material_ui/material_ui.dart';

import '../../core/theme/settings_theme.dart';
import '../providers/update_monitor.dart';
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

  /// Key de la sección ACERCA DE para que el banner de actualización pueda
  /// desplazarse hasta ella.
  final GlobalKey? updateKey;

  /// Monitor compartido con el banner; opcional para los tests de la página.
  final UpdateMonitor? updateMonitor;

  const SettingsPage({
    super.key,
    this.syncKey,
    this.updateKey,
    this.updateMonitor,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: SettingsTheme.background,
      // No se usa ListView: el banner debe poder hacer `ensureVisible` sobre
      // la sección ACERCA DE, que con ListView podía no estar construida.
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                  Column(
                    key: updateKey,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SettingsSectionHeader('Acerca de'),
                      AboutCard(updateMonitor: updateMonitor),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
