import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/datasources/persona_api_datasource.dart';

void main() {
  group('PersonaApiDatasource.mapToPersona', () {
    test('mapea los campos cuando vienen completos', () {
      final persona = PersonaApiDatasource.mapToPersona({
        'id': 7,
        'codigoSolapin': 'ABC001',
        'solapin': '001',
        'nombreCompleto': 'Pedro Pérez',
        'categoriaResidente': 2,
      });

      expect(persona.idPersona, '7');
      expect(persona.codigoSolapin, 'ABC001');
      expect(persona.solapin, '001');
      expect(persona.nombreCompleto, 'Pedro Pérez');
      expect(persona.categoriaResidente, 2);
    });

    test('acepta personas solo con solapin (sin codigoSolapin)', () {
      final persona = PersonaApiDatasource.mapToPersona({
        'id': '1',
        'codigoSolapin': '',
        'solapin': '12345',
        'nombreCompleto': 'Ana',
      });

      expect(persona.codigoSolapin, isEmpty);
      expect(persona.solapin, '12345');
    });

    test('acepta personas solo con codigoSolapin', () {
      final persona = PersonaApiDatasource.mapToPersona({
        'id': '1',
        'codigoSolapin': 'ABC001',
      });

      expect(persona.codigoSolapin, 'ABC001');
      expect(persona.solapin, isEmpty);
    });

    test('acepta un id vacío: el escaneo resuelve por código', () {
      final persona = PersonaApiDatasource.mapToPersona({
        'codigoSolapin': 'ABC001',
      });

      expect(persona.idPersona, isEmpty);
    });

    test('carga la fila aunque no venga ningún código usable', () {
      final sinCodigos = PersonaApiDatasource.mapToPersona({
        'id': '1',
        'nombreCompleto': 'X',
      });

      expect(sinCodigos.idPersona, '1');
      expect(sinCodigos.nombreCompleto, 'X');
      expect(sinCodigos.codigoSolapin, isEmpty);
      expect(sinCodigos.solapin, isEmpty);
      expect(sinCodigos.categoriaResidente, 1);

      final vacia = PersonaApiDatasource.mapToPersona({});
      expect(vacia.idPersona, isEmpty);
      expect(vacia.nombreCompleto, isEmpty);
    });

    test('mapea el área desde nombreEstructura del listado', () {
      final persona = PersonaApiDatasource.mapToPersona({
        'id': '1',
        'nombreCompleto': 'X',
        'nombreEstructura': 'Dirección de Gestión Tecnológica',
      });

      expect(persona.area, 'Dirección de Gestión Tecnológica');
    });

    test('sin nombreEstructura el área queda vacía', () {
      final persona = PersonaApiDatasource.mapToPersona({'id': '1'});

      expect(persona.area, isEmpty);
    });
  });
}
