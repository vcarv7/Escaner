import 'package:dio/dio.dart';

import '../../core/constants/api_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../domain/entities/categoria.dart';
import '../services/api_client.dart';

/// Descarga del nomenclador de categorías de persona.
///
/// Es un catálogo pequeño (13 filas en producción), pero se pagina igual que el
/// resto del API: se sigue `next` hasta el final en vez de asumir que todo cabe
/// en una página.
class CategoriaApiDatasource {
  final ApiClient _apiClient;

  CategoriaApiDatasource(this._apiClient);

  /// Todas las categorías del nomenclador, en el orden que las sirve el API.
  ///
  /// Lanza [AppException] ante error de red o status distinto de 200: el
  /// llamador decide si eso rompe la sincronización (no debe romperla; es un
  /// catálogo auxiliar).
  Future<List<Categoria>> fetchAll({CancelToken? cancelToken}) async {
    final categorias = <Categoria>[];

    for (var page = 1; page <= ApiConstants.categoriasMaxPaginas; page++) {
      final data = await _fetchPage(page, cancelToken);
      final results = data['results'] as List<dynamic>? ?? const [];

      for (final item in results) {
        if (item is Map<String, dynamic>) {
          categorias.add(Categoria.fromJson(item));
        }
      }

      // Sin `next` no hay más páginas. Una página vacía también corta: evita
      // un bucle infinito si el backend repite `next` apuntando a sí mismo.
      if (data['next'] == null || results.isEmpty) break;
    }

    return categorias;
  }

  Future<Map<String, dynamic>> _fetchPage(
    int page,
    CancelToken? cancelToken,
  ) async {
    Response<dynamic> response;
    try {
      response = await _apiClient.get(
        ApiConstants.categorias,
        queryParameters: {
          'page': page,
          'page_size': ApiConstants.categoriasPageSize,
        },
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) rethrow;
      throw AppException.fromDioException(e);
    }

    if (response.statusCode != 200) {
      throw AppException.fromStatusCode(response.statusCode!);
    }

    return response.data as Map<String, dynamic>;
  }
}
