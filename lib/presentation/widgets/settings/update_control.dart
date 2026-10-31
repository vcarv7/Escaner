import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../data/services/app_update_service.dart';
import '../common/siga_progress_bar.dart';

/// Control de actualización de la app, dentro de la tarjeta ACERCA DE.
///
/// Manual: consulta al tocar "Buscar actualización". Si hay una versión nueva,
/// ofrece "Actualizar ahora"; durante la descarga el botón desaparece y queda
/// el progreso con "Cancelar" (la descarga aborta y vuelve a ofrecerse).
class UpdateControl extends StatefulWidget {
  /// Servicio inyectable en tests; por defecto, el real.
  final AppUpdateService? service;

  const UpdateControl({super.key, this.service});

  @override
  State<UpdateControl> createState() => _UpdateControlState();
}

enum _Phase { idle, checking, upToDate, available, downloading, ready, error }

class _UpdateControlState extends State<UpdateControl> {
  late final AppUpdateService _service = widget.service ?? AppUpdateService();
  late final TextEditingController _urlController;

  _Phase _phase = _Phase.idle;
  String _message = '';
  UpdateCheck? _lastCheck;
  String? _apkPath;
  double? _progress;
  CancelToken? _cancelToken;

  /// Panel del servidor: colapsado por defecto y sin persistir, para que el
  /// operador normal solo vea el botón de siempre.
  bool _advancedOpen = false;

  /// true cuando la URL guardada difiere de la oficial (punto en el icono).
  bool _isCustom = false;
  String? _urlError;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: AppUpdateService.serverBaseUrl,
    );
    _loadBaseUrl();
  }

  /// Lee la URL efectiva del teléfono. Tolerante a fallos: en tests no hay
  /// prefs y el campo se queda con la constante.
  Future<void> _loadBaseUrl() async {
    try {
      final base = await _service.getBaseUrl();
      final custom = await _service.isCustomBaseUrl();
      if (!mounted) return;
      setState(() {
        _urlController.text = base;
        _isCustom = custom;
      });
    } catch (_) {
      // Se mantiene el valor por defecto.
    }
  }

  void _toggleAdvanced() {
    setState(() {
      _advancedOpen = !_advancedOpen;
      _urlError = null;
    });
    // Al cerrar se descarta lo tecleado y se vuelve a la URL efectiva.
    if (!_advancedOpen) _loadBaseUrl();
  }

  Future<void> _reset() async {
    setState(() {
      _urlController.text = AppUpdateService.serverBaseUrl;
      _isCustom = false;
      _urlError = null;
    });
    unawaited(_clearSavedBaseUrl());
  }

  /// El guardado nunca bloquea la consulta: si las preferencias fallan, la
  /// búsqueda sigue con la URL tecleada.
  Future<void> _persistBaseUrl(String value) async {
    try {
      await _service.setBaseUrl(value);
    } catch (_) {
      // Sin preferencias se usa el valor compilado.
    }
  }

  Future<void> _clearSavedBaseUrl() async {
    try {
      await _service.clearBaseUrl();
    } catch (_) {
      // Sin preferencias no hay nada que borrar.
    }
  }

  Future<void> _check() async {
    final error = AppUpdateService.validateBaseUrl(_urlController.text);
    if (error != null) {
      setState(() => _urlError = error);
      return;
    }

    final base = AppUpdateService.normalizeBaseUrl(_urlController.text);
    final oficial = AppUpdateService.normalizeBaseUrl(
      AppUpdateService.serverBaseUrl,
    );
    setState(() {
      _phase = _Phase.checking;
      _message = '';
      _apkPath = null;
      _urlError = null;
      _isCustom = base != oficial;
    });
    unawaited(_persistBaseUrl(base));
    try {
      final result = await _service.check(baseUrl: base);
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
    final cancelToken = CancelToken();
    setState(() {
      _phase = _Phase.downloading;
      _progress = null;
      _message = '';
      _cancelToken = cancelToken;
    });
    try {
      final path = await _service.downloadApk(
        check.apkUrl,
        cancelToken: cancelToken,
        onProgress: (received, total) {
          if (!mounted || total <= 0) return;
          setState(() => _progress = received / total);
        },
      );
      if (!mounted) return;
      setState(() {
        _apkPath = path;
        _phase = _Phase.ready;
        _cancelToken = null;
      });
      await _service.installApk(path);
    } on DioException catch (e) {
      if (!mounted) return;
      if (CancelToken.isCancel(e)) {
        setState(() {
          _phase = _Phase.available;
          _message = 'Descarga cancelada.';
          _cancelToken = null;
        });
        return;
      }
      setState(() {
        _phase = _Phase.error;
        _message = _friendlyError(e);
        _cancelToken = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.error;
        _message = _friendlyError(e);
        _cancelToken = null;
      });
    }
  }

  void _cancelDownload() {
    _cancelToken?.cancel('cancelada por el operador');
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
      return 'No se pudo conectar con el servidor';
    }
    if (e is FormatException) {
      return e.message;
    }
    return 'Error inesperado: $e';
  }

  @override
  void dispose() {
    // Si la pantalla se va a mitad de descarga, se corta el pedido.
    _cancelToken?.cancel('control desmontado');
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(colorScheme),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.topCenter,
          child: _advancedOpen
              ? _buildAdvancedPanel(colorScheme)
              : const SizedBox(width: double.infinity, height: 0),
        ),
        ..._buildBody(colorScheme),
      ],
    );
  }

  /// Título tenue de la sección con el botón que revela el servidor.
  Widget _buildHeader(ColorScheme colorScheme) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'ACTUALIZACIÓN',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
              color: colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ),
        IconButton(
          key: const ValueKey('settings_update_advanced_button'),
          onPressed: _toggleAdvanced,
          tooltip: 'Opciones avanzadas',
          visualDensity: VisualDensity.compact,
          icon: Badge(
            key: const ValueKey('settings_update_custom_badge'),
            isLabelVisible: _isCustom,
            smallSize: 6,
            backgroundColor: colorScheme.tertiary,
            child: Icon(
              Icons.tune_rounded,
              size: 20,
              color: colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
      ],
    );
  }

  /// Panel colapsado: URL del servidor, validación y restablecer.
  Widget _buildAdvancedPanel(ColorScheme colorScheme) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const ValueKey('settings_update_url_field'),
            controller: _urlController,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: 'Servidor de actualizaciones',
              errorText: _urlError,
              isDense: true,
              prefixIcon: const Icon(Icons.dns_outlined, size: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onChanged: (_) {
              if (_urlError != null) setState(() => _urlError = null);
            },
          ),
          const SizedBox(height: 4),
          Text(
            'Se guarda al buscar actualización.',
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const ValueKey('settings_update_reset_button'),
              onPressed: _reset,
              child: const Text('Restablecer'),
            ),
          ),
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
          // Solo el número de la nueva versión: sin notas ni commit messages.
          Text(
            'Nueva versión: ${check.manifest.versionName} '
            '(${check.versionCode})',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          if (_message.isNotEmpty) ...[
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.info_outline,
              color: colorScheme.primary,
              text: _message,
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
        final textStyle = TextStyle(
          fontSize: 13,
          color: colorScheme.onSurface.withValues(alpha: 0.6),
        );
        return [
          Semantics(
            label: 'Progreso de actualización',
            value: value == null
                ? 'Descargando la actualización'
                : 'Descargando la actualización, '
                      '${(value * 100).toStringAsFixed(0)}%',
            child: SigaProgressBar(
              value: value,
              color: colorScheme.primary,
              barKey: const ValueKey('settings_update_progress_bar'),
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              value == null
                  ? 'Descargando la actualización...'
                  : 'Descargando la actualización… '
                        '${(value * 100).toStringAsFixed(0)}%',
              style: textStyle,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('settings_update_cancel_button'),
              onPressed: _cancelDownload,
              icon: const Icon(Icons.close_rounded),
              label: const Text('Cancelar'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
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
