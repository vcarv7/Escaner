import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/settings_theme.dart';
import '../../../data/services/app_update_service.dart';
import '../../providers/update_monitor.dart';
import 'settings_card.dart';
import 'update_control.dart';

/// Tarjeta ACERCA DE: versión instalada (con su versionCode), actualización de
/// la app y marca institucional.
class AboutCard extends StatefulWidget {
  /// Servicio inyectable en tests; por defecto, el real. Se comparte con el
  /// control de actualización.
  final AppUpdateService? service;

  /// Monitor global; si existe, comparte el chequeo automático con la tarjeta.
  final UpdateMonitor? updateMonitor;

  const AboutCard({super.key, this.service, this.updateMonitor});

  @override
  State<AboutCard> createState() => _AboutCardState();
}

class _AboutCardState extends State<AboutCard> {
  late final AppUpdateService _service = widget.service ?? AppUpdateService();
  String? _versionCode;

  @override
  void initState() {
    super.initState();
    _loadVersionCode();
  }

  /// El versionCode lo reporta Android (PackageManager). Si el canal no está
  /// disponible (tests), la fila queda solo con el nombre.
  Future<void> _loadVersionCode() async {
    try {
      final installed = await _service.installedVersion();
      if (!mounted) return;
      setState(() => _versionCode = '${installed.versionCode}');
    } catch (_) {
      // Sin canal nativo: se omite el código.
    }
  }

  @override
  Widget build(BuildContext context) {
    final version = _versionCode == null
        ? AppConstants.appVersion
        : '${AppConstants.appVersion} ($_versionCode)';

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
          UpdateControl(
            service: widget.service,
            monitor: widget.updateMonitor,
          ),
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
