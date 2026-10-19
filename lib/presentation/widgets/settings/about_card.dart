import 'package:flutter/material.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/services/app_update_service.dart';
import 'settings_card.dart';
import 'update_control.dart';

/// Tarjeta ACERCA DE: versión instalada (con su versionCode), actualización de
/// la app y marca institucional.
class AboutCard extends StatefulWidget {
  /// Servicio inyectable en tests; por defecto, el real. Se comparte con el
  /// control de actualización.
  final AppUpdateService? service;

  const AboutCard({super.key, this.service});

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
    final colorScheme = Theme.of(context).colorScheme;

    // Misma marca que el login, centrada bajo la fila de versión.
    final estiloMarca = TextStyle(
      fontSize: 13,
      color: colorScheme.onSurface.withValues(alpha: 0.7),
    );

    final version = _versionCode == null
        ? AppConstants.appVersion
        : '${AppConstants.appVersion} · código $_versionCode';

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
                version,
                style: TextStyle(fontSize: 16, color: colorScheme.onSurface),
              ),
            ],
          ),
          const SizedBox(height: 12),
          UpdateControl(service: widget.service),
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
