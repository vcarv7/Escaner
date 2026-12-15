import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/settings_theme.dart';
import '../../../data/services/app_update_service.dart';
import '../../providers/update_monitor.dart';
import 'settings_card.dart';
import 'update_control.dart';

/// Tarjeta ACERCA DE: versión instalada (solo versionName), actualización de
/// la app y marca institucional.
class AboutCard extends StatelessWidget {
  /// Servicio inyectable en tests; por defecto, el real. Se comparte con el
  /// control de actualización.
  final AppUpdateService? service;

  /// Monitor global; si existe, comparte el chequeo automático con la tarjeta.
  final UpdateMonitor? updateMonitor;

  const AboutCard({super.key, this.service, this.updateMonitor});

  @override
  Widget build(BuildContext context) {
    const version = AppConstants.appVersion;

    return SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Versión', style: SettingsTheme.versionLabel),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: SettingsTheme.neutralSoft,
                  borderRadius: BorderRadius.circular(
                    SettingsTheme.radiusVersion,
                  ),
                ),
                child: Text(version, style: SettingsTheme.versionValue),
              ),
            ],
          ),
          const SizedBox(height: 14),
          UpdateControl(service: service, monitor: updateMonitor),
          const SizedBox(height: 14),
          const SettingsDivider(),
          const SizedBox(height: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppConstants.aboutUniversidad,
                style: SettingsTheme.legal,
                textAlign: TextAlign.center,
              ),
              Text(
                AppConstants.aboutDerechos,
                style: SettingsTheme.legal,
                textAlign: TextAlign.center,
              ),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: AppConstants.desarrolladoPorEtiqueta,
                      style: SettingsTheme.legal,
                    ),
                    TextSpan(
                      text: AppConstants.desarrolladoPorValor,
                      style: SettingsTheme.legalStrong,
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
