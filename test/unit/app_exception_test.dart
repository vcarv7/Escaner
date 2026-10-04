import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/core/errors/app_exception.dart';

DioException badResponse({required int statusCode, dynamic data}) {
  final options = RequestOptions(path: '/api/v1/auth/token/');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: statusCode, data: data),
  );
}

void main() {
  group('AppException.extractDetail', () {
    test('extrae detail de un mapa DRF', () {
      expect(
        AppException.extractDetail({'detail': 'No active account found'}),
        'No active account found',
      );
    });

    test('extrae non_field_errors como texto', () {
      expect(
        AppException.extractDetail({
          'non_field_errors': ['Unable to log in', 'with provided credentials.'],
        }),
        contains('Unable to log in'),
      );
    });

    test('devuelve null cuando el mapa no trae detalle', () {
      expect(AppException.extractDetail({'otro': 'campo'}), isNull);
    });

    test('devuelve null con cuerpo nulo o vacío', () {
      expect(AppException.extractDetail(null), isNull);
      expect(AppException.extractDetail('   '), isNull);
    });

    test('trunca el HTML largo de un proxy', () {
      final html = '<html>${'x' * 500}</html>';
      final detail = AppException.extractDetail(html);
      expect(detail, isNotNull);
      expect(detail!.length, lessThanOrEqualTo(300));
      expect(detail, contains('<html>'));
    });
  });

  group('AppException desde 401 conserva el detail', () {
    test('fromDioException propaga el detail JSON', () {
      final ex = AppException.fromDioException(
        badResponse(statusCode: 401, data: {'detail': 'No active account found'}),
      );

      expect(ex.statusCode, 401);
      expect(ex.type, AppErrorType.unauthorized);
      expect(ex.backendDetail, 'No active account found');
    });

    test('fromDioException conserva el HTML como detail', () {
      final ex = AppException.fromDioException(
        badResponse(statusCode: 401, data: '<html>Bad Gateway</html>'),
      );

      expect(ex.statusCode, 401);
      expect(ex.backendDetail, contains('Bad Gateway'));
    });

    test('fromDioException sin cuerpo deja detail nulo', () {
      final ex = AppException.fromDioException(
        badResponse(statusCode: 401, data: null),
      );

      expect(ex.statusCode, 401);
      expect(ex.backendDetail, isNull);
    });

    test('fromStatusCode acepta detail opcional sin romper llamadas viejas', () {
      final sinDetail = AppException.fromStatusCode(401);
      expect(sinDetail.backendDetail, isNull);

      final conDetail = AppException.fromStatusCode(
        401,
        backendDetail: 'No active account found',
      );
      expect(conDetail.backendDetail, 'No active account found');
    });
  });
}
