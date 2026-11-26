import 'package:escaner_1/data/datasources/tarjeta_api_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TarjetaApiDatasource.calcularTotalPages', () {
    test('calcula las páginas con el page_size real del servidor', () {
      // El servidor de preview sirve 520 activas en tres páginas de 200.
      expect(TarjetaApiDatasource.calcularTotalPages(520, 200, 200), 3);
      expect(TarjetaApiDatasource.calcularTotalPages(400, 200, 200), 2);
      expect(TarjetaApiDatasource.calcularTotalPages(200, 200, 200), 1);
    });

    test('detecta un tope de página menor que el solicitado', () {
      // Si el backend topara la página en 100 aunque pidamos 200, con el valor
      // solicitado se calcularían 3 páginas y faltarían 220 tarjetas.
      expect(TarjetaApiDatasource.calcularTotalPages(520, 100, 200), 6);
    });

    test('devuelve 1 sin registros o cuando el servidor entrega todo', () {
      expect(TarjetaApiDatasource.calcularTotalPages(0, 0, 200), 1);
      expect(TarjetaApiDatasource.calcularTotalPages(520, 0, 200), 1);
      expect(TarjetaApiDatasource.calcularTotalPages(120, 120, 200), 1);
    });
  });
}
