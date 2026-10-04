import 'package:dio/dio.dart';

class AppException implements Exception {
  final AppErrorType type;
  final String message;
  final int? statusCode;

  /// Detalle que devolvió el backend (ej. `detail` de DRF/SimpleJWT).
  ///
  /// Se conserva sin mostrar al operador: sirve para distinguir un 401 por
  /// credenciales inválidas de un 401 espurio (proxy con la app caída, página
  /// HTML de mantenimiento). Sin esto todo 401 terminaba en
  /// "Usuario o contraseña incorrectos" y culpaba al operador de un fallo del
  /// servidor.
  final String? backendDetail;

  const AppException({
    required this.type,
    required this.message,
    this.statusCode,
    this.backendDetail,
  });

  /// Extrae un detalle legible del cuerpo de la respuesta.
  ///
  /// DRF/SimpleJWT devuelven `{"detail": "..."}`; los errores de validación
  /// usan `non_field_errors` o claves por campo. Un proxy caído devuelve HTML
  /// como `String`: se trunca para no guardar páginas enteras.
  static String? extractDetail(dynamic data) {
    if (data == null) return null;
    if (data is Map) {
      final detail = data['detail'];
      if (detail is String && detail.trim().isNotEmpty) {
        return detail.trim();
      }
      final nonFieldErrors = data['non_field_errors'];
      if (nonFieldErrors is List && nonFieldErrors.isNotEmpty) {
        final joined = nonFieldErrors.map((e) => e.toString()).join(' ').trim();
        if (joined.isNotEmpty) return joined;
      }
      for (final key in ['message', 'error', 'msg']) {
        final value = data[key];
        if (value is String && value.trim().isNotEmpty) {
          return value.trim();
        }
      }
      return null;
    }
    if (data is String) {
      final trimmed = data.trim();
      if (trimmed.isEmpty) return null;
      return trimmed.length > 300 ? trimmed.substring(0, 300) : trimmed;
    }
    return null;
  }

  factory AppException.fromDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return AppException(
          type: AppErrorType.timeout,
          message: 'Tiempo de espera agotado. Verifica tu conexión.',
        );
      case DioExceptionType.connectionError:
        return AppException(
          type: AppErrorType.noConnection,
          message: 'Sin conexión. Verifica tu red.',
        );
      case DioExceptionType.badCertificate:
        return AppException(
          type: AppErrorType.badCertificate,
          message: 'El certificado del servidor no es confiable en esta red',
        );
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        if (statusCode != null) {
          return AppException.fromStatusCode(
            statusCode,
            backendDetail: AppException.extractDetail(e.response?.data),
          );
        }
        return AppException(
          type: AppErrorType.unknown,
          message: 'Error inesperado.',
        );
      case DioExceptionType.cancel:
        return AppException(
          type: AppErrorType.requestCancelled,
          message: 'Petición cancelada.',
        );
      case DioExceptionType.unknown:
        return AppException(
          type: AppErrorType.unknownNetwork,
          message: 'Error de red desconocido. Verifica tu conexión.',
        );
      default:
        return AppException(
          type: AppErrorType.unknown,
          message: 'Error inesperado. Intenta más tarde.',
        );
    }
  }

  factory AppException.fromStatusCode(int statusCode, {String? backendDetail}) {
    switch (statusCode) {
      case >= 500:
        return AppException(
          type: AppErrorType.serverError,
          message: 'Error del servidor. Intenta más tarde.',
          statusCode: statusCode,
          backendDetail: backendDetail,
        );
      case 401:
        return AppException(
          type: AppErrorType.unauthorized,
          message: 'Sesión expirada. Inicia sesión nuevamente.',
          statusCode: statusCode,
          backendDetail: backendDetail,
        );
      case 403:
        return AppException(
          type: AppErrorType.forbidden,
          message: 'Acceso denegado.',
          statusCode: statusCode,
          backendDetail: backendDetail,
        );
      case 404:
        return AppException(
          type: AppErrorType.notFound,
          message: 'Recurso no encontrado.',
          statusCode: statusCode,
          backendDetail: backendDetail,
        );
      case 408:
        return AppException(
          type: AppErrorType.timeout,
          message: 'Tiempo de espera de la petición agotado.',
          statusCode: statusCode,
          backendDetail: backendDetail,
        );
      case 429:
        return AppException(
          type: AppErrorType.tooManyRequests,
          message: 'Demasiadas peticiones. Espera un momento e intenta de nuevo.',
          statusCode: statusCode,
          backendDetail: backendDetail,
        );
      case >= 400:
        return AppException(
          type: AppErrorType.clientError,
          message: 'Error en la petición ($statusCode).',
          statusCode: statusCode,
          backendDetail: backendDetail,
        );
      default:
        return AppException(
          type: AppErrorType.unknown,
          message: 'Error inesperado.',
          statusCode: statusCode,
          backendDetail: backendDetail,
        );
    }
  }

  factory AppException.timeout([String? message]) {
    return AppException(
      type: AppErrorType.timeout,
      message: message ?? 'Tiempo de espera agotado. Verifica tu conexión.',
    );
  }

  factory AppException.noConnection([String? message]) {
    return AppException(
      type: AppErrorType.noConnection,
      message: message ?? 'Sin conexión. Verifica tu red.',
    );
  }

  @override
  String toString() {
    return 'AppException(type: ${type.name}, message: $message, statusCode: $statusCode, backendDetail: $backendDetail)';
  }
}

enum AppErrorType {
  timeout,
  noConnection,
  serverError,
  clientError,
  unauthorized,
  forbidden,
  notFound,
  badCertificate,
  tooManyRedirects,
  requestCancelled,
  tooManyRequests,
  unknownNetwork,
  unknown,
}
