import 'package:dio/dio.dart';

import '../entities/tarjeta.dart';

/// Progreso de la descarga de tarjetas, por páginas.
///
/// Se define en dominio para no duplicar la firma entre datasource, repositorio
/// y provider. `paginaActual` es 1-based.
typedef TarjetaSyncProgressCallback =
    void Function({
      required int paginaActual,
      required int totalPaginas,
      required int recibidos,
    });

class TarjetaSyncResult {
  final List<Tarjeta> tarjetas;

  /// `count` del servidor. Solo diagnóstico: lo que ve el operador y lo que
  /// resuelve el escaneo es siempre `tarjetas.length`.
  final int totalCount;
  final int totalPages;
  final DateTime syncedAt;

  TarjetaSyncResult({
    required this.tarjetas,
    required this.totalCount,
    required this.totalPages,
    required this.syncedAt,
  });
}

abstract class TarjetaRepository {
  /// Solo memoria → disco: nunca red. La descarga es exclusivamente manual
  /// (botón Sincronizar → [syncTarjetas]).
  Future<List<Tarjeta>> getAllTarjetas({bool forceRefresh = false});

  Future<TarjetaSyncResult> syncTarjetas({
    TarjetaSyncProgressCallback? onProgress,
    CancelToken? cancelToken,
  });

  /// Tarjeta por código de barras (sin distinguir mayúsculas).
  Future<Tarjeta?> findByCodigo(String codigo);

  Future<bool> hasCache();

  /// Descarta las tarjetas retenidas en memoria sin borrar la caché en disco,
  /// para que no queden visibles tras un cambio de usuario.
  Future<void> clearSession();
}
