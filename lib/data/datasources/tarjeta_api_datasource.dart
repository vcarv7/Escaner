import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/constants/api_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/app_logger.dart' as app_logger;
import '../../domain/entities/tarjeta.dart';
import '../../domain/repositories/tarjeta_repository.dart';
import '../services/api_client.dart';

/// Descarga del catálogo de tarjetas de alimentación.
///
/// A diferencia de las personas, las tarjetas no llevan foto y la página pesa
/// poco, así que se piden secuencialmente siguiendo `next`: no hace falta el
/// abanico de peticiones en paralelo que usa la sincronización de personas.
class TarjetaApiDatasource {
  final ApiClient _apiClient;

  TarjetaApiDatasource(this._apiClient);

  /// Todas las tarjetas del servidor.
  ///
  /// Con [onlyActive] se pide `activo=true`, igual que las personas: una
  /// tarjeta dada de baja no se puede usar, así que no tiene por qué ocupar
  /// espacio en el teléfono.
  ///
  /// Termina cuando el servidor deja de mandar `next`, con una página vacía o
  /// al llegar a [ApiConstants.tarjetasMaxPaginas].
  Future<TarjetaSyncResult> syncAllTarjetas({
    bool onlyActive = true,
    TarjetaSyncProgressCallback? onProgress,
    CancelToken? cancelToken,
  }) async {
    final tarjetas = <Tarjeta>[];
    var pagina = 1;
    var totalCount = 0;
    var totalPaginas = 1;

    while (pagina <= ApiConstants.tarjetasMaxPaginas) {
      final data = await _cargarPagina(pagina, onlyActive, cancelToken);
      final results = data['results'] as List<dynamic>? ?? const [];

      totalCount = data['count'] as int? ?? totalCount;
      // Se calcula con lo que el servidor devolvió de verdad: si su tope de
      // página es menor que el solicitado, calcularlo con el pedido dejaría
      // páginas sin bajar.
      if (pagina == 1) {
        totalPaginas = calcularTotalPages(
          totalCount,
          results.length,
          ApiConstants.tarjetasPageSize,
        );
      }

      for (final item in results) {
        if (item is Map<String, dynamic>) {
          tarjetas.add(Tarjeta.fromMap(item));
        }
      }

      onProgress?.call(
        paginaActual: pagina,
        totalPaginas: totalPaginas,
        recibidos: tarjetas.length,
      );

      if (data['next'] == null || results.isEmpty) break;
      pagina++;
    }

    if (totalCount > 0 && tarjetas.length < totalCount) {
      app_logger.log.warning(
        'Sync de tarjetas incompleta: ${tarjetas.length} de $totalCount en '
        '$totalPaginas páginas.',
      );
    }

    return TarjetaSyncResult(
      tarjetas: tarjetas,
      totalCount: totalCount,
      totalPages: totalPaginas,
      syncedAt: DateTime.now(),
    );
  }

  /// Cuántas páginas hay según lo que el servidor devolvió en la primera.
  ///
  /// Función pura para poder testearla sin red.
  static int calcularTotalPages(
    int totalCount,
    int recibidosPrimeraPagina,
    int pageSizeSolicitado,
  ) {
    if (totalCount <= 0 || recibidosPrimeraPagina <= 0) return 1;
    // El servidor devolvió todo de una: pedir más páginas daría 404.
    if (recibidosPrimeraPagina >= totalCount) return 1;

    final efectivo = recibidosPrimeraPagina < pageSizeSolicitado
        ? recibidosPrimeraPagina
        : pageSizeSolicitado;
    return (totalCount / efectivo).ceil();
  }

  Future<Map<String, dynamic>> _cargarPagina(
    int page,
    bool onlyActive,
    CancelToken? cancelToken,
  ) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'page_size': ApiConstants.tarjetasPageSize,
    };
    if (onlyActive) {
      queryParams['activo'] = 'true';
    }

    Response<dynamic> response;
    try {
      response = await _apiClient.get(
        ApiConstants.tarjetas,
        queryParameters: queryParams,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      // Cancelación: propagar tal cual para que el provider la distinga de un
      // error y no la pinte en rojo.
      if (e.type == DioExceptionType.cancel) rethrow;
      throw AppException.fromDioException(e);
    }

    if (response.statusCode != 200) {
      throw AppException.fromStatusCode(response.statusCode!);
    }

    return response.data as Map<String, dynamic>;
  }

  /// Mapea un registro crudo del API a [Tarjeta]. Pública para testear sin red.
  @visibleForTesting
  static Tarjeta mapToTarjeta(Map<String, dynamic> json) =>
      Tarjeta.fromMap(json);
}
