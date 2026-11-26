import 'package:dio/dio.dart';

import '../../domain/entities/tarjeta.dart';
import '../../domain/repositories/tarjeta_repository.dart';
import '../datasources/tarjeta_api_datasource.dart';
import '../services/tarjeta_cache_service.dart';

class TarjetaRepositoryImpl implements TarjetaRepository {
  final TarjetaApiDatasource _apiDatasource;
  final TarjetaCacheService _cacheService;

  List<Tarjeta>? _tarjetasEnMemoria;
  Map<String, Tarjeta>? _porCodigo;

  TarjetaRepositoryImpl(this._apiDatasource, this._cacheService);

  /// Solo memoria → disco. Jamás red: la descarga es exclusivamente manual
  /// (botón Sincronizar → [syncTarjetas]). Con disco vacío devuelve `[]`.
  @override
  Future<List<Tarjeta>> getAllTarjetas({bool forceRefresh = false}) async {
    if (!forceRefresh &&
        _tarjetasEnMemoria != null &&
        _tarjetasEnMemoria!.isNotEmpty) {
      return _tarjetasEnMemoria!;
    }

    final cache = await _cacheService.loadCache();
    if (cache.isNotEmpty) {
      _tarjetasEnMemoria = cache;
      _construirIndices(cache);
      return _tarjetasEnMemoria!;
    }

    _tarjetasEnMemoria = [];
    return _tarjetasEnMemoria!;
  }

  @override
  Future<TarjetaSyncResult> syncTarjetas({
    TarjetaSyncProgressCallback? onProgress,
    CancelToken? cancelToken,
  }) async {
    final result = await _apiDatasource.syncAllTarjetas(
      onlyActive: true,
      onProgress: onProgress,
      cancelToken: cancelToken,
    );

    // El meta guarda lo real en disco, no el `count` del servidor: es lo que
    // la UI muestra y lo que el escaneo resuelve.
    await _cacheService.saveCacheWithMeta(
      result.tarjetas,
      TarjetaSyncMeta(
        lastSync: result.syncedAt,
        totalCount: result.tarjetas.length,
      ),
    );

    _tarjetasEnMemoria = result.tarjetas;
    _construirIndices(result.tarjetas);

    return result;
  }

  @override
  Future<Tarjeta?> findByCodigo(String codigo) async {
    await _asegurarCargado();
    return _porCodigo?[codigo.trim().toLowerCase()];
  }

  @override
  Future<bool> hasCache() async {
    if (_tarjetasEnMemoria != null && _tarjetasEnMemoria!.isNotEmpty) {
      return true;
    }
    final cache = await _cacheService.loadCache();
    return cache.isNotEmpty;
  }

  @override
  Future<void> clearSession() async {
    _tarjetasEnMemoria = null;
    _porCodigo = null;
  }

  Future<void> _asegurarCargado() async {
    if (_tarjetasEnMemoria == null || _tarjetasEnMemoria!.isEmpty) {
      await getAllTarjetas();
    }
  }

  void _construirIndices(List<Tarjeta> tarjetas) {
    _porCodigo = {};
    for (final tarjeta in tarjetas) {
      final codigo = tarjeta.codigo.trim().toLowerCase();
      if (codigo.isNotEmpty) _porCodigo![codigo] = tarjeta;
    }
  }
}
