import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../data/services/app_update_service.dart';

/// Vigila el servidor de actualizaciones y expone si hay una versión nueva.
///
/// Consulta al abrir la app y al volver desde segundo plano, con un mínimo de
/// [intervaloMinimo] entre intentos. Los errores son silenciosos: si no hay
/// red o el servidor no responde, el operador no ve ningún aviso.
///
/// El resultado también se comparte con `UpdateControl` para que el banner y
/// la búsqueda manual no se contradigan.
class UpdateMonitor extends ChangeNotifier with WidgetsBindingObserver {
  UpdateMonitor({
    AppUpdateService? service,
    DateTime Function()? now,
    this.intervaloMinimo = const Duration(minutes: 5),
  }) : _service = service ?? AppUpdateService(),
       _now = now ?? DateTime.now;

  final AppUpdateService _service;
  final DateTime Function() _now;
  final Duration intervaloMinimo;

  UpdateCheck? _ultimaConsulta;
  DateTime? _ultimoIntento;
  int? _versionSilenciada;
  bool _chequeando = false;
  bool _iniciado = false;
  bool _disposed = false;
  int _solicitudesVer = 0;

  /// Último resultado obtenido, automático o manual. Puede estar al día.
  UpdateCheck? get ultimaConsulta => _ultimaConsulta;

  /// true mientras hay una consulta en curso.
  bool get chequeando => _chequeando;

  /// Contador que `HomePage` observa para abrir Configuración → Actualización.
  int get solicitudesVer => _solicitudesVer;

  /// Actualización que debe mostrar el banner.
  ///
  /// null si no hay versión nueva, si el operador la descartó o si ya se está
  /// descargando/instalando.
  UpdateCheck? get actualizacionDisponible {
    final check = _ultimaConsulta;
    if (check == null || !check.available) return null;
    if (_versionSilenciada == check.versionCode) return null;
    return check;
  }

  /// Registra el observer y lanza la primera consulta tras el primer frame.
  ///
  /// Es idempotente: llamarlo dos veces no duplica chequeos ni observers.
  void start() {
    if (_iniciado || _disposed) return;
    _iniciado = true;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed) return;
      unawaited(revisar());
    });
  }

  /// Consulta el servidor. Nunca lanza: un fallo se ignora en silencio.
  Future<void> revisar() async {
    if (_chequeando || _disposed) return;
    _chequeando = true;
    _ultimoIntento = _now();
    _notificar();
    try {
      final check = await _service.check();
      if (_disposed) return;
      _ultimaConsulta = check;
      // Si el servidor publicó una versión distinta a la silenciada, el
      // banner vuelve a mostrarse (mismo comportamiento que el descarte).
      if (!check.available && _versionSilenciada != null) {
        _versionSilenciada = null;
      }
    } catch (_) {
      // Sin red, timeout o manifiesto inválido: se reintenta al reanudar.
    } finally {
      _chequeando = false;
      _notificar();
    }
  }

  /// Comparte el resultado de una búsqueda manual hecha desde Ajustes.
  void registrar(UpdateCheck check) {
    if (_disposed) return;
    _ultimaConsulta = check;
    _ultimoIntento = _now();
    if (!check.available) _versionSilenciada = null;
    _notificar();
  }

  /// Oculta el banner para la versión actual durante esta sesión.
  void descartar() {
    final check = actualizacionDisponible;
    if (check == null) return;
    _versionSilenciada = check.versionCode;
    _notificar();
  }

  /// Oculta el banner mientras se descarga o instala la versión actual.
  void silenciarActual() {
    final check = _ultimaConsulta;
    if (check == null) return;
    _versionSilenciada = check.versionCode;
    _notificar();
  }

  /// Pide a `HomePage` que abra la sección de actualización.
  void solicitarVerActualizacion() {
    if (_disposed) return;
    _solicitudesVer++;
    _notificar();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || _disposed) return;
    final ultimo = _ultimoIntento;
    if (ultimo != null && _now().difference(ultimo) < intervaloMinimo) return;
    unawaited(revisar());
  }

  @override
  void dispose() {
    _disposed = true;
    if (_iniciado) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _notificar() {
    if (_disposed) return;
    notifyListeners();
  }
}
