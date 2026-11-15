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
      // Sin el campo no se asume interno: desconocido = externo.
      expect(sinCodigos.categoriaResidente, isNull);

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

    // Regresión: el API entrega `fotoUrl` (camelCase). Leer `foto_url`
    // dejaba la foto en null para todas las personas.
    test('mapea la foto desde fotoUrl del listado', () {
      final persona = PersonaApiDatasource.mapToPersona({
        'id': '1',
        'nombreCompleto': 'X',
        'fotoUrl': '/f/abc/mini/foto.jpg?exp=1&sig=2',
      });

      expect(persona.fotoUrl, '/f/abc/mini/foto.jpg?exp=1&sig=2');
    });

    test('sin fotoUrl la foto queda nula', () {
      final persona = PersonaApiDatasource.mapToPersona({
        'id': '1',
        'nombreCompleto': 'X',
        'fotoUrl': null,
      });

      expect(persona.fotoUrl, isNull);
    });

    test('con fotoUrl vacía la foto queda nula', () {
      final persona = PersonaApiDatasource.mapToPersona({
        'id': '1',
        'fotoUrl': '',
      });

      expect(persona.fotoUrl, isNull);
    });

    test('payload real del listado: foto y área con claves camelCase', () {
      final persona = PersonaApiDatasource.mapToPersona({
        'id': '73ef912ddc438b645084675075a5baa8',
        'nombreCompleto': 'Daniela De La Caridad Caceres Ruiz',
        'ci': '07102667218',
        'nombreEstructura': 'CDFB105',
        'grupo': 15003042,
        'fotoUrl': '/f/73ef912d/mini/x.jpg?exp=1793923200&sig=abc',
      });

      expect(persona.fotoUrl, '/f/73ef912d/mini/x.jpg?exp=1793923200&sig=abc');
      expect(persona.area, 'CDFB105');
      expect(persona.nombreCompleto, 'Daniela De La Caridad Caceres Ruiz');
    });
  });
}
