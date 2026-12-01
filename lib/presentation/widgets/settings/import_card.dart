import 'package:material_ui/material_ui.dart';

import '../../../core/theme/settings_theme.dart';
import '../common/akar_icon.dart';
import 'settings_card.dart';

/// Tarjeta ACCESOS: importa la lista de accesos exportada por otro operador.
///
/// La acción real vive en `importar_solapines.dart`; este widget solo la
/// presenta y permite inyectar el callback en tests.
class ImportCard extends StatelessWidget {
  final VoidCallback onImportar;

  const ImportCard({super.key, required this.onImportar});

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: SettingsTheme.brandSoft,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: AkarIcon(
                    nombre: 'download',
                    tamano: 18,
                    color: SettingsTheme.brand,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Importar lista de accesos',
                  style: SettingsTheme.cardTitle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Unificá los accesos exportados por otro operador desde un '
            'Excel. Los vas a ver en Reporte.',
            style: SettingsTheme.meta,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('settings_importar'),
              onPressed: onImportar,
              icon: const AkarIcon(
                nombre: 'download',
                tamano: 18,
                color: SettingsTheme.brand,
              ),
              label: const Text('Elegir archivo'),
              style: OutlinedButton.styleFrom(
                foregroundColor: SettingsTheme.brand,
                minimumSize: const Size.fromHeight(44),
                side: const BorderSide(color: SettingsTheme.brandBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    SettingsTheme.radiusPanel,
                  ),
                ),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
