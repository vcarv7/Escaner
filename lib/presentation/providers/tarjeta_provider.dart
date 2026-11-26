import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../data/datasources/tarjeta_api_datasource.dart';
import '../../data/repositories/tarjeta_repository_impl.dart';
import '../../data/services/api_client.dart';
import '../../data/services/tarjeta_cache_service.dart';
import '../../domain/entities/persona.dart';
import '../../domain/entities/tarjeta.dart';
import '../../domain/repositories/tarjeta_repository.dart';

/// Estado del catálogo local de tarjetas. Igual que el de personas: la UI
/// distingue "todavía no sé" de "no hay" de "falló".
enum TarjetaListStatus { cargando, lista, vacia, error }

/// Catálogo de tarjetas de alimentación.
///
/// Es un catálogo APARTE del de personas: se descarga en la misma acción de
/// sincronización, pero con su propio archivo en disco, su propio progreso y
/// su propio error. Si la descarga de tarjetas falla, las personas ya bajadas
/// siguen sirviendo para escanear.
class TarjetaProvider extends ChangeNotifier {
  final TarjetaRepository _repository;
  final TarjetaCacheService _cacheService;

  List<Tarjeta> _tarjetas = [];

  /// Índice por código de barras, en minúsculas. Es lo que consulta el escaneo
  /// cuando llega un código (síncrono: el operador no espera a nadie).
  Map<String, Tarjeta> _porCodigo = {};

  bool _isLoading = false;
  bool _isSyncing = false;
  bool _isCancelling = false;
  bool _syncWasCancelled = false;
  String? _error;
  DateTime? _lastSync;
  int _totalCount = 0;
  TarjetaListStatus _status = TarjetaListStatus.cargando;

  // Progreso de la descarga en curso. `syncProgress == null` significa
  // "conectando" (página 1 aún sin responder).
  double? _syncProgress;
  int _syncPaginaActual = 0;
  int _syncTotalPaginas = 0;
  int _syncRecibidos = 0;
  CancelToken? _syncCancelToken;

  List<Tarjeta> get tarjetas => List.unmodifiable(_tarjetas);
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  bool get isCancelling => _isCancelling;
  bool get syncWasCancelled => _syncWasCancelled;
  String? get error => _error;
  DateTime? get lastSync => _lastSync;
  int get totalCount => _totalCount;
  bool get hasTarjetas => _tarjetas.isNotEmpty;
  TarjetaListStatus get status => _status;
  double? get syncProgress => _syncProgress;
  int get syncPaginaActual => _syncPaginaActual;
  int get syncTotalPaginas => _syncTotalPaginas;
  int get syncRecibidos => _syncRecibidos;

  TarjetaProvider({
    TarjetaRepository? repository,
    TarjetaCacheService? cacheService,
  }) : _repository =
           repository ??
           TarjetaRepositoryImpl(
             TarjetaApiDatasource(ApiClient()),
             TarjetaCacheService(),
           ),
       _cacheService = cacheService ?? TarjetaCacheService();

  Future<void> init() async {
    if (_tarjetas.isNotEmpty) return;
    await loadFromCache();
  }

  Future<void> loadFromCache() async {
    _isLoading = true;
    _error = null;
    _status = TarjetaListStatus.cargando;
    notifyListeners();

    try {
      _tarjetas = await _repository.getAllTarjetas();
      _construirIndices(_tarjetas);
      _totalCount = _tarjetas.length;
      if (await _repository.hasCache()) {
        final meta = await _cacheService.loadMeta();
        _lastSync = meta?.lastSync;
      }
      _status = _tarjetas.isNotEmpty
          ? TarjetaListStatus.lista
          : TarjetaListStatus.vacia;
    } on AppException catch (e) {
      _error = e.message;
      _status = TarjetaListStatus.error;
    } catch (e) {
      _error = 'Error: $e';
      _status = TarjetaListStatus.error;
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Descarga el catálogo. Devuelve false ante cualquier fallo, pero NO deja
  /// el catálogo anterior vacío: lo que ya estaba en disco sigue sirviendo.
  Future<bool> syncTarjetas() async {
    if (_isSyncing) return false;

    _isSyncing = true;
    _isCancelling = false;
    _syncWasCancelled = false;
    _error = null;
    _syncProgress = null;
    _syncPaginaActual = 0;
    _syncTotalPaginas = 0;
    _syncRecibidos = 0;
    _syncCancelToken = CancelToken();
    notifyListeners();

    try {
      final result = await _repository.syncTarjetas(
        cancelToken: _syncCancelToken,
        onProgress:
            ({
              required int paginaActual,
              required int totalPaginas,
              required int recibidos,
            }) {
              _syncPaginaActual = paginaActual;
              _syncTotalPaginas = totalPaginas;
              _syncRecibidos = recibidos;
              _syncProgress = totalPaginas > 0
                  ? (paginaActual / totalPaginas).clamp(0.0, 1.0)
                  : null;
              notifyListeners();
            },
      );

      _tarjetas = result.tarjetas;
      _construirIndices(_tarjetas);
      _totalCount = result.tarjetas.length;
      _lastSync = result.syncedAt;
      _status = _tarjetas.isNotEmpty
          ? TarjetaListStatus.lista
          : TarjetaListStatus.vacia;
      return true;
    } on AppException catch (e) {
      if (e.type == AppErrorType.requestCancelled) {
        _error = null;
        _syncWasCancelled = true;
        return false;
      }
      _error = e.message;
      _status = _tarjetas.isNotEmpty
          ? TarjetaListStatus.lista
          : TarjetaListStatus.error;
      return false;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        _error = null;
        _syncWasCancelled = true;
        return false;
      }
      _error = 'Sin conexión. Verifica tu red.';
      return false;
    } on TimeoutException {
      _error = 'Tiempo de espera agotado. Verifica tu conexión.';
      return false;
    } catch (e) {
      _error = 'Error: $e';
      return false;
    } finally {
      _syncCancelToken = null;
      _isSyncing = false;
      _isCancelling = false;
      notifyListeners();
    }
  }

  /// Cancela la descarga en curso. El catálogo previo se conserva intacto.
  Future<void> cancelSync() async {
    if (!_isSyncing || _isCancelling) return;
    _isCancelling = true;
    notifyListeners();
    try {
      _syncCancelToken?.cancel('Usuario canceló la sincronización');
    } catch (_) {
      // Cancelar dos veces o con el token ya liberado no es error.
    }
  }

  /// Cierra la sesión sin borrar la caché en disco: el escaneo debe seguir
  /// funcionando sin conexión aunque el operador cierre sesión.
  Future<void> clearSession() async {
    try {
      _syncCancelToken?.cancel('Sesión cerrada');
    } catch (_) {}
    _syncCancelToken = null;
    _error = null;
    _isLoading = false;
    _isSyncing = false;
    _isCancelling = false;
    _syncWasCancelled = false;
    _syncProgress = null;
    _syncPaginaActual = 0;
    _syncTotalPaginas = 0;
    _syncRecibidos = 0;
    notifyListeners();
    await _repository.clearSession();
  }

  /// Tarjeta por código de barras. Síncrono contra el índice en memoria: el
  /// escaneo no puede esperar a una lectura de disco.
  Tarjeta? findByCodigo(String codigo) {
    final clave = codigo.trim().toLowerCase();
    if (clave.isEmpty) return null;
    return _porCodigo[clave];
  }

  /// Tarjeta escaneada, ya cruzada con la persona dueña.
  ///
  /// El cruce se intenta por id y, si falla, por CI: el id de una tarjeta de
  /// `torpedo` no existe en el catálogo de personas (son tablas distintas), así
  /// que la CI es el único puente real. Devuelve null si el código no es de
  /// ninguna tarjeta del catálogo.
  TarjetaEscaneada? resolver(
    String codigo, {
    Persona? Function(String personaId)? personaPorId,
    Persona? Function(String ci)? personaPorCi,
  }) {
    final tarjeta = findByCodigo(codigo);
    if (tarjeta == null) return null;

    Persona? persona;
    final id = tarjeta.personaAsignadaId.trim();
    if (id.isNotEmpty) persona = personaPorId?.call(id);

    final ci = tarjeta.personaAsignadaCi?.trim() ?? '';
    if (persona == null && ci.isNotEmpty) {
      persona = personaPorCi?.call(ci);
    }

    return TarjetaEscaneada(tarjeta: tarjeta, persona: persona);
  }

  void _construirIndices(List<Tarjeta> tarjetas) {
    _porCodigo = {};
    for (final tarjeta in tarjetas) {
      final codigo = tarjeta.codigo.trim().toLowerCase();
      if (codigo.isNotEmpty) _porCodigo[codigo] = tarjeta;
    }
  }
}
