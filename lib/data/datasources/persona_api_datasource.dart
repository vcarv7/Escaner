import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import '../../domain/entities/persona.dart';
import '../../domain/repositories/persona_repository.dart';
import '../../core/constants/api_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/app_logger.dart' as app_logger;
import '../services/api_client.dart';

/// Página ya decodificada de la respuesta del API.
class _PaginaPersonas {
  final int totalCount;

  /// Registros que devolvió el servidor en la página. Es lo que hay que usar
  /// para calcular cuántas páginas hay: el tamaño de página real del API, no el
  /// tamaño de la lista mapeada.
  final int registrosRecibidos;
  final List<Persona> personas;

  const _PaginaPersonas({
    required this.totalCount,
    required this.registrosRecibidos,
    required this.personas,
  });
}

class PersonaApiDatasource {
  final ApiClient _apiClient;

  PersonaApiDatasource(this._apiClient);

  /// Descarga todas las personas en 3 fases:
  ///  1. La página 1 va sola: es la única que trae `count` y por lo tanto
  ///     cuántas páginas existen.
  ///  2. Las páginas restantes se piden en lotes de [ApiConstants.personasSyncConcurrency].
  ///  3. Los resultados se aplanan en orden de página, no de llegada.
  ///
  /// Reporta progreso por lote vía [onProgress] y aborta todo con
  /// [cancelToken] (un solo token compartido cancela las 6 en vuelo).
  /// No hay timeout propio: valen los de Dio (60s connect / 90s receive),
  /// que ya contemplan el peso de las fotos.
  Future<PersonaSyncResult> syncAllPersonas({
    bool onlyActive = true,
    SyncProgressCallback? onProgress,
    CancelToken? cancelToken,
  }) async {
    final primera = await _cargarPagina(1, onlyActive, cancelToken);
    final totalPages = calcularTotalPages(
      primera.totalCount,
      primera.registrosRecibidos,
      ApiConstants.defaultPageSize,
    );

    final Map<int, List<Persona>> porPagina = {1: primera.personas};
    final Map<int, int> crudosPorPagina = {1: primera.registrosRecibidos};
    onProgress?.call(
      paginaActual: 1,
      totalPaginas: totalPages,
      recibidos: primera.personas.length,
    );

    for (
      var inicio = 2;
      inicio <= totalPages;
      inicio += ApiConstants.personasSyncConcurrency
    ) {
      final lote = <Future<void>>[];
      for (
        var p = inicio;
        p < inicio + ApiConstants.personasSyncConcurrency && p <= totalPages;
        p++
      ) {
        lote.add(() async {
          final pagina = await _cargarPagina(p, onlyActive, cancelToken);
          porPagina[p] = pagina.personas;
          crudosPorPagina[p] = pagina.registrosRecibidos;
        }());
      }
      await Future.wait(lote);
      onProgress?.call(
        paginaActual: porPagina.length.clamp(1, totalPages),
        totalPaginas: totalPages,
        recibidos: porPagina.values.fold(0, (acc, l) => acc + l.length),
      );
    }

    final allPersonas = aplanarPaginas(porPagina, totalPages);
    final crudos = crudosPorPagina.values.fold(0, (acc, n) => acc + n);
    final descartados = calcularDescartados(crudos, allPersonas.length);

    _advertirSiFaltanRegistros(
      allPersonas.length,
      primera.totalCount,
      totalPages,
      descartados: descartados,
      crudos: crudos,
    );

    return PersonaSyncResult(
      personas: allPersonas,
      totalCount: primera.totalCount,
      totalPages: totalPages,
      descartados: descartados,
      syncedAt: DateTime.now(),
    );
  }

  /// Cuántas páginas existen según lo que el servidor REALMENTE devolvió en la
  /// primera, no según lo que se pidió. Si el backend tiene un tope menor que
  /// [pageSizeSolicitado] (tope de DRF, proxy, etc) y se calculara con el valor
  /// solicitado, se dejarían de descargar páginas y se perderían personas en
  /// silencio.
  static int calcularTotalPages(
    int totalCount,
    int recibidosPrimeraPagina,
    int pageSizeSolicitado,
  ) {
    if (totalCount <= 0 || recibidosPrimeraPagina <= 0) return 1;

    // El servidor devolvió todo de una (no pagina, o devuelve más de lo pedido):
    // pedir páginas inexistentes devolvería 404 y tumbaría la sincronización.
    if (recibidosPrimeraPagina >= totalCount) return 1;

    final effective = recibidosPrimeraPagina < pageSizeSolicitado
        ? recibidosPrimeraPagina
        : pageSizeSolicitado;
    return (totalCount / effective).ceil();
  }

  /// Aplana las páginas en orden ascendente. El orden importa porque las
  /// peticiones van en paralelo y llegan desordenadas.
  static List<Persona> aplanarPaginas(
    Map<int, List<Persona>> porPagina,
    int totalPages,
  ) {
    final todas = <Persona>[];
    for (var p = 1; p <= totalPages; p++) {
      todas.addAll(porPagina[p] ?? const <Persona>[]);
    }
    return todas;
  }

  /// Diferencia entre filas crudas y filas útiles. Hoy no se descarta ninguna
  /// fila (se cargan todas, aunque vengan sin código), así que devuelve 0; se
  /// conserva por si se reactiva algún filtro. Función pura para testearla sin
  /// red.
  static int calcularDescartados(int crudos, int utiles) {
    if (crudos <= 0 || utiles >= crudos) return 0;
    return crudos - utiles;
  }

  /// No hay descartes locales: si `recibidos` no cuadra con `totalCount` es
  /// porque el backend no sirvió todas las páginas y la app quedaría con una
  /// lista incompleta creyendo que está completa.
  static void _advertirSiFaltanRegistros(
    int recibidos,
    int totalCount,
    int totalPages, {
    int descartados = 0,
    int crudos = 0,
  }) {
    if (totalCount <= 0) return;

    // Resumen siempre visible: aunque la brecha sea < 5% ya queda registrada
    // (antes pasaba en silencio y el operador veía bailar el número).
    app_logger.log.info(
      'Sync personas: $recibidos útiles de $totalCount en servidor '
      '($crudos crudos, $descartados sin código válido) en $totalPages páginas.',
    );

    if (recibidos >= totalCount) return;

    final faltan = totalCount - recibidos;
    if (faltan <= recibidos * 0.05) return;

    app_logger.log.warning(
      'Sync de personas incompleta: $recibidos de $totalCount en $totalPages páginas. '
      'Revisar el tope de page_size del backend.',
    );
  }

  Future<_PaginaPersonas> _cargarPagina(
    int page,
    bool onlyActive,
    CancelToken? cancelToken,
  ) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'page_size': ApiConstants.defaultPageSize,
    };
    if (onlyActive) {
      queryParams['activo'] = 'true';
    }

    Response<dynamic> response;
    try {
      // Sin `.timeout()` propio: valen connectTimeout/receiveTimeout de Dio
      // (60/90s) porque las fotos pesan. Un timeout extra de 30s mataba la
      // primera página y mostraba un mensaje con el Duration crudo.
      response = await _apiClient.get(
        ApiConstants.personas,
        queryParameters: queryParams,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      // Cancelación: propagar tal cual para que el provider la distinga de
      // un error y no la pinte en rojo.
      if (e.type == DioExceptionType.cancel) rethrow;
      throw AppException.fromDioException(e);
    }

    if (response.statusCode != 200) {
      throw AppException.fromStatusCode(response.statusCode!);
    }

    final data = response.data as Map<String, dynamic>;
    final results = data['results'] as List<dynamic>? ?? const [];

    final personas = <Persona>[];
    for (final item in results) {
      if (item is Map<String, dynamic>) {
        // Se cargan TODAS las filas del servidor, aunque vengan sin
        // `codigoSolapin`/`solapin`: sin código no serán resolubles al
        // escanear, pero deben contar y quedar en el catálogo.
        personas.add(PersonaApiDatasource.mapToPersona(item));
      }
    }

    return _PaginaPersonas(
      totalCount: data['count'] as int? ?? 0,
      registrosRecibidos: results.length,
      personas: personas,
    );
  }

  /// Mapea un registro crudo del API a [Persona]. Pública para testear sin red.
  ///
  /// Se cargan TODAS las filas del servidor, aunque vengan sin ningún código
  /// (`codigoSolapin` y `solapin` vacíos) o sin `id`: el negocio pidió contar y
  /// guardar todo lo que devuelve el API. Sin código, la persona no será
  /// resoluble al escanear (los índices ignoran códigos vacíos), pero sí
  /// aparece en el catálogo y en el total.
  @visibleForTesting
  static Persona mapToPersona(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    final codigoSolapin = json['codigoSolapin']?.toString() ?? '';
    final solapin = json['solapin']?.toString() ?? '';
    final nombreCompleto = json['nombreCompleto']?.toString() ?? '';
    // Área de la persona: el listado la entrega como `nombreEstructura`
    // (nombre de su estructura organizativa); vacía si no tiene estructura.
    final area = json['nombreEstructura']?.toString() ?? '';
    // Residencia: 1 = interno, 2 = externo. Se guarda tal cual, incluido null:
    // el backend cuenta la residencia desconocida como externa.
    final categoriaResidente = json['categoriaResidente'] as int?;
    // Categoría de persona (NCategoria). Solo el id: el nombre sale del
    // nomenclador que se descarga en la misma sincronización.
    final categoriaId = json['categoria'] as int?;
    // La API entrega camelCase: `fotoUrl` (mini de Fototeca).
    final fotoUrl = json['fotoUrl']?.toString();
    // CI (cédula): sus primeros 6 dígitos son la fecha de nacimiento, y de
    // ahí sale la edad que muestra la card. Viene como `ci`; `cedula` es el
    // alias por si el backend lo publica con el nombre largo.
    final ci = (json['ci'] ?? json['cedula'])?.toString();

    return Persona(
      idPersona: id,
      codigoSolapin: codigoSolapin,
      solapin: solapin,
      nombreCompleto: nombreCompleto,
      area: area,
      categoriaResidente: categoriaResidente,
      categoriaId: categoriaId,
      ci: (ci == null || ci.trim().isEmpty) ? null : ci.trim(),
      fotoUrl: (fotoUrl == null || fotoUrl.isEmpty) ? null : fotoUrl,
    );
  }
}
