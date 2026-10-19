import 'package:flutter/material.dart';
import '../../../core/constants/app_constants.dart';
import 'settings_card.dart';
import 'update_control.dart';

/// Tarjeta ACERCA DE: versión, actualización de la app y marca institucional.
class AboutCard extends StatelessWidget {
  const AboutCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // Misma marca que el login, centrada bajo la fila de versión.
    final estiloMarca = TextStyle(
      fontSize: 13,
      color: colorScheme.onSurface.withValues(alpha: 0.7),
    );

    return SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Versión',
                style: TextStyle(fontSize: 16, color: colorScheme.onSurface),
              ),
              Text(
                AppConstants.appVersion,
                style: TextStyle(fontSize: 16, color: colorScheme.onSurface),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const UpdateControl(),
          const SizedBox(height: 16),
          const SettingsDivider(),
          const SizedBox(height: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppConstants.universidad,
                style: estiloMarca,
                textAlign: TextAlign.center,
              ),
              Text(
                AppConstants.copyright,
                style: estiloMarca,
                textAlign: TextAlign.center,
              ),
              Text(
                AppConstants.desarrolladoPor,
                style: estiloMarca,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
