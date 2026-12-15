import 'dart:async';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/theme/settings_theme.dart';
import '../../../data/services/app_update_service.dart';
import '../../providers/update_monitor.dart';
import 'settings_progress_bar.dart';

/// Control de actualización de la app, dentro de la tarjeta ACERCA DE.
///
/// Comparte con `UpdateMonitor` el chequeo automático: si ya hay una versión
/// nueva, arranca ofreciendo "Actualizar ahora". La búsqueda manual sigue
/// disponible con "Buscar actualización"; durante la descarga el botón
/// desaparece y queda el progreso con "Cancelar" (la descarga aborta y vuelve
/// a ofrecerse).
class UpdateControl extends StatefulWidget {
  /// Servicio inyectable en tests; por defecto, el real.
  final AppUpdateService? service;

  /// Monitor global que comparte el resultado del chequeo automático.
  final UpdateMonitor? monitor;

  const UpdateControl({super.key, this.service, this.monitor});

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

    // Si el chequeo automático ya encontró una versión, la tarjeta arranca
    // mostrando "Actualizar ahora" sin repetir la consulta.
    final check = widget.monitor?.ultimaConsulta;
    if (check != null && check.available) {
      _lastCheck = check;
      _phase = _Phase.available;
    }
    widget.monitor?.addListener(_onMonitorChanged);
  }

  /// Aplica un resultado automático nuevo mientras la tarjeta está en reposo.
  /// No pisa un chequeo, una descarga ni un error visibles para el operador.
  void _onMonitorChanged() {
    if (!mounted) return;
    final check = widget.monitor?.ultimaConsulta;
    if (check == null || !check.available) return;
    if (_phase != _Phase.idle && _phase != _Phase.upToDate) return;
    setState(() {
      _lastCheck = check;
      _phase = _Phase.available;
      _message = '';
    });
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
      widget.monitor?.registrar(result);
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
    // El banner global no debe seguir ofreciendo la misma versión mientras
    // la descarga está en curso.
    widget.monitor?.silenciarActual();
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
        _message = '';
      });
      final opened = await _service.installApk(path);
      if (!mounted) return;
      if (!opened) {
        setState(() {
          _message =
              'Permite instalar apps desconocidas para SIGA y pulsa '
              'Instalar de nuevo.';
        });
      }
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
      final opened = await _service.installApk(path);
      if (!mounted) return;
      setState(() {
        _message = opened
            ? ''
            : 'Permite instalar apps desconocidas para SIGA y pulsa '
                  'Instalar de nuevo.';
      });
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
    widget.monitor?.removeListener(_onMonitorChanged);
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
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

  /// Título tenue de la sección y acceso al servidor de actualizaciones.
  ///
  /// El servidor se edita a mano por ahora; por eso el «(beta)» queda visible
  /// junto al icono incluso con el panel cerrado.
  Widget _buildHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text('ACTUALIZACIÓN', style: SettingsTheme.sectionLabel),
        ),
        const Text(
          '(beta)',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: SettingsTheme.muted,
          ),
        ),
        const SizedBox(width: 2),
        IconButton(
          key: const ValueKey('settings_update_advanced_button'),
          onPressed: _toggleAdvanced,
          tooltip: 'Servidor de actualizaciones (beta)',
          visualDensity: VisualDensity.compact,
          icon: Badge(
            key: const ValueKey('settings_update_custom_badge'),
            isLabelVisible: _isCustom,
            smallSize: 6,
            backgroundColor: SettingsTheme.brand,
            child: const Icon(
              Icons.tune_rounded,
              size: 20,
              color: SettingsTheme.body,
            ),
          ),
        ),
      ],
    );
  }

  /// Panel colapsado: URL del servidor, validación y restablecer.
  ///
  /// La edición manual de la IP es la parte beta: en producción se
  /// reemplazará por un DNS fijo.
  Widget _buildAdvancedPanel(ColorScheme colorScheme) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SettingsTheme.panel,
        borderRadius: BorderRadius.circular(SettingsTheme.radiusPanel),
        border: Border.all(color: SettingsTheme.panelBorder),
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
              labelText: 'Servidor de actualizaciones (beta)',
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
          const Text(
            'Se guarda al buscar actualización.',
            style: SettingsTheme.meta,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const ValueKey('settings_update_reset_button'),
              onPressed: _reset,
              style: TextButton.styleFrom(foregroundColor: SettingsTheme.brand),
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
          Center(
            child: ConstrainedBox(
              // El mock usa 210 dp; con la escala 1.18 de la app el texto
              // necesita un poco más de aire para no desbordar.
              constraints: const BoxConstraints(maxWidth: 240),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const ValueKey('settings_update_check_button'),
                  onPressed: _check,
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: const Text('Buscar actualización'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SettingsTheme.brand,
                    side: const BorderSide(color: SettingsTheme.brand),
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    textStyle: SettingsTheme.updateButton,
                    shape: const StadiumBorder(),
                  ),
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
          // Solo el nombre de la nueva versión: sin notas ni commit messages.
          // El versionCode no se muestra para no confundir con el salto 5126.
          Text(
            'Nueva versión: ${check.manifest.versionName}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: SettingsTheme.title,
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
        return [
          Semantics(
            label: 'Progreso de actualización',
            value: value == null
                ? 'Descargando la actualización'
                : 'Descargando la actualización, '
                      '${(value * 100).toStringAsFixed(0)}%',
            child: SettingsProgressBar(
              value: value,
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
              style: SettingsTheme.meta,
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
          child: Text(text, style: SettingsTheme.meta.copyWith(color: color)),
        ),
      ],
    );
  }
}
