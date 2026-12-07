import 'package:material_ui/material_ui.dart';

import '../../../core/theme/settings_theme.dart';
import '../../../data/services/app_update_service.dart';

/// Aviso compacto de versión nueva.
///
/// Lo muestra `UpdateBannerHost` sobre todas las rutas; por eso incluye el
/// relleno de la barra de estado. Sin actualización no ocupa espacio.
class UpdateBanner extends StatelessWidget {
  final UpdateCheck? check;
  final VoidCallback onVer;
  final VoidCallback onDescartar;

  const UpdateBanner({
    super.key,
    required this.check,
    required this.onVer,
    required this.onDescartar,
  });

  @override
  Widget build(BuildContext context) {
    final update = check;
    if (update == null) return const SizedBox.shrink();

    return Material(
      key: const ValueKey('update_banner'),
      color: SettingsTheme.brandSoft,
      child: SafeArea(
        bottom: false,
        child: InkWell(
          onTap: onVer,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
            child: Row(
              children: [
                const Icon(
                  Icons.system_update_alt_rounded,
                  size: 20,
                  color: SettingsTheme.brand,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Nueva versión ${update.manifest.versionName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: SettingsTheme.title,
                    ),
                  ),
                ),
                TextButton(
                  key: const ValueKey('update_banner_ver'),
                  onPressed: onVer,
                  style: TextButton.styleFrom(
                    foregroundColor: SettingsTheme.brand,
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: const Text('Ver'),
                ),
                Semantics(
                  label: 'Descartar aviso de actualización',
                  button: true,
                  child: IconButton(
                    key: const ValueKey('update_banner_descartar'),
                    onPressed: onDescartar,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: SettingsTheme.body,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
