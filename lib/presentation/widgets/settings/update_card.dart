import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../data/services/app_update_service.dart';
import 'settings_card.dart';

/// Tarjeta ACTUALIZACIÓN: servidor, chequeo manual, descarga e instalación.
///
/// Fase de prueba: el servidor es una PC de la red interna; la URL queda
/// editable porque su IP cambia por DHCP. Nada es automático: la app solo
/// consulta cuando el operador toca "Buscar actualización".
class UpdateCard extends StatefulWidget {
  const UpdateCard({super.key});

  @override
  State<UpdateCard> createState() => _UpdateCardState();
}

enum _Phase { idle, checking, upToDate, available, downloading, ready, error }

class _UpdateCardState extends State<UpdateCard> {
  final AppUpdateService _service = AppUpdateService();
  final TextEditingController _urlController =
      TextEditingController(text: AppUpdateService.defaultBaseUrl);

  _Phase _phase = _Phase.idle;
  String _message = '';
  String _installedLabel = '';
  UpdateCheck? _lastCheck;
  String? _apkPath;
  double? _progress;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    // Todo el bloque es tolerante a fallos: en tests de widget no existen los
    // plugins (SharedPreferences/canal nativo) y sin esto la página explota.
    try {
      final baseUrl = await _service.getBaseUrl();
      if (!mounted) return;
      _urlController.text = baseUrl;
      final installed = await _service.installedVersion();
      if (!mounted) return;
      setState(() {
        _installedLabel =
            'Versión instalada: ${installed.versionName} (${installed.versionCode})';
      });
    } catch (_) {
      // Se mantiene la URL por defecto del campo.
    }
  }

  Future<void> _check() async {
    await _service.setBaseUrl(_urlController.text);
    setState(() {
      _phase = _Phase.checking;
      _message = '';
      _apkPath = null;
    });
    try {
      final result = await _service.check();
      if (!mounted) return;
      setState(() {
        _lastCheck = result;
        if (result.available) {
          _phase = _Phase.available;
        } else {
          _phase = _Phase.upToDate;
          _message = 'Ya tienes la última versión.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.error;
        _message = _friendlyError(e);
      });
    }
  }

  Future<void> _downloadAndInstall() async {
    final check = _lastCheck;
    if (check == null) return;
    setState(() {
      _phase = _Phase.downloading;
      _progress = null;
      _message = '';
    });
    try {
      final path = await _service.downloadApk(
        check.apkUrl,
        onProgress: (received, total) {
          if (!mounted || total <= 0) return;
          setState(() => _progress = received / total);
        },
      );
      if (!mounted) return;
      setState(() {
        _apkPath = path;
        _phase = _Phase.ready;
      });
      await _service.installApk(path);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.error;
        _message = _friendlyError(e);
      });
    }
  }

  Future<void> _installAgain() async {
    final path = _apkPath;
    if (path == null) return;
    try {
      await _service.installApk(path);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.error;
        _message = _friendlyError(e);
      });
    }
  }

  String _friendlyError(Object e) {
    if (e is DioException) {
      return 'No se pudo conectar con el servidor de actualizaciones. '
          'Verifica la URL y que la PC esté encendida.';
    }
    if (e is FormatException) {
      return e.message;
    }
    return 'Error inesperado: $e';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Actualización',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('settings_update_url_field'),
            controller: _urlController,
            decoration: InputDecoration(
              labelText: 'Servidor de actualizaciones',
              hintText: AppUpdateService.defaultBaseUrl,
              prefixIcon: const Icon(Icons.dns_outlined),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              isDense: true,
            ),
            keyboardType: TextInputType.url,
          ),
          if (_installedLabel.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _installedLabel,
              style: TextStyle(
                fontSize: 13,
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
          const SizedBox(height: 12),
          ..._buildBody(colorScheme),
        ],
      ),
    );
  }

  List<Widget> _buildBody(ColorScheme colorScheme) {
    switch (_phase) {
      case _Phase.idle:
      case _Phase.upToDate:
      case _Phase.error:
        return [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('settings_update_check_button'),
              onPressed: _check,
              icon: const Icon(Icons.system_update_alt_rounded),
              label: const Text('Buscar actualización'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          if (_phase == _Phase.upToDate) ...[
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.check_circle_outline,
              color: colorScheme.primary,
              text: _message,
            ),
          ],
          if (_phase == _Phase.error) ...[
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.error_outline,
              color: colorScheme.error,
              text: _message,
            ),
          ],
        ];
      case _Phase.checking:
        return const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Center(child: CircularProgressIndicator()),
          ),
        ];
      case _Phase.available:
        final check = _lastCheck!;
        return [
          Text(
            'Nueva versión disponible: ${check.manifest.versionName} '
            '(${check.manifest.versionCode})',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          if (check.manifest.notes.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              check.manifest.notes,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const ValueKey('settings_update_download_button'),
              onPressed: _downloadAndInstall,
              icon: const Icon(Icons.download_rounded),
              label: const Text('Actualizar ahora'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ];
      case _Phase.downloading:
        final value = _progress;
        return [
          LinearProgressIndicator(
            value: value,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 8),
          Text(
            value == null
                ? 'Descargando…'
                : 'Descargando… ${(value * 100).toStringAsFixed(0)}%',
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ];
      case _Phase.ready:
        return [
          _InfoRow(
            icon: Icons.download_done_rounded,
            color: colorScheme.primary,
            text:
                'APK descargada. Confirma la instalación en el aviso de Android.',
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const ValueKey('settings_update_install_button'),
              onPressed: _installAgain,
              icon: const Icon(Icons.android),
              label: const Text('Instalar'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ];
    }
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _InfoRow({required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: TextStyle(fontSize: 13, color: color)),
        ),
      ],
    );
  }
}
