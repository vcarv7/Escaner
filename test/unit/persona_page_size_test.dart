import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/datasources/persona_api_datasource.dart';
import 'package:escaner_1/domain/entities/persona.dart';

void main() {
  Persona persona(String id) => Persona(
        idPersona: id,
        codigoSolapin: 'CODE$id',
        solapin: id,
        nombreCompleto: 'Persona $id',
      );

  group('calcularTotalPages', () {
    test('calcula las páginas con el page_size y redondea hacia arriba', () {
      expect(PersonaApiDatasource.calcularTotalPages(6000, 1000, 1000), 6);
      expect(PersonaApiDatasource.calcularTotalPages(1050, 1000, 1000), 2);
      expect(PersonaApiDatasource.calcularTotalPages(1001, 1000, 1000), 2);
      expect(PersonaApiDatasource.calcularTotalPages(1000, 1000, 1000), 1);
      // 650 personas con page_size 1000 caben en una sola página.
      expect(PersonaApiDatasource.calcularTotalPages(650, 650, 1000), 1);
    });

    test('detecta el tope real del backend y no trunca la descarga', () {
      // El backend devolvió 500 aunque pedimos 1000: con el valor solicitado
      // se calcularían 6 páginas (3000 de 6000 personas, pérdida silenciosa).
      expect(PersonaApiDatasource.calcularTotalPages(6000, 500, 1000), 12);
    });

    test('devuelve 1 sin registros o cuando el servidor entrega todo', () {
      expect(PersonaApiDatasource.calcularTotalPages(0, 0, 1000), 1);
      expect(PersonaApiDatasource.calcularTotalPages(0, 50, 1000), 1);
      expect(PersonaApiDatasource.calcularTotalPages(6000, 0, 1000), 1);
      // El servidor devolvió todo (`count` == registros recibidos) aunque
      // pedimos 1000: creer que hay ceil(5941/1000)=6 páginas pediría la 2..6
      // y el API responde 404 fuera de rango (medido), tumbando la sync.
      expect(PersonaApiDatasource.calcularTotalPages(5941, 5941, 1000), 1);
    });
  });

  group('aplanarPaginas', () {
    test('ordena por número de página y tolera páginas faltantes', () {
      final porPagina = <int, List<Persona>>{
        3: [persona('7'), persona('8')],
        1: [persona('1')],
        2: [persona('4'), persona('5')],
      };

      final resultado = PersonaApiDatasource.aplanarPaginas(porPagina, 3);

      expect(
        resultado.map((p) => p.idPersona).toList(),
        ['1', '4', '5', '7', '8'],
      );

      final conHueco = <int, List<Persona>>{
        1: [persona('1')],
        3: [persona('5')],
      };

      expect(
        PersonaApiDatasource.aplanarPaginas(conHueco, 3)
            .map((p) => p.idPersona)
            .toList(),
        ['1', '5'],
      );
    });

    test('ignora páginas fuera de rango y devuelve vacío sin páginas', () {
      expect(PersonaApiDatasource.aplanarPaginas({}, 3), isEmpty);

      final porPagina = <int, List<Persona>>{
        1: [persona('1')],
        4: [persona('99')],
      };

      expect(
        PersonaApiDatasource.aplanarPaginas(porPagina, 2)
            .map((p) => p.idPersona)
            .toList(),
        ['1'],
      );
    });
  });

  group('calcularDescartados', () {
    test('calcula la brecha entre registros crudos y útiles', () {
      // El caso real: el servidor cuenta 3 pero uno viene sin codigoSolapin
      // y `_mapToPersona` lo descarta. El operador debe ver 2, no 3.
      expect(PersonaApiDatasource.calcularDescartados(3, 2), 1);
      expect(PersonaApiDatasource.calcularDescartados(100, 100), 0);
      expect(PersonaApiDatasource.calcularDescartados(0, 0), 0);
    });

    test('nunca devuelve un valor negativo', () {
      expect(PersonaApiDatasource.calcularDescartados(2, 5), 0);
      expect(PersonaApiDatasource.calcularDescartados(-1, 0), 0);
    });
  });
}
